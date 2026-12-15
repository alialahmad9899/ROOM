import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/data/local/sqlite_candle_store.dart';
import 'package:orbit_ai/domain/market/market_interval.dart';
import 'package:orbit_ai/domain/market/strategy_assessment.dart';
import 'package:orbit_ai/domain/market/strategy_candidate_record.dart';
import 'package:orbit_ai/domain/market/strategy_lifecycle_evaluator.dart';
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
      'orbit_ai_candidate_store_test_',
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

  final createdAt = DateTime.utc(2026, 12, 1, 10, 20);
  final validUntil = DateTime.utc(2026, 12, 1, 12);
  final latestClosedCandleAt = DateTime.utc(2026, 12, 1, 10, 25);

  const pricePlan = StrategyPricePlan(
    referenceEntryPrice: 100,
    stopLoss: 95,
    riskDistance: 5,
    riskDistanceAtr: 2.5,
    targets: [
      StrategyPriceTarget(multipleR: 1, price: 105),
      StrategyPriceTarget(multipleR: 2, price: 110),
      StrategyPriceTarget(multipleR: 3, price: 115),
    ],
  );

  StrategyAssessment makeAssessment() {
    return StrategyAssessment(
      strategy: BaselineStrategyKind.trendFollowing,
      interval: MarketInterval.oneHour,
      direction: StrategyDirection.long,
      status: StrategyAssessmentStatus.monitoring,
      reason: 'توافق الاتجاه والزخم والبنية',
      evidence: const ['4h aligned', 'daily aligned', 'momentum confirmed'],
      pricePlan: pricePlan,
    );
  }

  Future<bool> createCandidate({
    String candidateId = 'btc-trend-1h-20261201-1000',
    DateTime? created,
    DateTime? expiry,
    StrategyAssessment? candidate,
  }) {
    return store.saveStrategyCandidate(
      candidateId: candidateId,
      symbol: 'BTCUSDT',
      instrumentId: 'crypto.spot.binance.BTC.USDT',
      sourceId: 'binance_spot_public',
      assessment: candidate ?? makeAssessment(),
      createdAt: created ?? createdAt,
      validUntil: expiry ?? validUntil,
    );
  }

  StrategyLifecycleResult lifecycle({
    StrategyLifecycleStatus status = StrategyLifecycleStatus.monitoring,
    double price = 102,
    DateTime? at,
    DateTime? candleAt,
    StrategyPriceTarget? reachedTarget,
    Iterable<StrategyPriceTarget> reachedTargets = const [],
    double? high,
    double? low,
    DateTime? entryAt,
    String? reason,
  }) {
    final allReachedTargets = reachedTargets.isNotEmpty
        ? reachedTargets
        : reachedTarget == null
            ? const <StrategyPriceTarget>[]
            : [reachedTarget];
    return StrategyLifecycleResult(
      status: status,
      reason: reason ?? status.name,
      evaluatedAt: at ?? DateTime.utc(2026, 12, 1, 10, 30),
      latestPrice: price,
      latestCandleHigh: high ?? price,
      latestCandleLow: low ?? price,
      latestClosedCandleAt: candleAt ?? latestClosedCandleAt,
      entryReachedAt: entryAt,
      reachedTargets: allReachedTargets,
    );
  }

  test('persists candidate definition and creation event across database reopen',
      () async {
    expect(await createCandidate(), isTrue);
    final eventsBeforeClose = await store.loadStrategyCandidateEvents(
      'btc-trend-1h-20261201-1000',
    );
    expect(eventsBeforeClose, hasLength(1));
    expect(eventsBeforeClose.single.type, StrategyCandidateEventType.created);

    await store.close();
    store = await SqliteCandleStore.open(
      factory: databaseFactoryFfi,
      databasePath: databasePath,
    );

    final restored = await store.loadStrategyCandidate(
      'btc-trend-1h-20261201-1000',
    );
    expect(restored, isNotNull);
    expect(restored!.createdAt, createdAt);
    expect(restored.validUntil, validUntil);
    expect(restored.status, StrategyLifecycleStatus.monitoring);
    expect(restored.referenceEntryPrice, 100);
    expect(restored.targets, hasLength(3));
    expect(restored.evidence, hasLength(3));
    expect(restored.lastEvaluatedAt, isNull);
    expect(restored.latestClosedCandleAt, isNull);
  });

  test('exports and restores candidate definitions and lifecycle events in v3',
      () async {
    await createCandidate();
    await store.applyStrategyCandidateLifecycle(
      candidateId: 'btc-trend-1h-20261201-1000',
      result: lifecycle(
        status: StrategyLifecycleStatus.entryReached,
        price: 100,
        high: 101,
        low: 99,
        entryAt: DateTime.utc(2026, 12, 1, 10, 25),
        candleAt: DateTime.utc(2026, 12, 1, 10, 25),
      ),
    );

    final backup = await store.exportBackup(
      symbol: 'BTCUSDT',
      instrumentId: 'crypto.spot.binance.BTC.USDT',
      sourceId: 'binance_spot_public',
      directory: temporaryDirectory,
      pageSize: 1,
    );
    final backupLines = await backup.readAsLines();
    final header = jsonDecode(backupLines.first) as Map<String, dynamic>;
    expect(header['format_version'], 3);
    expect(
      backupLines.where((line) => line.contains('"record":"candidate"')),
      hasLength(1),
    );
    expect(
      backupLines.where((line) => line.contains('"record":"candidate_event"')),
      hasLength(2),
    );

    final restoredStore = await SqliteCandleStore.open(
      factory: databaseFactoryFfi,
      databasePath: p.join(temporaryDirectory.path, 'v3_restored.db'),
    );
    try {
      final report = await restoredStore.importBackup(
        backup,
        expectedSymbol: 'BTCUSDT',
        expectedInstrumentId: 'crypto.spot.binance.BTC.USDT',
        expectedSourceId: 'binance_spot_public',
      );
      expect(report.candidateRecords, 1);
      expect(report.candidateEventRecords, 2);

      final candidate = await restoredStore.loadStrategyCandidate(
        'btc-trend-1h-20261201-1000',
      );
      expect(candidate, isNotNull);
      expect(candidate!.status, StrategyLifecycleStatus.entryReached);
      expect(candidate.createdAt, createdAt);
      expect(candidate.validUntil, validUntil);

      final events = await restoredStore.loadStrategyCandidateEvents(
        candidate.candidateId,
      );
      expect(events, hasLength(2));
      expect(events.first.type, StrategyCandidateEventType.created);
      expect(events.last.type, StrategyCandidateEventType.entryReached);

      final repeatedImport = await restoredStore.importBackup(
        backup,
        expectedSymbol: 'BTCUSDT',
        expectedInstrumentId: 'crypto.spot.binance.BTC.USDT',
        expectedSourceId: 'binance_spot_public',
      );
      expect(repeatedImport.candidateRecords, 0);
      expect(repeatedImport.candidateEventRecords, 0);
      expect(
        await restoredStore.loadStrategyCandidateEvents(candidate.candidateId),
        hasLength(2),
      );
    } finally {
      await restoredStore.close();
    }
  });

  test('v3 restore never downgrades a newer local candidate state', () async {
    await createCandidate();
    final backup = await store.exportBackup(
      symbol: 'BTCUSDT',
      instrumentId: 'crypto.spot.binance.BTC.USDT',
      sourceId: 'binance_spot_public',
      directory: temporaryDirectory,
    );

    final targetStore = await SqliteCandleStore.open(
      factory: databaseFactoryFfi,
      databasePath: p.join(temporaryDirectory.path, 'merge_target.db'),
    );
    try {
      await targetStore.saveStrategyCandidate(
        candidateId: 'btc-trend-1h-20261201-1000',
        symbol: 'BTCUSDT',
        instrumentId: 'crypto.spot.binance.BTC.USDT',
        sourceId: 'binance_spot_public',
        assessment: makeAssessment(),
        createdAt: createdAt,
        validUntil: validUntil,
      );
      await targetStore.applyStrategyCandidateLifecycle(
        candidateId: 'btc-trend-1h-20261201-1000',
        result: lifecycle(
          status: StrategyLifecycleStatus.entryReached,
          price: 100,
          high: 101,
          low: 99,
          entryAt: DateTime.utc(2026, 12, 1, 10, 25),
          candleAt: DateTime.utc(2026, 12, 1, 10, 25),
        ),
      );

      final report = await targetStore.importBackup(
        backup,
        expectedSymbol: 'BTCUSDT',
        expectedInstrumentId: 'crypto.spot.binance.BTC.USDT',
        expectedSourceId: 'binance_spot_public',
      );
      expect(report.candidateRecords, 0);
      expect(report.candidateEventRecords, 0);

      final candidate = await targetStore.loadStrategyCandidate(
        'btc-trend-1h-20261201-1000',
      );
      expect(candidate!.status, StrategyLifecycleStatus.entryReached);
      expect(candidate.entryReachedAt, DateTime.utc(2026, 12, 1, 10, 25));
      expect(
        await targetStore.loadStrategyCandidateEvents(candidate.candidateId),
        hasLength(2),
      );
    } finally {
      await targetStore.close();
    }
  });

  test('duplicate candidate creation never resets original timestamps or plan',
      () async {
    expect(await createCandidate(), isTrue);
    expect(
      await createCandidate(
        created: createdAt.add(const Duration(minutes: 30)),
        expiry: validUntil.add(const Duration(hours: 8)),
      ),
      isFalse,
    );

    final restored = await store.loadStrategyCandidate(
      'btc-trend-1h-20261201-1000',
    );
    expect(restored!.createdAt, createdAt);
    expect(restored.validUntil, validUntil);
    expect(restored.referenceEntryPrice, 100);
    expect(
      await store.loadStrategyCandidateEvents(
        'btc-trend-1h-20261201-1000',
      ),
      hasLength(1),
    );
  });

  test('records stale-to-monitoring transitions in chronological order',
      () async {
    await createCandidate();
    expect(
      await store.applyStrategyCandidateLifecycle(
        candidateId: 'btc-trend-1h-20261201-1000',
        result: lifecycle(
          status: StrategyLifecycleStatus.dataStale,
          at: DateTime.utc(2026, 12, 1, 10, 20),
          candleAt: DateTime.utc(2026, 12, 1, 10, 20),
        ),
      ),
      isTrue,
    );
    expect(
      await store.applyStrategyCandidateLifecycle(
        candidateId: 'btc-trend-1h-20261201-1000',
        result: lifecycle(
          at: DateTime.utc(2026, 12, 1, 10, 25),
          candleAt: DateTime.utc(2026, 12, 1, 10, 25),
          price: 103,
        ),
      ),
      isTrue,
    );

    final events = await store.loadStrategyCandidateEvents(
      'btc-trend-1h-20261201-1000',
    );
    expect(events.map((event) => event.toStatus).toList(), [
      StrategyLifecycleStatus.monitoring,
      StrategyLifecycleStatus.dataStale,
      StrategyLifecycleStatus.monitoring,
    ]);
    expect(events[1].type, StrategyCandidateEventType.lifecycleTransition);
    expect(events[1].fromStatus, StrategyLifecycleStatus.monitoring);
    expect(events[1].latestClosedCandleAt, DateTime.utc(2026, 12, 1, 10, 20));
    expect(events[2].fromStatus, StrategyLifecycleStatus.dataStale);

    final saved = await store.loadStrategyCandidate(
      'btc-trend-1h-20261201-1000',
    );
    expect(saved!.latestPrice, 103);
    expect(saved.lastEvaluatedAt, DateTime.utc(2026, 12, 1, 10, 25));
    expect(saved.latestClosedCandleAt, latestClosedCandleAt);
  });

  test('records higher target progress without duplicating lower targets',
      () async {
    await createCandidate();
    expect(
      await store.applyStrategyCandidateLifecycle(
        candidateId: 'btc-trend-1h-20261201-1000',
        result: lifecycle(
          status: StrategyLifecycleStatus.targetReached,
          price: 106,
          high: 106,
          low: 104,
          candleAt: DateTime.utc(2026, 12, 1, 10, 25),
          entryAt: DateTime.utc(2026, 12, 1, 10, 25),
          reachedTarget: pricePlan.targets[0],
        ),
      ),
      isTrue,
    );
    expect(
      await store.applyStrategyCandidateLifecycle(
        candidateId: 'btc-trend-1h-20261201-1000',
        result: lifecycle(
          status: StrategyLifecycleStatus.targetReached,
          price: 111,
          high: 111,
          low: 108,
          at: DateTime.utc(2026, 12, 1, 10, 35),
          candleAt: DateTime.utc(2026, 12, 1, 10, 35),
          entryAt: DateTime.utc(2026, 12, 1, 10, 25),
          reachedTarget: pricePlan.targets[1],
        ),
      ),
      isTrue,
    );
    expect(
      await store.applyStrategyCandidateLifecycle(
        candidateId: 'btc-trend-1h-20261201-1000',
        result: lifecycle(
          status: StrategyLifecycleStatus.targetReached,
          price: 109,
          high: 109,
          low: 108,
          at: DateTime.utc(2026, 12, 1, 10, 40),
          candleAt: DateTime.utc(2026, 12, 1, 10, 40),
          entryAt: DateTime.utc(2026, 12, 1, 10, 25),
          reachedTarget: pricePlan.targets[1],
        ),
      ),
      isTrue,
    );

    final record = await store.loadStrategyCandidate(
      'btc-trend-1h-20261201-1000',
    );
    expect(record!.status, StrategyLifecycleStatus.targetReached);
    expect(record.reachedTarget?.multipleR, 2);
    expect(
      await store.finalizeStrategyCandidateEvaluation(
        candidateId: 'btc-trend-1h-20261201-1000',
        evaluatedAt: DateTime.utc(2026, 12, 1, 10, 41),
        reason: 'لم تُبلَغ كل الأهداف.',
      ),
      isFalse,
    );
    final events = await store.loadStrategyCandidateEvents(
      'btc-trend-1h-20261201-1000',
    );
    expect(events.map((event) => event.type).toList(), [
      StrategyCandidateEventType.created,
      StrategyCandidateEventType.entryReached,
      StrategyCandidateEventType.targetProgress,
      StrategyCandidateEventType.targetProgress,
    ]);
  });

  test('terminal invalidation cannot be reversed by a later stale update',
      () async {
    await createCandidate();
    await store.applyStrategyCandidateLifecycle(
      candidateId: 'btc-trend-1h-20261201-1000',
      result: lifecycle(
        status: StrategyLifecycleStatus.invalidated,
        price: 95,
      ),
    );
    final applied = await store.applyStrategyCandidateLifecycle(
      candidateId: 'btc-trend-1h-20261201-1000',
      result: lifecycle(
        status: StrategyLifecycleStatus.monitoring,
        at: DateTime.utc(2026, 12, 1, 10, 40),
      ),
    );

    expect(applied, isFalse);
    final record = await store.loadStrategyCandidate(
      'btc-trend-1h-20261201-1000',
    );
    expect(record!.status, StrategyLifecycleStatus.invalidated);
    expect(
      await store.loadStrategyCandidateEvents(
        'btc-trend-1h-20261201-1000',
      ),
      hasLength(2),
    );
  });

  test('rejects candidate ID reuse across different strategy identities',
      () async {
    await createCandidate();
    final differentIdentity = StrategyAssessment(
      strategy: BaselineStrategyKind.meanReversion,
      interval: MarketInterval.oneHour,
      direction: StrategyDirection.long,
      status: StrategyAssessmentStatus.monitoring,
      reason: 'different strategy',
      evidence: const ['range', 'support'],
      pricePlan: pricePlan,
    );
    await expectLater(
      createCandidate(candidate: differentIdentity),
      throwsStateError,
    );
  });

  test('does not apply an out-of-order lifecycle evaluation', () async {
    await createCandidate();
    expect(
      await store.applyStrategyCandidateLifecycle(
        candidateId: 'btc-trend-1h-20261201-1000',
        result: lifecycle(
          status: StrategyLifecycleStatus.dataStale,
          at: DateTime.utc(2026, 12, 1, 10, 35),
        ),
      ),
      isTrue,
    );
    expect(
      await store.applyStrategyCandidateLifecycle(
        candidateId: 'btc-trend-1h-20261201-1000',
        result: lifecycle(
          at: DateTime.utc(2026, 12, 1, 10, 32),
        ),
      ),
      isFalse,
    );
    final events = await store.loadStrategyCandidateEvents(
      'btc-trend-1h-20261201-1000',
    );
    expect(events, hasLength(2));
  });

  test('rejects invalid expiry and non-candidate assessments', () async {
    await expectLater(
      createCandidate(expiry: createdAt),
      throwsArgumentError,
    );
    final waiting = StrategyAssessment.waiting(
      strategy: BaselineStrategyKind.trendFollowing,
      interval: MarketInterval.oneHour,
      reason: 'not ready',
    );
    await expectLater(
      createCandidate(candidate: waiting),
      throwsArgumentError,
    );
  });
  test('migrates a v4 database to v7 without losing candles or cursors',
      () async {
    final legacyPath = p.join(temporaryDirectory.path, 'legacy_v4.db');
    final legacy = await databaseFactoryFfi.openDatabase(
      legacyPath,
      options: sqflite.OpenDatabaseOptions(
        version: 4,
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
              PRIMARY KEY (instrument_id, source_id, interval_code, open_time_ms)
            )
          ''');
          await db.execute('''
            CREATE TABLE market_sync_state (
              symbol TEXT NOT NULL,
              instrument_id TEXT NOT NULL,
              source_id TEXT NOT NULL,
              interval_code TEXT NOT NULL,
              resume_open_time_ms INTEGER NOT NULL,
              updated_at_ms INTEGER NOT NULL,
              PRIMARY KEY (instrument_id, source_id, interval_code)
            )
          ''');
        },
      ),
    );
    const openTime = 1796258700000;
    await legacy.insert('market_candles', {
      'symbol': 'BTCUSDT',
      'instrument_id': 'crypto.spot.binance.BTC.USDT',
      'transport': 'rest',
      'interval_code': '15m',
      'open_time_ms': openTime,
      'close_time_ms': openTime + 899999,
      'open': 42000.0,
      'high': 42200.0,
      'low': 41900.0,
      'close': 42125.0,
      'volume': 10.0,
      'is_closed': 1,
      'event_time_ms': openTime + 899999,
      'received_at_ms': openTime + 900000,
      'processed_at_ms': openTime + 900001,
      'source_clock_offset_ms': 0,
      'source_id': 'binance_spot_public',
    });
    await legacy.insert('market_sync_state', {
      'symbol': 'BTCUSDT',
      'instrument_id': 'crypto.spot.binance.BTC.USDT',
      'source_id': 'binance_spot_public',
      'interval_code': '15m',
      'resume_open_time_ms': openTime + 900000,
      'updated_at_ms': openTime + 900002,
    });
    await legacy.close();

    final migrated = await SqliteCandleStore.open(
      factory: databaseFactoryFfi,
      databasePath: legacyPath,
    );
    try {
      expect(await migrated.schemaVersion, 7);
      expect(await migrated.countLatestQuotes(), 0);
      final candles = await migrated.latestCandles(
        symbol: 'BTCUSDT',
        instrumentId: 'crypto.spot.binance.BTC.USDT',
        sourceId: 'binance_spot_public',
        interval: MarketInterval.fifteenMinutes,
      );
      expect(candles, hasLength(1));
      expect(candles.single.close, 42125.0);
      final cursors = await migrated.loadResumeCursors(
        symbol: 'BTCUSDT',
        instrumentId: 'crypto.spot.binance.BTC.USDT',
        sourceId: 'binance_spot_public',
      );
      expect(cursors[MarketInterval.fifteenMinutes], openTime + 900000);
    } finally {
      await migrated.close();
    }
  });

  test('does not apply a later evaluation using an older closed candle',
      () async {
    await createCandidate();
    expect(
      await store.applyStrategyCandidateLifecycle(
        candidateId: 'btc-trend-1h-20261201-1000',
        result: lifecycle(
          status: StrategyLifecycleStatus.dataStale,
          at: DateTime.utc(2026, 12, 1, 10, 35),
          candleAt: DateTime.utc(2026, 12, 1, 10, 25),
        ),
      ),
      isTrue,
    );
    expect(
      await store.applyStrategyCandidateLifecycle(
        candidateId: 'btc-trend-1h-20261201-1000',
        result: lifecycle(
          status: StrategyLifecycleStatus.monitoring,
          at: DateTime.utc(2026, 12, 1, 10, 36),
          candleAt: DateTime.utc(2026, 12, 1, 10, 20),
        ),
      ),
      isFalse,
    );
    final record = await store.loadStrategyCandidate(
      'btc-trend-1h-20261201-1000',
    );
    expect(record!.status, StrategyLifecycleStatus.dataStale);
    expect(record.latestClosedCandleAt, latestClosedCandleAt);
  });

  test('persists entry reached time and the full entry zone across reopen',
      () async {
    await createCandidate();
    expect(
      await store.applyStrategyCandidateLifecycle(
        candidateId: 'btc-trend-1h-20261201-1000',
        result: lifecycle(
          status: StrategyLifecycleStatus.entryReached,
          price: 100,
          high: 101,
          low: 99,
          entryAt: DateTime.utc(2026, 12, 1, 10, 25),
          candleAt: DateTime.utc(2026, 12, 1, 10, 25),
        ),
      ),
      isTrue,
    );
    await store.close();
    store = await SqliteCandleStore.open(
      factory: databaseFactoryFfi,
      databasePath: databasePath,
    );
    final record = await store.loadStrategyCandidate(
      'btc-trend-1h-20261201-1000',
    );
    expect(record!.status, StrategyLifecycleStatus.entryReached);
    expect(record.entryReachedAt, DateTime.utc(2026, 12, 1, 10, 25));
    expect(record.entryZoneLowerBound, 100);
    expect(record.entryZoneUpperBound, 100);
    final events = await store.loadStrategyCandidateEvents(
      'btc-trend-1h-20261201-1000',
    );
    expect(events.last.type, StrategyCandidateEventType.entryReached);
  });

  test('closes a stopped candidate as evaluated while preserving its outcome',
      () async {
    await createCandidate();
    await store.applyStrategyCandidateLifecycle(
      candidateId: 'btc-trend-1h-20261201-1000',
      result: lifecycle(
        status: StrategyLifecycleStatus.stopped,
        price: 95,
        high: 100,
        low: 94,
        entryAt: DateTime.utc(2026, 12, 1, 10, 25),
        candleAt: DateTime.utc(2026, 12, 1, 10, 30),
      ),
    );
    expect(
      await store.finalizeStrategyCandidateEvaluation(
        candidateId: 'btc-trend-1h-20261201-1000',
        evaluatedAt: DateTime.utc(2026, 12, 1, 10, 35),
        reason: 'تم إغلاق تقييم الفكرة بعد تسجيل الوقف.',
      ),
      isTrue,
    );
    final record = await store.loadStrategyCandidate(
      'btc-trend-1h-20261201-1000',
    );
    expect(record!.status, StrategyLifecycleStatus.evaluated);
    expect(record.outcomeStatus, StrategyLifecycleStatus.stopped);
    final events = await store.loadStrategyCandidateEvents(
      'btc-trend-1h-20261201-1000',
    );
    expect(events.last.type, StrategyCandidateEventType.evaluationCompleted);
    expect(events.last.fromStatus, StrategyLifecycleStatus.stopped);
    expect(events.last.toStatus, StrategyLifecycleStatus.evaluated);
  });

  test('migrates a v5 candidate record to v7 without losing its price plan',
      () async {
    final legacyPath = p.join(temporaryDirectory.path, 'legacy_v5_candidates.db');
    final legacy = await databaseFactoryFfi.openDatabase(
      legacyPath,
      options: sqflite.OpenDatabaseOptions(
        version: 5,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE strategy_candidates (
              candidate_id TEXT NOT NULL PRIMARY KEY,
              symbol TEXT NOT NULL,
              instrument_id TEXT NOT NULL,
              source_id TEXT NOT NULL,
              strategy_code TEXT NOT NULL,
              interval_code TEXT NOT NULL,
              direction TEXT NOT NULL,
              candidate_status TEXT NOT NULL,
              created_at_ms INTEGER NOT NULL,
              valid_until_ms INTEGER NOT NULL,
              updated_at_ms INTEGER NOT NULL,
              last_evaluated_at_ms INTEGER,
              latest_closed_candle_at_ms INTEGER,
              reference_entry_price REAL NOT NULL,
              stop_loss REAL NOT NULL,
              risk_distance REAL NOT NULL,
              risk_distance_atr REAL NOT NULL,
              targets_json TEXT NOT NULL,
              evidence_json TEXT NOT NULL,
              reason TEXT NOT NULL,
              latest_price REAL,
              reached_target_multiple_r REAL,
              reached_target_price REAL
            )
          ''');
          await db.execute('''
            CREATE TABLE strategy_candidate_events (
              event_id INTEGER PRIMARY KEY AUTOINCREMENT,
              candidate_id TEXT NOT NULL,
              event_type TEXT NOT NULL,
              from_status TEXT,
              to_status TEXT NOT NULL,
              evaluated_at_ms INTEGER NOT NULL,
              latest_price REAL,
              latest_closed_candle_at_ms INTEGER,
              reason TEXT NOT NULL,
              reached_target_multiple_r REAL,
              reached_target_price REAL
            )
          ''');
        },
      ),
    );
    await legacy.insert('strategy_candidates', {
      'candidate_id': 'btc-trend-1h-v5',
      'symbol': 'BTCUSDT',
      'instrument_id': 'crypto.spot.binance.BTC.USDT',
      'source_id': 'binance_spot_public',
      'strategy_code': 'trendFollowing',
      'interval_code': '1h',
      'direction': 'long',
      'candidate_status': 'monitoring',
      'created_at_ms': createdAt.millisecondsSinceEpoch,
      'valid_until_ms': validUntil.millisecondsSinceEpoch,
      'updated_at_ms': createdAt.millisecondsSinceEpoch,
      'last_evaluated_at_ms': null,
      'latest_closed_candle_at_ms': null,
      'reference_entry_price': 100.0,
      'stop_loss': 95.0,
      'risk_distance': 5.0,
      'risk_distance_atr': 2.5,
      'targets_json': '[{"multiple_r":1.0,"price":105.0}]',
      'evidence_json': '["legacy candidate"]',
      'reason': 'existing v5 record',
      'latest_price': null,
      'reached_target_multiple_r': null,
      'reached_target_price': null,
    });
    await legacy.close();

    final migrated = await SqliteCandleStore.open(
      factory: databaseFactoryFfi,
      databasePath: legacyPath,
    );
    try {
      expect(await migrated.schemaVersion, 7);
      expect(await migrated.countLatestQuotes(), 0);
      final record = await migrated.loadStrategyCandidate('btc-trend-1h-v5');
      expect(record, isNotNull);
      expect(record!.referenceEntryPrice, 100);
      expect(record.entryZoneLowerBound, 100);
      expect(record.entryZoneUpperBound, 100);
      expect(record.entryReachedAt, isNull);
      expect(record.outcomeStatus, isNull);
    } finally {
      await migrated.close();
    }
  });

  test('finalizes a candidate after all planned targets have been reached',
      () async {
    await createCandidate();
    final targetLevels = [
      (target: pricePlan.targets[0], price: 106.0, high: 106.0, low: 104.0),
      (target: pricePlan.targets[1], price: 111.0, high: 111.0, low: 108.0),
      (target: pricePlan.targets[2], price: 116.0, high: 116.0, low: 112.0),
    ];
    var time = DateTime.utc(2026, 12, 1, 10, 25);
    for (final item in targetLevels) {
      expect(
        await store.applyStrategyCandidateLifecycle(
          candidateId: 'btc-trend-1h-20261201-1000',
          result: lifecycle(
            status: StrategyLifecycleStatus.targetReached,
            price: item.price,
            high: item.high,
            low: item.low,
            at: time,
            candleAt: time,
            entryAt: DateTime.utc(2026, 12, 1, 10, 25),
            reachedTarget: item.target,
          ),
        ),
        isTrue,
      );
      time = time.add(const Duration(minutes: 5));
    }

    expect(
      await store.finalizeStrategyCandidateEvaluation(
        candidateId: 'btc-trend-1h-20261201-1000',
        evaluatedAt: time,
        reason: 'تم بلوغ جميع الأهداف الثلاثة وإغلاق التقييم.',
      ),
      isTrue,
    );
    final record = await store.loadStrategyCandidate(
      'btc-trend-1h-20261201-1000',
    );
    expect(record!.status, StrategyLifecycleStatus.evaluated);
    expect(record.outcomeStatus, StrategyLifecycleStatus.targetReached);
    expect(record.reachedTarget?.multipleR, 3);
    final events = await store.loadStrategyCandidateEvents(
      'btc-trend-1h-20261201-1000',
    );
    expect(
      events.where((event) => event.type == StrategyCandidateEventType.targetProgress),
      hasLength(3),
    );
    expect(events.last.type, StrategyCandidateEventType.evaluationCompleted);
    expect(events.last.fromStatus, StrategyLifecycleStatus.targetReached);
    expect(events.last.toStatus, StrategyLifecycleStatus.evaluated);
  });


}
