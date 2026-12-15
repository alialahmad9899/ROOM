import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/data/local/sqlite_candle_store.dart';
import 'package:orbit_ai/domain/market/candle.dart';
import 'package:orbit_ai/domain/market/market_interval.dart';
import 'package:orbit_ai/domain/market/market_catalog.dart';
import 'package:orbit_ai/domain/market/market_quote.dart';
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
    String instrumentId = 'crypto.spot.binance.BTC.USDT',
    String sourceId = 'binance_spot_public',
    MarketDataTransport transport = MarketDataTransport.rest,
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
      instrumentId: instrumentId,
      sourceId: sourceId,
      transport: transport,
    );
  }

  group('SqliteCandleStore integration', () {
    test('reports SQLite schema version 7 after opening', () async {
      expect(await store.schemaVersion, 7);
      expect(await store.countLatestQuotes(), 0);
    });


    test('stores only the latest quote per instrument/source and rejects older quotes', () async {
      const instrument = MarketCatalog.gccGoldXauUsd;
      final first = MarketQuote(
        instrumentId: instrument.id,
        symbol: instrument.symbol,
        sourceId: 'gcc_brokers_public_quotes',
        bid: 3662.60,
        ask: 3662.98,
        asOfUtc: DateTime.utc(2026, 12, 15, 10),
        receivedAtUtc: DateTime.utc(2026, 12, 15, 10, 0, 1),
      );
      expect(
        await store.saveLatestQuote(instrument: instrument, quote: first),
        isTrue,
      );

      final newer = MarketQuote(
        instrumentId: instrument.id,
        symbol: instrument.symbol,
        sourceId: first.sourceId,
        bid: 3663.10,
        ask: 3663.48,
        asOfUtc: DateTime.utc(2026, 12, 15, 10, 0, 2),
        receivedAtUtc: DateTime.utc(2026, 12, 15, 10, 0, 3),
      );
      expect(
        await store.saveLatestQuote(instrument: instrument, quote: newer),
        isTrue,
      );

      final stale = MarketQuote(
        instrumentId: instrument.id,
        symbol: instrument.symbol,
        sourceId: first.sourceId,
        bid: 3661,
        ask: 3662,
        asOfUtc: DateTime.utc(2026, 12, 15, 9, 59),
        receivedAtUtc: DateTime.utc(2026, 12, 15, 10, 0, 4),
      );
      expect(
        await store.saveLatestQuote(instrument: instrument, quote: stale),
        isFalse,
      );

      final latest = await store.latestQuote(
        instrument: instrument,
        sourceId: first.sourceId,
      );
      expect(latest?.bid, 3663.10);
      expect(latest?.ask, 3663.48);
      expect(latest?.isLive, isFalse);
      expect(await store.countLatestQuotes(), 1);
    });

    test(
      'keeps identical candle timestamps isolated by instrument and source',
      () async {
        const openTime = 1796258700000;
        final binance = makeCandle(
          openTimeMs: openTime,
          eventTimeMs: openTime + 100,
          close: 42100,
        );
        final alternateSource = makeCandle(
          openTimeMs: openTime,
          eventTimeMs: openTime + 200,
          close: 42200,
          sourceId: 'alternate_public',
        );
        final alternateInstrument = makeCandle(
          openTimeMs: openTime,
          eventTimeMs: openTime + 300,
          close: 42190,
          instrumentId: 'crypto.spot.othervenue.BTC.USDT',
          sourceId: 'othervenue_public',
        );
        final webSocketRevision = makeCandle(
          openTimeMs: openTime,
          eventTimeMs: openTime + 400,
          close: 42150,
          transport: MarketDataTransport.webSocket,
        );

        await store.upsertAll([
          binance,
          alternateSource,
          alternateInstrument,
        ]);
        await store.upsert(webSocketRevision);

        final first = await store.latestCandles(
          symbol: 'BTCUSDT',
          instrumentId: binance.instrumentId,
          sourceId: binance.sourceId,
          interval: MarketInterval.fifteenMinutes,
        );
        final second = await store.latestCandles(
          symbol: 'BTCUSDT',
          instrumentId: alternateSource.instrumentId,
          sourceId: alternateSource.sourceId,
          interval: MarketInterval.fifteenMinutes,
        );
        final third = await store.latestCandles(
          symbol: 'BTCUSDT',
          instrumentId: alternateInstrument.instrumentId,
          sourceId: alternateInstrument.sourceId,
          interval: MarketInterval.fifteenMinutes,
        );

        expect(first, hasLength(1));
        expect(first.single.close, 42150);
        expect(first.single.transport, MarketDataTransport.webSocket);
        expect(second.single.close, 42200);
        expect(third.single.close, 42190);

        await expectLater(
          store.latestCandles(
            symbol: 'BTCUSDT',
            interval: MarketInterval.fifteenMinutes,
          ),
          throwsStateError,
        );
        await expectLater(
          store.loadResumeCursors(symbol: 'BTCUSDT'),
          throwsStateError,
        );
        await expectLater(
          store.storageSnapshot(symbol: 'BTCUSDT'),
          throwsStateError,
        );
      },
    );

    test(
      'keeps historical resume cursors independent for each instrument/source',
      () async {
        const openTime = 1796258700000;
        final binance = makeCandle(
          openTimeMs: openTime,
          eventTimeMs: openTime + 899999,
        );
        final alternate = makeCandle(
          openTimeMs: openTime,
          eventTimeMs: openTime + 899999,
          sourceId: 'alternate_public',
        );

        await store.upsertHistoricalPage(
          [binance],
          nextOpenTimeMs: openTime + 900000,
        );
        await store.upsertHistoricalPage(
          [alternate],
          nextOpenTimeMs: openTime + 1800000,
        );

        final binanceCursor = await store.loadResumeCursors(
          symbol: 'BTCUSDT',
          instrumentId: binance.instrumentId,
          sourceId: binance.sourceId,
        );
        final alternateCursor = await store.loadResumeCursors(
          symbol: 'BTCUSDT',
          instrumentId: alternate.instrumentId,
          sourceId: alternate.sourceId,
        );

        expect(
          binanceCursor[MarketInterval.fifteenMinutes],
          openTime + 900000,
        );
        expect(
          alternateCursor[MarketInterval.fifteenMinutes],
          openTime + 1800000,
        );
      },
    );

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

    test(
      'rejects duplicate candle timestamps inside a historical page',
      () async {
        const openTime = 1796258700000;
        final candle = makeCandle(
          openTimeMs: openTime,
          eventTimeMs: openTime + 899999,
        );

        await expectLater(
          store.upsertHistoricalPage(
            [candle, candle],
            nextOpenTimeMs: openTime + 900000,
          ),
          throwsArgumentError,
        );
        expect(
          await store.latestCandles(
            symbol: 'BTCUSDT',
            interval: MarketInterval.fifteenMinutes,
          ),
          isEmpty,
        );
        expect(
          await store.loadResumeCursors(symbol: 'BTCUSDT'),
          isEmpty,
        );
      },
    );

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
      final legacyMap = legacyCandle.toDatabaseMap()
        ..remove('instrument_id')
        ..remove('transport')
        ..['source_id'] = 'binance_public_ws';
      await legacyDatabase.insert('market_candles', legacyMap);
      final laterLegacyCandle = makeCandle(
        openTimeMs: openTime + 900000,
        eventTimeMs: openTime + 1799999,
      );
      final laterLegacyMap = laterLegacyCandle.toDatabaseMap()
        ..remove('instrument_id')
        ..remove('transport')
        ..['source_id'] = 'binance_public_ws';
      await legacyDatabase.insert('market_candles', laterLegacyMap);
      await legacyDatabase.close();

      store = await SqliteCandleStore.open(
        factory: databaseFactoryFfi,
        databasePath: databasePath,
      );
      final cursors = await store.loadResumeCursors(symbol: 'BTCUSDT');
      expect(cursors[MarketInterval.fifteenMinutes], openTime);
      final migratedCandles = await store.latestCandles(
        symbol: 'BTCUSDT',
        interval: MarketInterval.fifteenMinutes,
        limit: 10,
      );
      expect(migratedCandles, hasLength(2));
      expect(
        migratedCandles.first.instrumentId,
        'crypto.spot.binance.BTC.USDT',
      );
      expect(migratedCandles.first.transport, MarketDataTransport.webSocket);
      expect(migratedCandles.first.sourceId, 'binance_spot_public');

      await store.upsert(
        makeCandle(
          openTimeMs: openTime + 1800000,
          eventTimeMs: openTime + 2699999,
        ),
      );
      final unchanged = await store.loadResumeCursors(symbol: 'BTCUSDT');
      expect(unchanged[MarketInterval.fifteenMinutes], openTime);
    });

    test('migrates a v2 database through current schema without losing sync cursors', () async {
      const openTime = 1796258700000;
      await store.close();
      await databaseFactoryFfi.deleteDatabase(databasePath);

      final versionTwoDatabase = await databaseFactoryFfi.openDatabase(
        databasePath,
        options: sqflite.OpenDatabaseOptions(
          version: 2,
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
            await db.execute('''
              CREATE TABLE market_sync_state (
                symbol TEXT NOT NULL,
                interval_code TEXT NOT NULL,
                resume_open_time_ms INTEGER NOT NULL,
                updated_at_ms INTEGER NOT NULL,
                PRIMARY KEY (symbol, interval_code)
              )
            ''');
          },
        ),
      );

      final previousCandle = makeCandle(
        openTimeMs: openTime,
        eventTimeMs: openTime + 899999,
      );
      final legacyMap = previousCandle.toDatabaseMap()
        ..remove('instrument_id')
        ..remove('transport')
        ..['source_id'] = 'binance_spot_rest';
      await versionTwoDatabase.insert('market_candles', legacyMap);
      await versionTwoDatabase.insert('market_sync_state', {
        'symbol': 'BTCUSDT',
        'interval_code': '15m',
        'resume_open_time_ms': openTime,
        'updated_at_ms': openTime + 900000,
      });
      await versionTwoDatabase.close();

      store = await SqliteCandleStore.open(
        factory: databaseFactoryFfi,
        databasePath: databasePath,
      );

      final migrated = await store.latestCandles(
        symbol: 'BTCUSDT',
        interval: MarketInterval.fifteenMinutes,
      );
      expect(migrated, hasLength(1));
      expect(migrated.single.instrumentId, 'crypto.spot.binance.BTC.USDT');
      expect(migrated.single.transport, MarketDataTransport.rest);
      expect(migrated.single.sourceId, 'binance_spot_public');

      final cursors = await store.loadResumeCursors(symbol: 'BTCUSDT');
      expect(cursors[MarketInterval.fifteenMinutes], openTime);
    });

    test(
      'migrates v3 cursors safely when multiple sources share one symbol',
      () async {
        const openTime = 1796258700000;

        await store.close();
        await databaseFactoryFfi.deleteDatabase(databasePath);

        final versionThreeDatabase = await databaseFactoryFfi.openDatabase(
          databasePath,
          options: sqflite.OpenDatabaseOptions(
            version: 3,
            onCreate: (db, version) async {
              await db.execute('''
                CREATE TABLE market_candles (
                  symbol TEXT NOT NULL,
                  instrument_id TEXT NOT NULL,
                  transport TEXT NOT NULL,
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
              await db.execute('''
                CREATE INDEX idx_market_candles_instrument_recent
                ON market_candles(instrument_id, interval_code, open_time_ms DESC)
              ''');
              await db.execute('''
                CREATE TABLE market_sync_state (
                  symbol TEXT NOT NULL,
                  interval_code TEXT NOT NULL,
                  resume_open_time_ms INTEGER NOT NULL,
                  updated_at_ms INTEGER NOT NULL,
                  PRIMARY KEY (symbol, interval_code)
                )
              ''');
            },
          ),
        );

        final binanceCandle = makeCandle(
          openTimeMs: openTime,
          eventTimeMs: openTime + 899999,
          instrumentId: 'crypto.spot.binance.BTC.USDT',
          // v3 stored the old alias; the v4 migration must normalize it.
          sourceId: 'binance_public',
        );
        final alternateCandle = makeCandle(
          openTimeMs: openTime + 900000,
          eventTimeMs: openTime + 1799999,
          instrumentId: 'crypto.spot.alternate.BTC.USDT',
          sourceId: 'alternate_public',
        );
        await versionThreeDatabase.insert(
          'market_candles',
          binanceCandle.toDatabaseMap(),
        );
        await versionThreeDatabase.insert(
          'market_candles',
          alternateCandle.toDatabaseMap(),
        );
        await versionThreeDatabase.insert('market_sync_state', {
          'symbol': 'BTCUSDT',
          'interval_code': '15m',
          'resume_open_time_ms': openTime + 1800000,
          'updated_at_ms': openTime + 2700000,
        });
        await versionThreeDatabase.close();

        store = await SqliteCandleStore.open(
          factory: databaseFactoryFfi,
          databasePath: databasePath,
        );

        final binanceCursors = await store.loadResumeCursors(
          symbol: 'BTCUSDT',
          instrumentId: 'crypto.spot.binance.BTC.USDT',
          sourceId: 'binance_spot_public',
        );
        final alternateCursors = await store.loadResumeCursors(
          symbol: 'BTCUSDT',
          instrumentId: 'crypto.spot.alternate.BTC.USDT',
          sourceId: 'alternate_public',
        );

        expect(
          binanceCursors[MarketInterval.fifteenMinutes],
          openTime,
        );
        expect(
          alternateCursors[MarketInterval.fifteenMinutes],
          openTime + 900000,
        );

        final binanceRows = await store.latestCandles(
          symbol: 'BTCUSDT',
          instrumentId: 'crypto.spot.binance.BTC.USDT',
          sourceId: 'binance_spot_public',
          interval: MarketInterval.fifteenMinutes,
        );
        final alternateRows = await store.latestCandles(
          symbol: 'BTCUSDT',
          instrumentId: 'crypto.spot.alternate.BTC.USDT',
          sourceId: 'alternate_public',
          interval: MarketInterval.fifteenMinutes,
        );
        expect(binanceRows.single.openTimeMs, openTime);
        expect(alternateRows.single.openTimeMs, openTime + 900000);
      },
    );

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

    test(
      'includes SQLite sidecars in physical storage and backup estimates',
      () async {
      final walFile = File('$databasePath-wal');
      final shmFile = File('$databasePath-shm');
      const walBytes = 4096;
      const shmBytes = 32768;
      await walFile.writeAsBytes(List<int>.filled(walBytes, 0));
      await shmFile.writeAsBytes(List<int>.filled(shmBytes, 0));

      final snapshot = await store.storageSnapshot(symbol: 'BTCUSDT');

      expect(snapshot.databaseWalFileBytes, walBytes);
      expect(snapshot.databaseShmFileBytes, shmBytes);
      expect(snapshot.databaseJournalFileBytes, 0);
      expect(
        snapshot.physicalFileBytes,
        snapshot.databaseFileBytes + walBytes + shmBytes,
      );
      final conservativeBytes =
          snapshot.physicalFileBytes > snapshot.allocatedPageBytes
              ? snapshot.physicalFileBytes
              : snapshot.allocatedPageBytes;
      expect(
        snapshot.estimatedBackupWorkingBytes,
        conservativeBytes * 4 + 8 * 1024 * 1024,
      );
    });

    test(
      'caps streamed backup output and deletes the partial archive on overflow',
      () async {
        const start = 1796258700000;
        await store.upsert(
          makeCandle(
            openTimeMs: start,
            eventTimeMs: start + 899999,
          ),
        );

        final baseline = await store.exportBackup(
          symbol: 'BTCUSDT',
          instrumentId: 'crypto.spot.binance.BTC.USDT',
          sourceId: 'binance_spot_public',
          directory: temporaryDirectory,
        );
        final cappedDirectory = Directory(
          p.join(temporaryDirectory.path, 'capped-export'),
        );

        await expectLater(
          store.exportBackup(
            symbol: 'BTCUSDT',
            instrumentId: 'crypto.spot.binance.BTC.USDT',
            sourceId: 'binance_spot_public',
            directory: cappedDirectory,
            maxBytes: await baseline.length() - 1,
          ),
          throwsStateError,
        );

        expect(await cappedDirectory.exists(), isTrue);
        expect(await cappedDirectory.list().toList(), isEmpty);
      },
    );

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

    test('exports and restores a checksummed backup into another database',
        () async {
      const start = 1796258700000;
      final older = makeCandle(
        openTimeMs: start,
        eventTimeMs: start + 899999,
        close: 42120,
      );
      final newer = makeCandle(
        openTimeMs: start + 900000,
        eventTimeMs: start + 1799999,
        close: 42135,
      );

      await store.upsertHistoricalPage(
        [older, newer],
        nextOpenTimeMs: newer.openTimeMs,
      );
      // A second source may store the same symbol and timestamp. It must not
      // leak into a backup scoped to the Binance instrument/source.
      await store.upsert(
        makeCandle(
          openTimeMs: older.openTimeMs,
          eventTimeMs: older.eventTimeMs + 100,
          close: 42150,
          instrumentId: 'crypto.spot.alternate.BTC.USDT',
          sourceId: 'alternate_public',
        ),
      );
      final backup = await store.exportBackup(
        symbol: 'BTCUSDT',
        instrumentId: 'crypto.spot.binance.BTC.USDT',
        sourceId: 'binance_spot_public',
        directory: temporaryDirectory,
        pageSize: 1,
      );
      expect(await backup.exists(), isTrue);
      expect(await backup.length(), greaterThan(0));

      final restoredStore = await SqliteCandleStore.open(
        factory: databaseFactoryFfi,
        databasePath: p.join(
          temporaryDirectory.path,
          'restored_orbit_ai.db',
        ),
      );
      try {
        final report = await restoredStore.importBackup(
          backup,
          expectedSymbol: 'BTCUSDT',
        );

        expect(report.symbol, 'BTCUSDT');
        expect(report.candleRecords, 2);
        expect(report.cursorRecords, 1);

        final restored = await restoredStore.latestCandles(
          symbol: 'BTCUSDT',
          interval: MarketInterval.fifteenMinutes,
          limit: 10,
        );
        expect(restored, hasLength(2));
        expect(restored.first.close, newer.close);
        expect(restored.last.close, older.close);
        final alternateRows = await restoredStore.latestCandles(
          symbol: 'BTCUSDT',
          instrumentId: 'crypto.spot.alternate.BTC.USDT',
          sourceId: 'alternate_public',
          interval: MarketInterval.fifteenMinutes,
        );
        expect(alternateRows, isEmpty);

        final cursors = await restoredStore.loadResumeCursors(
          symbol: 'BTCUSDT',
        );
        expect(
          cursors[MarketInterval.fifteenMinutes],
          newer.openTimeMs,
        );
      } finally {
        await restoredStore.close();
      }
    });

    test(
      'restores a v2 backup created with a legacy Binance source alias',
      () async {
        const instrumentId = 'crypto.spot.binance.BTC.USDT';
        const canonicalSourceId = 'binance_spot_public';
        const legacySourceId = 'binance_public';
        const openTime = 1796258700000;

        final candle = makeCandle(
          openTimeMs: openTime,
          eventTimeMs: openTime + 899999,
          sourceId: legacySourceId,
        );
        final records = [
          jsonEncode({
            'record': 'header',
            'format_version': 2,
            'symbol': 'BTCUSDT',
            'instrument_id': instrumentId,
            'source_id': legacySourceId,
            'exported_at_utc': DateTime.utc(2026, 12, 3).toIso8601String(),
          }),
          jsonEncode({
            'record': 'candle',
            'data': candle.toDatabaseMap(),
          }),
          jsonEncode({
            'record': 'cursor',
            'symbol': 'BTCUSDT',
            'instrument_id': instrumentId,
            'source_id': legacySourceId,
            'interval_code': '15m',
            'resume_open_time_ms': openTime + 900000,
          }),
        ];
        final digest = sha256
            .convert(utf8.encode('${records.join('\n')}\n'))
            .toString();
        final backup = File(
          p.join(temporaryDirectory.path, 'legacy_v2.orbitbackup'),
        );
        await backup.writeAsString(
          '${records.join('\n')}\n'
          '${jsonEncode({
            'record': 'footer',
            'candle_count': 1,
            'sha256': digest,
          })}\n',
        );

        final restoredStore = await SqliteCandleStore.open(
          factory: databaseFactoryFfi,
          databasePath: p.join(
            temporaryDirectory.path,
            'legacy_v2_target.db',
          ),
        );
        try {
          final report = await restoredStore.importBackup(
            backup,
            expectedSymbol: 'BTCUSDT',
            expectedInstrumentId: instrumentId,
            expectedSourceId: canonicalSourceId,
          );
          expect(report.candleRecords, 1);
          final restored = await restoredStore.latestCandles(
            symbol: 'BTCUSDT',
            instrumentId: instrumentId,
            sourceId: canonicalSourceId,
            interval: MarketInterval.fifteenMinutes,
          );
          expect(restored, hasLength(1));
          expect(restored.single.sourceId, canonicalSourceId);

          final cursors = await restoredStore.loadResumeCursors(
            symbol: 'BTCUSDT',
            instrumentId: instrumentId,
            sourceId: canonicalSourceId,
          );
          expect(
            cursors[MarketInterval.fifteenMinutes],
            openTime + 900000,
          );
        } finally {
          await restoredStore.close();
        }
      },
    );

    test('rejects a checksum-tampered backup before changing the target DB',
        () async {
      const start = 1796258700000;
      final candle = makeCandle(
        openTimeMs: start,
        eventTimeMs: start + 899999,
        close: 42125,
      );
      await store.upsertHistoricalPage(
        [candle],
        nextOpenTimeMs: candle.openTimeMs,
      );

      final backup = await store.exportBackup(
        symbol: 'BTCUSDT',
        instrumentId: 'crypto.spot.binance.BTC.USDT',
        sourceId: 'binance_spot_public',
        directory: temporaryDirectory,
      );
      final records = await backup.readAsLines();
      final candleIndex = records.indexWhere(
        (line) => line.contains('"record":"candle"'),
      );
      expect(candleIndex, greaterThan(0));
      records[candleIndex] = records[candleIndex].replaceFirst(
        '"close":42125.0',
        '"close":42126.0',
      );
      expect(records[candleIndex], contains('"close":42126.0'));

      final tampered = File(
        p.join(temporaryDirectory.path, 'tampered.orbitbackup'),
      );
      await tampered.writeAsString('${records.join('\n')}\n');

      final restoredStore = await SqliteCandleStore.open(
        factory: databaseFactoryFfi,
        databasePath: p.join(
          temporaryDirectory.path,
          'tampered_target.db',
        ),
      );
      try {
        await expectLater(
          restoredStore.importBackup(
            tampered,
            expectedSymbol: 'BTCUSDT',
          ),
          throwsFormatException,
        );
        expect(
          await restoredStore.latestCandles(
            symbol: 'BTCUSDT',
            interval: MarketInterval.fifteenMinutes,
            limit: 10,
          ),
          isEmpty,
        );
        expect(
          await restoredStore.loadResumeCursors(symbol: 'BTCUSDT'),
          isEmpty,
        );
      } finally {
        await restoredStore.close();
      }
    });

    test(
      'rejects a backup record that exceeds the bounded parser line length',
      () async {
        final oversizedBackup = File(
          p.join(temporaryDirectory.path, 'oversized_record.orbitbackup'),
        );
        await oversizedBackup.writeAsString(
          String.fromCharCodes(List<int>.filled(64 * 1024 + 1, 120)),
        );

        await expectLater(
          store.importBackup(
            oversizedBackup,
            expectedSymbol: 'BTCUSDT',
          ),
          throwsFormatException,
        );

        expect(
          await store.latestCandles(
            symbol: 'BTCUSDT',
            interval: MarketInterval.fifteenMinutes,
            limit: 10,
          ),
          isEmpty,
        );
        expect(
          await store.loadResumeCursors(symbol: 'BTCUSDT'),
          isEmpty,
        );
      },
    );

    test('rejects a backup for a different market symbol before importing',
        () async {
      const start = 1796258700000;
      await store.upsert(
        makeCandle(
          openTimeMs: start,
          eventTimeMs: start + 1,
        ),
      );
      final backup = await store.exportBackup(
        symbol: 'BTCUSDT',
        instrumentId: 'crypto.spot.binance.BTC.USDT',
        sourceId: 'binance_spot_public',
        directory: temporaryDirectory,
      );

      final restoredStore = await SqliteCandleStore.open(
        factory: databaseFactoryFfi,
        databasePath: p.join(
          temporaryDirectory.path,
          'wrong_symbol_target.db',
        ),
      );
      try {
        await expectLater(
          restoredStore.importBackup(
            backup,
            expectedSymbol: 'ETHUSDT',
          ),
          throwsFormatException,
        );
        expect(
          await restoredStore.latestCandles(
            symbol: 'ETHUSDT',
            interval: MarketInterval.fifteenMinutes,
          ),
          isEmpty,
        );
      } finally {
        await restoredStore.close();
      }
    });

    test('oldestCandles returns earliest records in ascending order', () async {
      final values = [
        makeCandle(openTimeMs: 1796258700000, eventTimeMs: 1796258700100),
        makeCandle(openTimeMs: 1796259600000, eventTimeMs: 1796259600100),
        makeCandle(openTimeMs: 1796260500000, eventTimeMs: 1796260500100),
      ];
      await store.upsertAll(values);
      final oldest = await store.oldestCandles(
        symbol: 'BTCUSDT',
        instrumentId: 'crypto.spot.binance.BTC.USDT',
        sourceId: 'binance_spot_public',
        interval: MarketInterval.fifteenMinutes,
        limit: 2,
      );
      expect(oldest.map((candle) => candle.openTimeMs), [
        1796258700000,
        1796259600000,
      ]);
    });


  });
}
