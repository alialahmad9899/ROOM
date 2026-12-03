import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' as sqflite;

import '../../domain/market/candle.dart';
import '../../domain/market/market_interval.dart';

class SqliteCandleStore {
  SqliteCandleStore._(this._database);

  final sqflite.Database _database;

  /// Opens the app database.
  ///
  /// [factory] and [databasePath] are injectable so the exact SQLite schema
  /// and persistence behavior can be tested without an Android device.
  static Future<SqliteCandleStore> open({
    sqflite.DatabaseFactory? factory,
    String? databasePath,
  }) async {
    final selectedFactory = factory ?? sqflite.databaseFactory;
    final resolvedPath = databasePath ??
        p.join(await sqflite.getDatabasesPath(), 'orbit_ai.db');

    final database = await selectedFactory.openDatabase(
      resolvedPath,
      options: sqflite.OpenDatabaseOptions(
        version: 2,
        onCreate: (db, version) async {
          await _createCandleSchema(db);
          await _createSyncStateSchema(db);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            await _createSyncStateSchema(db);
          }
        },
      ),
    );

    return SqliteCandleStore._(database);
  }

  static Future<void> _createCandleSchema(
    sqflite.DatabaseExecutor db,
  ) async {
    await db.execute('''
      CREATE TABLE market_candles (
        symbol TEXT NOT NULL,
        interval_code TEXT NOT NULL,
        open_time_ms INTEGER NOT NULL,
        close_time_ms INTEGER NOT NULL,
        open REAL NOT NULL,
        high REAL NOT NULL,
        low REAL NOT NULL,
        close REAL NOT NULL,
        volume REAL NOT NULL,
        is_closed INTEGER NOT NULL,
        event_time_ms INTEGER NOT NULL,
        received_at_ms INTEGER NOT NULL,
        processed_at_ms INTEGER NOT NULL,
        source_clock_offset_ms INTEGER NOT NULL DEFAULT 0,
        source_id TEXT NOT NULL,
        PRIMARY KEY (symbol, interval_code, open_time_ms)
      )
    ''');
    await db.execute('''
      CREATE INDEX idx_market_candles_recent
      ON market_candles(symbol, interval_code, open_time_ms DESC)
    ''');
  }

  static Future<void> _createSyncStateSchema(
    sqflite.DatabaseExecutor db,
  ) async {
    await db.execute('''
      CREATE TABLE market_sync_state (
        symbol TEXT NOT NULL,
        interval_code TEXT NOT NULL,
        resume_open_time_ms INTEGER NOT NULL,
        updated_at_ms INTEGER NOT NULL,
        PRIMARY KEY (symbol, interval_code)
      )
    ''');
  }

  Future<void> upsert(Candle candle) => upsertAll([candle]);

  /// Persists a regular batch without advancing the historical REST cursor.
  /// This method is used for WebSocket updates.
  Future<void> upsertAll(Iterable<Candle> candles) async {
    final values = candles.toList(growable: false);
    if (values.isEmpty) return;

    for (final candle in values) {
      candle.validate();
    }

    await _database.transaction((transaction) async {
      await _upsertAllInTransaction(transaction, values);
    });
  }

  /// Persists one REST page and its resume cursor atomically.
  ///
  /// The cursor advances only when the entire page has been committed. A
  /// failed write therefore cannot make the next run skip unpersisted data.
  Future<void> upsertHistoricalPage(
    Iterable<Candle> candles, {
    required int nextOpenTimeMs,
  }) async {
    final values = candles.toList(growable: false);
    if (values.isEmpty) {
      throw ArgumentError.value(candles, 'candles', 'Page cannot be empty.');
    }
    if (nextOpenTimeMs <= 0) {
      throw ArgumentError.value(
        nextOpenTimeMs,
        'nextOpenTimeMs',
        'Must be a positive timestamp.',
      );
    }

    final symbol = values.first.symbol;
    final interval = values.first.interval;
    var previousOpenTimeMs = 0;
    for (final candle in values) {
      candle.validate();
      if (candle.symbol != symbol || candle.interval != interval) {
        throw ArgumentError(
          'A historical page must contain one symbol and one interval.',
        );
      }
      if (candle.openTimeMs < previousOpenTimeMs) {
        throw ArgumentError('Historical candles must be in ascending order.');
      }
      previousOpenTimeMs = candle.openTimeMs;
    }
    if (nextOpenTimeMs < previousOpenTimeMs) {
      throw ArgumentError(
        'The resume cursor cannot precede the final candle in its page.',
      );
    }

    await _database.transaction((transaction) async {
      await _upsertAllInTransaction(transaction, values);

      final existing = await transaction.query(
        'market_sync_state',
        columns: ['resume_open_time_ms'],
        where: 'symbol = ? AND interval_code = ?',
        whereArgs: [symbol, interval.exchangeCode],
        limit: 1,
      );
      final storedCursor = existing.isEmpty
          ? null
          : existing.first['resume_open_time_ms']! as int;

      // Never move a cursor backwards, even if an older page is replayed.
      if (storedCursor == null || nextOpenTimeMs >= storedCursor) {
        await transaction.insert(
          'market_sync_state',
          {
            'symbol': symbol,
            'interval_code': interval.exchangeCode,
            'resume_open_time_ms': nextOpenTimeMs,
            'updated_at_ms': DateTime.now().toUtc().millisecondsSinceEpoch,
          },
          conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
        );
      }
    });
  }

  /// Returns persisted cursors for all intervals present in the database.
  ///
  /// For a pre-v2 database with historical candles but no cursor row, the
  /// cursor is initialized from that interval's earliest retained candle.
  Future<Map<MarketInterval, int>> loadResumeCursors({
    required String symbol,
  }) async {
    final rows = await _database.query(
      'market_sync_state',
      columns: ['interval_code', 'resume_open_time_ms'],
      where: 'symbol = ?',
      whereArgs: [symbol],
    );

    final cursors = <MarketInterval, int>{};
    for (final row in rows) {
      cursors[MarketInterval.fromExchangeCode(
        row['interval_code']! as String,
      )] = row['resume_open_time_ms']! as int;
    }

    for (final interval in MarketInterval.values) {
      if (cursors.containsKey(interval)) continue;

      // A v1 database has no reliable record of how far its REST history
      // reconciliation completed. Replay from its earliest stored candle so
      // any gaps inside the retained legacy window are checked again.
      final earliest = await _database.query(
        'market_candles',
        columns: ['open_time_ms'],
        where: 'symbol = ? AND interval_code = ?',
        whereArgs: [symbol, interval.exchangeCode],
        orderBy: 'open_time_ms ASC',
        limit: 1,
      );
      if (earliest.isEmpty) continue;

      final cursor = earliest.first['open_time_ms']! as int;
      cursors[interval] = cursor;
      await _database.insert(
        'market_sync_state',
        {
          'symbol': symbol,
          'interval_code': interval.exchangeCode,
          'resume_open_time_ms': cursor,
          'updated_at_ms': DateTime.now().toUtc().millisecondsSinceEpoch,
        },
        conflictAlgorithm: sqflite.ConflictAlgorithm.ignore,
      );
    }

    return Map<MarketInterval, int>.unmodifiable(cursors);
  }

  Future<void> _upsertAllInTransaction(
    sqflite.DatabaseExecutor transaction,
    List<Candle> values,
  ) async {
    for (final candle in values) {
      final key = [
        candle.symbol,
        candle.interval.exchangeCode,
        candle.openTimeMs,
      ];
      final existing = await transaction.query(
        'market_candles',
        columns: ['event_time_ms'],
        where: 'symbol = ? AND interval_code = ? AND open_time_ms = ?',
        whereArgs: key,
        limit: 1,
      );

      if (existing.isNotEmpty) {
        final storedEventTime = existing.first['event_time_ms']! as int;
        if (storedEventTime > candle.eventTimeMs) {
          continue;
        }
      }

      await transaction.insert(
        'market_candles',
        candle.toDatabaseMap(),
        conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
      );
    }
  }

  Future<List<Candle>> latestCandles({
    required String symbol,
    required MarketInterval interval,
    int limit = 1,
  }) async {
    if (limit < 1 || limit > 1000) {
      throw ArgumentError.value(limit, 'limit', 'Must be between 1 and 1000.');
    }

    final rows = await _database.query(
      'market_candles',
      where: 'symbol = ? AND interval_code = ?',
      whereArgs: [symbol, interval.exchangeCode],
      orderBy: 'open_time_ms DESC',
      limit: limit,
    );

    return rows.map(Candle.fromDatabaseMap).toList(growable: false);
  }

  Future<void> close() => _database.close();
}
