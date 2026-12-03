import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/data/local/sqlite_candle_store.dart';
import 'package:orbit_ai/domain/market/candle.dart';
import 'package:orbit_ai/domain/market/market_interval.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory temporaryDirectory;
  late String databasePath;
  late SqliteCandleStore store;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'orbit_ai_sqlite_test_',
    );
    databasePath = p.join(temporaryDirectory.path, 'orbit_ai.db');
    store = await SqliteCandleStore.open(
      factory: databaseFactoryFfi,
      databasePath: databasePath,
    );
  });

  tearDown(() async {
    await store.close();
    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(recursive: true);
    }
  });

  Candle makeCandle({
    required int openTimeMs,
    required int eventTimeMs,
    double close = 42100,
    MarketInterval interval = MarketInterval.fifteenMinutes,
    bool valid = true,
  }) {
    return Candle(
      symbol: 'BTCUSDT',
      interval: interval,
      openTimeMs: openTimeMs,
      closeTimeMs: openTimeMs + interval.duration.inMilliseconds - 1,
      open: 42000,
      high: valid ? 42200 : 41800,
      low: 41900,
      close: close,
      volume: 10,
      isClosed: true,
      eventTimeMs: eventTimeMs,
      receivedAtMs: eventTimeMs + 2,
      processedAtMs: eventTimeMs + 3,
      sourceClockOffsetMs: 0,
      sourceId: 'binance_public_rest',
    );
  }

  group('SqliteCandleStore integration', () {
    test('persists candles after closing and reopening the database', () async {
      final expected = makeCandle(
        openTimeMs: 1796258700000,
        eventTimeMs: 1796259599999,
        close: 42125.75,
      );

      await store.upsert(expected);
      await store.close();

      store = await SqliteCandleStore.open(
        factory: databaseFactoryFfi,
        databasePath: databasePath,
      );

      final restored = await store.latestCandles(
        symbol: 'BTCUSDT',
        interval: MarketInterval.fifteenMinutes,
      );

      expect(restored, hasLength(1));
      expect(restored.single.close, expected.close);
      expect(restored.single.openTimeMs, expected.openTimeMs);
      expect(restored.single.eventTimeMs, expected.eventTimeMs);
      expect(restored.single.sourceId, expected.sourceId);
    });

    test('does not allow an older event to overwrite a newer candle revision',
        () async {
      final original = makeCandle(
        openTimeMs: 1796258700000,
        eventTimeMs: 1796259599999,
        close: 42010,
      );
      final newerRevision = makeCandle(
        openTimeMs: original.openTimeMs,
        eventTimeMs: original.eventTimeMs + 500,
        close: 42025,
      );
      final staleRevision = makeCandle(
        openTimeMs: original.openTimeMs,
        eventTimeMs: original.eventTimeMs - 500,
        close: 41990,
      );

      await store.upsert(original);
      await store.upsert(newerRevision);
      await store.upsert(staleRevision);

      final restored = await store.latestCandles(
        symbol: 'BTCUSDT',
        interval: MarketInterval.fifteenMinutes,
      );

      expect(restored.single.close, newerRevision.close);
      expect(restored.single.eventTimeMs, newerRevision.eventTimeMs);
    });

    test('persists a historical batch and returns newest candles first',
        () async {
      const start = 1796258700000;
      final candles = [
        makeCandle(openTimeMs: start, eventTimeMs: start + 1),
        makeCandle(openTimeMs: start + 900000, eventTimeMs: start + 900001),
        makeCandle(openTimeMs: start + 1800000, eventTimeMs: start + 1800001),
      ];

      await store.upsertAll(candles);

      final restored = await store.latestCandles(
        symbol: 'BTCUSDT',
        interval: MarketInterval.fifteenMinutes,
        limit: 2,
      );

      expect(restored, hasLength(2));
      expect(restored[0].openTimeMs, candles[2].openTimeMs);
      expect(restored[1].openTimeMs, candles[1].openTimeMs);
    });

    test('rejects a malformed batch before writing any of its candles',
        () async {
      const start = 1796258700000;
      final valid = makeCandle(
        openTimeMs: start,
        eventTimeMs: start + 1,
      );
      final invalid = makeCandle(
        openTimeMs: start + 900000,
        eventTimeMs: start + 900001,
        valid: false,
      );

      await expectLater(
        store.upsertAll([valid, invalid]),
        throwsFormatException,
      );

      final restored = await store.latestCandles(
        symbol: 'BTCUSDT',
        interval: MarketInterval.fifteenMinutes,
        limit: 10,
      );
      expect(restored, isEmpty);
    });

    test('keeps symbols and intervals isolated', () async {
      const start = 1796258700000;
      await store.upsert(
        makeCandle(openTimeMs: start, eventTimeMs: start + 1),
      );

      final hourly = makeCandle(
        openTimeMs: start,
        eventTimeMs: start + 1,
        interval: MarketInterval.oneHour,
      );
      await store.upsert(hourly);

      final result = await store.latestCandles(
        symbol: 'BTCUSDT',
        interval: MarketInterval.oneHour,
      );

      expect(result, hasLength(1));
      expect(result.single.interval, MarketInterval.oneHour);
    });
    test('restores a historical resume cursor after closing and reopening',
        () async {
      const openTime = 1796258700000;
      final candle = makeCandle(
        openTimeMs: openTime,
        eventTimeMs: openTime + 899999,
      );
      const nextCursor = openTime + 900000;

      await store.upsertHistoricalPage(
        [candle],
        nextOpenTimeMs: nextCursor,
      );
      await store.close();

      store = await SqliteCandleStore.open(
        factory: databaseFactoryFfi,
        databasePath: databasePath,
      );
      final cursors = await store.loadResumeCursors(symbol: 'BTCUSDT');

      expect(cursors[MarketInterval.fifteenMinutes], nextCursor);
    });

    test('does not move a historical resume cursor backwards', () async {
      const firstOpen = 1796258700000;
      final older = makeCandle(
        openTimeMs: firstOpen,
        eventTimeMs: firstOpen + 899999,
      );
      final newer = makeCandle(
        openTimeMs: firstOpen + 900000,
        eventTimeMs: firstOpen + 1799999,
      );

      await store.upsertHistoricalPage(
        [newer],
        nextOpenTimeMs: newer.openTimeMs,
      );
      await store.upsertHistoricalPage(
        [older],
        nextOpenTimeMs: older.openTimeMs,
      );

      final cursors = await store.loadResumeCursors(symbol: 'BTCUSDT');
      expect(cursors[MarketInterval.fifteenMinutes], newer.openTimeMs);
    });

    test('migrates a v1 database and seeds from its earliest stored candle',
        () async {
      const openTime = 1796258700000;
      final legacyCandle = makeCandle(
        openTimeMs: openTime,
        eventTimeMs: openTime + 899999,
      );

      await store.close();
      await databaseFactoryFfi.deleteDatabase(databasePath);

      final legacyDatabase = await databaseFactoryFfi.openDatabase(
        databasePath,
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
      await legacyDatabase.insert(
        'market_candles',
        legacyCandle.toDatabaseMap(),
      );
      final laterLegacyCandle = makeCandle(
        openTimeMs: openTime + 900000,
        eventTimeMs: openTime + 1799999,
      );
      await legacyDatabase.insert(
        'market_candles',
        laterLegacyCandle.toDatabaseMap(),
      );
      await legacyDatabase.close();

      store = await SqliteCandleStore.open(
        factory: databaseFactoryFfi,
        databasePath: databasePath,
      );
      final cursors = await store.loadResumeCursors(symbol: 'BTCUSDT');
      expect(cursors[MarketInterval.fifteenMinutes], openTime);

      await store.upsert(
        makeCandle(
          openTimeMs: openTime + 1800000,
          eventTimeMs: openTime + 2699999,
        ),
      );
      final unchanged = await store.loadResumeCursors(symbol: 'BTCUSDT');
      expect(unchanged[MarketInterval.fifteenMinutes], openTime);
    });

    test('reads an inclusive time window in ascending and descending order',
        () async {
      const start = 1796258700000;
      final candles = [
        makeCandle(openTimeMs: start, eventTimeMs: start + 1),
        makeCandle(openTimeMs: start + 900000, eventTimeMs: start + 900001),
        makeCandle(openTimeMs: start + 1800000, eventTimeMs: start + 1800001),
      ];
      await store.upsertAll(candles);

      final ascending = await store.candlesBetween(
        symbol: 'BTCUSDT',
        interval: MarketInterval.fifteenMinutes,
        fromOpenTimeMs: start + 900000,
        toOpenTimeMs: start + 1800000,
      );
      expect(
        ascending.map((candle) => candle.openTimeMs).toList(),
        [candles[1].openTimeMs, candles[2].openTimeMs],
      );

      final descending = await store.candlesBetween(
        symbol: 'BTCUSDT',
        interval: MarketInterval.fifteenMinutes,
        fromOpenTimeMs: start + 900000,
        toOpenTimeMs: start + 1800000,
        ascending: false,
      );
      expect(
        descending.map((candle) => candle.openTimeMs).toList(),
        [candles[2].openTimeMs, candles[1].openTimeMs],
      );
    });

    test('rejects reversed history bounds and invalid page limits', () async {
      await expectLater(
        store.candlesBetween(
          symbol: 'BTCUSDT',
          interval: MarketInterval.fifteenMinutes,
          fromOpenTimeMs: 2000,
          toOpenTimeMs: 1000,
        ),
        throwsArgumentError,
      );
      await expectLater(
        store.candlesBetween(
          symbol: 'BTCUSDT',
          interval: MarketInterval.fifteenMinutes,
          limit: 1001,
        ),
        throwsArgumentError,
      );
    });

    test('reports database size and candle counts by interval', () async {
      const start = 1796258700000;
      await store.upsertAll([
        makeCandle(openTimeMs: start, eventTimeMs: start + 1),
        makeCandle(
          openTimeMs: start + 900000,
          eventTimeMs: start + 900001,
        ),
        makeCandle(
          openTimeMs: start,
          eventTimeMs: start + 2,
          interval: MarketInterval.oneHour,
        ),
      ]);

      final snapshot = await store.storageSnapshot(symbol: 'BTCUSDT');

      expect(snapshot.databaseFileBytes, greaterThan(0));
      expect(snapshot.databasePageSizeBytes, greaterThan(0));
      expect(snapshot.databasePageCount, greaterThan(0));
      expect(snapshot.totalCandleCount, 3);
      expect(
        snapshot.candleCountsByInterval[MarketInterval.fifteenMinutes],
        2,
      );
      expect(
        snapshot.candleCountsByInterval[MarketInterval.oneHour],
        1,
      );
      expect(
        snapshot.activePageBytes,
        lessThanOrEqualTo(snapshot.allocatedPageBytes),
      );
    });

    test('does not advance the history cursor when a page is malformed',
        () async {
      const start = 1796258700000;
      final valid = makeCandle(
        openTimeMs: start,
        eventTimeMs: start + 1,
      );
      final invalid = makeCandle(
        openTimeMs: start + 900000,
        eventTimeMs: start + 900001,
        valid: false,
      );

      await expectLater(
        store.upsertHistoricalPage(
          [valid, invalid],
          nextOpenTimeMs: invalid.openTimeMs,
        ),
        throwsFormatException,
      );

      final cursors = await store.loadResumeCursors(symbol: 'BTCUSDT');
      expect(cursors, isEmpty);
    });

  });
}
