import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/data/local/sqlite_candle_store.dart';
import 'package:orbit_ai/domain/market/market_interval.dart';
import 'package:orbit_ai/domain/market/strategy_assessment.dart';
import 'package:orbit_ai/domain/market/strategy_lifecycle_evaluator.dart';
import 'package:path/path.dart' as p;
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

  final createdAt = DateTime.utc(2026, 12, 1, 10);
  final validUntil = DateTime.utc(2026, 12, 1, 12);
  final latestClosedCandleAt = DateTime.utc(2026, 12, 1, 10, 15);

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
    StrategyPriceTarget? reachedTarget,
    String? reason,
  }) {
    return StrategyLifecycleResult(
      status: status,
      reason: reason ?? status.name,
      evaluatedAt: at ?? DateTime.utc(2026, 12, 1, 10, 30),
      latestPrice: price,
      latestClosedCandleAt: latestClosedCandleAt,
      reachedTarget: reachedTarget,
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
        ),
      ),
      isTrue,
    );
    expect(
      await store.applyStrategyCandidateLifecycle(
        candidateId: 'btc-trend-1h-20261201-1000',
        result: lifecycle(
          at: DateTime.utc(2026, 12, 1, 10, 25),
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
          at: DateTime.utc(2026, 12, 1, 10, 35),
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
          at: DateTime.utc(2026, 12, 1, 10, 40),
          reachedTarget: pricePlan.targets[1],
        ),
      ),
      isFalse,
    );

    final record = await store.loadStrategyCandidate(
      'btc-trend-1h-20261201-1000',
    );
    expect(record!.status, StrategyLifecycleStatus.targetReached);
    expect(record.reachedTarget?.multipleR, 2);
    final events = await store.loadStrategyCandidateEvents(
      'btc-trend-1h-20261201-1000',
    );
    expect(events.map((event) => event.type).toList(), [
      StrategyCandidateEventType.created,
      StrategyCandidateEventType.lifecycleTransition,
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
}
