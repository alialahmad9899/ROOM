import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/data/local/sqlite_candle_store.dart';
import 'package:orbit_ai/domain/market/candle.dart';
import 'package:orbit_ai/domain/market/market_interval.dart';
import 'package:path/path.dart' as p;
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
  });
}
