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
        version: 1,
        onCreate: (db, version) async {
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
        },
      ),
    );

    return SqliteCandleStore._(database);
  }

  Future<void> upsert(Candle candle) => upsertAll([candle]);

  /// Persists a historical batch in one transaction.
  ///
  /// A revision with an older event timestamp can never replace a newer
  /// revision of the same candle.
  Future<void> upsertAll(Iterable<Candle> candles) async {
    final values = candles.toList(growable: false);
    if (values.isEmpty) return;

    // Validate the complete batch before beginning the transaction so an
    // invalid candle cannot leave a partially written historical batch.
    for (final candle in values) {
      candle.validate();
    }

    await _database.transaction((transaction) async {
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
    });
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
