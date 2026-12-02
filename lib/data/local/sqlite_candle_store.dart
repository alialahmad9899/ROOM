import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../domain/market/candle.dart';
import '../../domain/market/market_interval.dart';

class SqliteCandleStore {
  SqliteCandleStore._(this._database);

  final Database _database;

  static Future<SqliteCandleStore> open() async {
    final databaseDirectory = await getDatabasesPath();
    final database = await openDatabase(
      p.join(databaseDirectory, 'orbit_ai.db'),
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
    );

    return SqliteCandleStore._(database);
  }

  Future<void> upsert(Candle candle) async {
    await _database.transaction((transaction) async {
      final existing = await transaction.query(
        'market_candles',
        columns: ['event_time_ms'],
        where: 'symbol = ? AND interval_code = ? AND open_time_ms = ?',
        whereArgs: [
          candle.symbol,
          candle.interval.exchangeCode,
          candle.openTimeMs,
        ],
        limit: 1,
      );

      if (existing.isNotEmpty) {
        final storedEventTime = existing.first['event_time_ms']! as int;
        if (storedEventTime > candle.eventTimeMs) {
          return;
        }
      }

      await transaction.insert(
        'market_candles',
        candle.toDatabaseMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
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
