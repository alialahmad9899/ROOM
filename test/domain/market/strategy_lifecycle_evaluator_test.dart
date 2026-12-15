import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/domain/market/candle.dart';
import 'package:orbit_ai/domain/market/market_interval.dart';
import 'package:orbit_ai/domain/market/strategy_assessment.dart';
import 'package:orbit_ai/domain/market/strategy_lifecycle_evaluator.dart';

void main() {
  const evaluator = StrategyLifecycleEvaluator();
  final createdAt = DateTime.utc(2026, 12, 1, 10);
  final validUntil = DateTime.utc(2026, 12, 1, 12);
  final now = DateTime.utc(2026, 12, 1, 10, 30);
  final candleAt = DateTime.utc(2026, 12, 1, 10, 15);
  const maximumDataAge = Duration(minutes: 90);

  const longPlan = StrategyPricePlan(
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

  const shortPlan = StrategyPricePlan(
    referenceEntryPrice: 100,
    stopLoss: 105,
    riskDistance: 5,
    riskDistanceAtr: 2.5,
    targets: [
      StrategyPriceTarget(multipleR: 1, price: 95),
      StrategyPriceTarget(multipleR: 2, price: 90),
      StrategyPriceTarget(multipleR: 3, price: 85),
    ],
  );

  StrategyAssessment assessment({
    StrategyDirection direction = StrategyDirection.long,
    StrategyPricePlan plan = longPlan,
  }) {
    return StrategyAssessment(
      strategy: BaselineStrategyKind.trendFollowing,
      interval: MarketInterval.oneHour,
      direction: direction,
      status: StrategyAssessmentStatus.monitoring,
      reason: 'research candidate',
      evidence: const ['confirmed trend'],
      pricePlan: plan,
    );
  }

  StrategyLifecycleResult evaluate({
    StrategyAssessment? candidate,
    double price = 102,
    double high = 103,
    double low = 101,
    DateTime? evaluatedAt,
    DateTime? dataAt,
    DateTime? expiry,
    DateTime? created,
    StrategyLifecycleStatus previousStatus =
        StrategyLifecycleStatus.monitoring,
    DateTime? entryAt,
    double? previousTargetR,
    Duration dataAgeLimit = maximumDataAge,
  }) {
    return evaluator.evaluate(
      assessment: candidate ?? assessment(),
      candidateCreatedAt: created ?? createdAt,
      validUntil: expiry ?? validUntil,
      now: evaluatedAt ?? now,
      previousStatus: previousStatus,
      entryReachedAt: entryAt,
      previouslyReachedTargetMultipleR: previousTargetR,
      latestClosedCandleAt: dataAt ?? candleAt,
      maximumDataAge: dataAgeLimit,
      latestPrice: price,
      latestCandleHigh: high,
      latestCandleLow: low,
    );
  }

  test('keeps a valid candidate under monitoring before entry is touched', () {
    final result = evaluate();

    expect(result.status, StrategyLifecycleStatus.monitoring);
    expect(result.isMonitoring, isTrue);
    expect(result.isTerminal, isFalse);
    expect(result.latestPrice, 102);
    expect(result.reachedTargets, isEmpty);
    expect(result.entryReachedAt, isNull);
  });

  test('records first entry-zone touch on a later closed candle', () {
    final result = evaluate(price: 99.5, high: 101, low: 99);

    expect(result.status, StrategyLifecycleStatus.entryReached);
    expect(result.entryReachedAt, candleAt);
    expect(result.reachedTargets, isEmpty);
  });

  test('does not count target reached in the same candle as first entry touch', () {
    final result = evaluate(price: 111, high: 112, low: 99);

    expect(result.status, StrategyLifecycleStatus.entryReached);
    expect(result.entryReachedAt, candleAt);
    expect(result.reachedTargets, isEmpty);
  });

  test('invalidates a long idea when the stop is crossed before entry', () {
    final result = evaluate(price: 95, high: 99, low: 94);

    expect(result.status, StrategyLifecycleStatus.invalidated);
    expect(result.isTerminal, isTrue);
    expect(result.entryReachedAt, isNull);
  });

  test('stops a long idea when the stop is crossed after entry', () {
    final result = evaluate(
      price: 95,
      high: 99,
      low: 94,
      entryAt: candleAt.subtract(const Duration(minutes: 1)),
      previousStatus: StrategyLifecycleStatus.entryReached,
    );

    expect(result.status, StrategyLifecycleStatus.stopped);
    expect(result.entryReachedAt, candleAt.subtract(const Duration(minutes: 1)));
  });

  test('invalidates a short idea when stop is crossed before entry', () {
    final result = evaluate(
      candidate: assessment(
        direction: StrategyDirection.short,
        plan: shortPlan,
      ),
      price: 105,
      high: 106,
      low: 101,
    );

    expect(result.status, StrategyLifecycleStatus.invalidated);
  });

  test('stops a short idea when stop is crossed after entry', () {
    final result = evaluate(
      candidate: assessment(
        direction: StrategyDirection.short,
        plan: shortPlan,
      ),
      price: 105,
      high: 106,
      low: 101,
      entryAt: candleAt.subtract(const Duration(minutes: 1)),
      previousStatus: StrategyLifecycleStatus.entryReached,
    );

    expect(result.status, StrategyLifecycleStatus.stopped);
  });

  test('records every newly touched target for a long idea separately', () {
    final entryAt = candleAt.subtract(const Duration(minutes: 1));
    final result = evaluate(
      price: 111,
      high: 112,
      low: 108,
      entryAt: entryAt,
      previousStatus: StrategyLifecycleStatus.entryReached,
    );

    expect(result.status, StrategyLifecycleStatus.targetReached);
    expect(result.reachedTargets.map((target) => target.multipleR), [1, 2]);
    expect(result.reachedTarget?.multipleR, 2);
    expect(result.reason, contains('2 هدف'));
  });

  test('records every newly touched target for a short idea separately', () {
    final entryAt = candleAt.subtract(const Duration(minutes: 1));
    final result = evaluate(
      candidate: assessment(
        direction: StrategyDirection.short,
        plan: shortPlan,
      ),
      price: 89,
      high: 96,
      low: 88,
      entryAt: entryAt,
      previousStatus: StrategyLifecycleStatus.entryReached,
    );

    expect(result.status, StrategyLifecycleStatus.targetReached);
    expect(result.reachedTargets.map((target) => target.multipleR), [1, 2]);
    expect(result.reachedTarget?.multipleR, 2);
  });

  test('does not report lower targets again after they were reached', () {
    final entryAt = candleAt.subtract(const Duration(minutes: 1));
    final result = evaluate(
      price: 104,
      high: 104.5,
      low: 99,
      entryAt: entryAt,
      previousStatus: StrategyLifecycleStatus.targetReached,
      previousTargetR: 1,
    );

    expect(result.status, StrategyLifecycleStatus.targetReached);
    expect(result.reachedTargets, isEmpty);
  });

  test('conservatively records stop before target when both occur in one candle', () {
    final result = evaluate(
      price: 100,
      high: 111,
      low: 94,
      entryAt: candleAt.subtract(const Duration(minutes: 1)),
      previousStatus: StrategyLifecycleStatus.entryReached,
    );

    expect(result.status, StrategyLifecycleStatus.stopped);
    expect(result.reachedTargets, isEmpty);
  });

  test('does not count the candle that created the candidate as its entry', () {
    final result = evaluate(
      created: candleAt,
      dataAt: candleAt,
      price: 99,
      high: 101,
      low: 98,
    );

    expect(result.status, StrategyLifecycleStatus.monitoring);
    expect(result.entryReachedAt, isNull);
  });

  test('expires at the exact exclusive validity deadline even with stale data', () {
    final result = evaluate(
      evaluatedAt: validUntil,
      dataAt: DateTime.utc(2026, 12, 1, 8),
      dataAgeLimit: const Duration(minutes: 30),
    );

    expect(result.status, StrategyLifecycleStatus.expired);
    expect(result.isTerminal, isTrue);
  });

  test('stale data prevents stop, entry and target evaluation', () {
    final result = evaluate(
      price: 111,
      high: 112,
      low: 99,
      dataAt: DateTime.utc(2026, 12, 1, 8),
      dataAgeLimit: const Duration(minutes: 30),
    );

    expect(result.status, StrategyLifecycleStatus.dataStale);
    expect(result.isTerminal, isFalse);
    expect(result.entryReachedAt, isNull);
    expect(result.reachedTargets, isEmpty);
  });

  test('waiting assessments are not treated as lifecycle candidates', () {
    final waiting = StrategyAssessment.waiting(
      strategy: BaselineStrategyKind.trendFollowing,
      interval: MarketInterval.oneHour,
      reason: 'insufficient data',
    );
    final result = evaluate(candidate: waiting);

    expect(result.status, StrategyLifecycleStatus.notCandidate);
  });

  test('rejects future candle timestamps, invalid OHLC and invalid data limits', () {
    final futureCandle = evaluate(
      dataAt: DateTime.utc(2026, 12, 1, 11),
    );
    final badCandle = evaluate(high: 99, low: 101);
    final invalidAge = evaluate(dataAgeLimit: Duration.zero);

    expect(futureCandle.status, StrategyLifecycleStatus.invalidInput);
    expect(badCandle.status, StrategyLifecycleStatus.invalidInput);
    expect(invalidAge.status, StrategyLifecycleStatus.invalidInput);
  });

  test('rejects inconsistent price plans and invalid entry zones', () {
    const invalidRiskPlan = StrategyPricePlan(
      referenceEntryPrice: 100,
      stopLoss: 95,
      riskDistance: 4,
      riskDistanceAtr: 2,
      targets: [StrategyPriceTarget(multipleR: 1, price: 105)],
    );
    const invalidEntryZonePlan = StrategyPricePlan(
      referenceEntryPrice: 100,
      entryZoneLowerBound: 101,
      entryZoneUpperBound: 102,
      stopLoss: 95,
      riskDistance: 5,
      riskDistanceAtr: 2.5,
      targets: [StrategyPriceTarget(multipleR: 1, price: 105)],
    );

    expect(
      evaluate(candidate: assessment(plan: invalidRiskPlan)).status,
      StrategyLifecycleStatus.invalidInput,
    );
    expect(
      evaluate(candidate: assessment(plan: invalidEntryZonePlan)).status,
      StrategyLifecycleStatus.invalidInput,
    );
  });

  test('does not reopen terminal states', () {
    final result = evaluate(
      previousStatus: StrategyLifecycleStatus.stopped,
      entryAt: candleAt.subtract(const Duration(minutes: 1)),
    );

    expect(result.status, StrategyLifecycleStatus.stopped);
    expect(result.isTerminal, isTrue);
  });

  test('rejects inverted validity windows and future candidate creation', () {
    final invertedWindow = evaluate(expiry: createdAt);
    final futureCreated = evaluate(created: now.add(const Duration(minutes: 1)));

    expect(invertedWindow.status, StrategyLifecycleStatus.invalidInput);
    expect(futureCreated.status, StrategyLifecycleStatus.invalidInput);
  });  test('preserves a terminal stopped outcome after expiry time passes', () {
    final result = evaluate(
      previousStatus: StrategyLifecycleStatus.stopped,
      entryAt: candleAt.subtract(const Duration(minutes: 1)),
      evaluatedAt: validUntil.add(const Duration(hours: 1)),
    );

    expect(result.status, StrategyLifecycleStatus.stopped);
    expect(result.isTerminal, isTrue);
  });

  test('typed closed-candle entry point uses candle OHLC and close timestamp', () {
    final candle = Candle(
      symbol: 'BTCUSDT',
      instrumentId: 'crypto.spot.binance.BTC.USDT',
      interval: MarketInterval.oneHour,
      openTimeMs: DateTime.utc(2026, 12, 1, 10).millisecondsSinceEpoch,
      closeTimeMs: candleAt.millisecondsSinceEpoch,
      open: 100,
      high: 101,
      low: 99,
      close: 100,
      volume: 5,
      isClosed: true,
      eventTimeMs: candleAt.millisecondsSinceEpoch,
      receivedAtMs: now.millisecondsSinceEpoch,
      processedAtMs: now.millisecondsSinceEpoch,
      sourceClockOffsetMs: 0,
      sourceId: 'binance_spot_public',
    );

    final result = evaluator.evaluateClosedCandle(
      assessment: assessment(),
      candle: candle,
      expectedInstrumentId: 'crypto.spot.binance.BTC.USDT',
      expectedSourceId: 'binance_spot_public',
      candidateCreatedAt: createdAt,
      validUntil: validUntil,
      now: now,
      previousStatus: StrategyLifecycleStatus.monitoring,
      entryReachedAt: null,
      previouslyReachedTargetMultipleR: null,
      maximumDataAge: maximumDataAge,
    );

    expect(result.status, StrategyLifecycleStatus.entryReached);
    expect(result.latestClosedCandleAt, candle.closeTimeUtc);
    expect(result.latestCandleHigh, 101);
    expect(result.latestCandleLow, 99);
    expect(result.latestPrice, 100);
  });

  test('typed lifecycle entry point rejects open candles and mismatched intervals', () {
    final openCandle = Candle(
      symbol: 'BTCUSDT',
      interval: MarketInterval.oneHour,
      openTimeMs: DateTime.utc(2026, 12, 1, 10).millisecondsSinceEpoch,
      closeTimeMs: candleAt.millisecondsSinceEpoch,
      open: 100,
      high: 101,
      low: 99,
      close: 100,
      volume: 5,
      isClosed: false,
      eventTimeMs: candleAt.millisecondsSinceEpoch,
      receivedAtMs: now.millisecondsSinceEpoch,
      processedAtMs: now.millisecondsSinceEpoch,
      sourceClockOffsetMs: 0,
      sourceId: 'binance_spot_public',
    );
    final wrongIntervalCandle = Candle(
      symbol: 'BTCUSDT',
      interval: MarketInterval.fifteenMinutes,
      openTimeMs: DateTime.utc(2026, 12, 1, 10).millisecondsSinceEpoch,
      closeTimeMs: candleAt.millisecondsSinceEpoch,
      open: 100,
      high: 101,
      low: 99,
      close: 100,
      volume: 5,
      isClosed: true,
      eventTimeMs: candleAt.millisecondsSinceEpoch,
      receivedAtMs: now.millisecondsSinceEpoch,
      processedAtMs: now.millisecondsSinceEpoch,
      sourceClockOffsetMs: 0,
      sourceId: 'binance_spot_public',
    );

    expect(
      () => evaluator.evaluateClosedCandle(
        assessment: assessment(),
        candle: openCandle,
        expectedInstrumentId: 'crypto.spot.binance.BTC.USDT',
        expectedSourceId: 'binance_spot_public',
        candidateCreatedAt: createdAt,
        validUntil: validUntil,
        now: now,
        previousStatus: StrategyLifecycleStatus.monitoring,
        entryReachedAt: null,
        previouslyReachedTargetMultipleR: null,
        maximumDataAge: maximumDataAge,
      ),
      throwsArgumentError,
    );
    expect(
      () => evaluator.evaluateClosedCandle(
        assessment: assessment(),
        candle: wrongIntervalCandle,
        expectedInstrumentId: 'crypto.spot.binance.BTC.USDT',
        expectedSourceId: 'binance_spot_public',
        candidateCreatedAt: createdAt,
        validUntil: validUntil,
        now: now,
        previousStatus: StrategyLifecycleStatus.monitoring,
        entryReachedAt: null,
        previouslyReachedTargetMultipleR: null,
        maximumDataAge: maximumDataAge,
      ),
      throwsArgumentError,
    );
  });


  test('does not regress from targetReached to entryReached on a later candle', () {
    final entryAt = candleAt.subtract(const Duration(minutes: 1));
    final result = evaluate(
      price: 104,
      high: 104.5,
      low: 99,
      entryAt: entryAt,
      previousStatus: StrategyLifecycleStatus.targetReached,
      previousTargetR: 1,
      dataAt: candleAt.add(const Duration(minutes: 15)),
      evaluatedAt: now.add(const Duration(minutes: 15)),
    );

    expect(result.status, StrategyLifecycleStatus.targetReached);
    expect(result.reachedTargets, isEmpty);
  });

  test('rejects a stop placed inside the entry zone', () {
    const invalidStopPlan = StrategyPricePlan(
      referenceEntryPrice: 100,
      entryZoneLowerBound: 98,
      entryZoneUpperBound: 102,
      stopLoss: 99,
      riskDistance: 1,
      riskDistanceAtr: 0.5,
      targets: [StrategyPriceTarget(multipleR: 1, price: 101)],
    );

    expect(
      evaluate(candidate: assessment(plan: invalidStopPlan)).status,
      StrategyLifecycleStatus.invalidInput,
    );
  });

  test('typed lifecycle entry point rejects a different source or instrument', () {
    final wrongSource = Candle(
      symbol: 'BTCUSDT',
      instrumentId: 'crypto.spot.binance.BTC.USDT',
      interval: MarketInterval.oneHour,
      openTimeMs: DateTime.utc(2026, 12, 1, 10).millisecondsSinceEpoch,
      closeTimeMs: candleAt.millisecondsSinceEpoch,
      open: 100,
      high: 101,
      low: 99,
      close: 100,
      volume: 5,
      isClosed: true,
      eventTimeMs: candleAt.millisecondsSinceEpoch,
      receivedAtMs: now.millisecondsSinceEpoch,
      processedAtMs: now.millisecondsSinceEpoch,
      sourceClockOffsetMs: 0,
      sourceId: 'untrusted_source',
    );

    expect(
      () => evaluator.evaluateClosedCandle(
        assessment: assessment(),
        candle: wrongSource,
        expectedInstrumentId: 'crypto.spot.binance.BTC.USDT',
        expectedSourceId: 'binance_spot_public',
        candidateCreatedAt: createdAt,
        validUntil: validUntil,
        now: now,
        previousStatus: StrategyLifecycleStatus.monitoring,
        entryReachedAt: null,
        previouslyReachedTargetMultipleR: null,
        maximumDataAge: maximumDataAge,
      ),
      throwsArgumentError,
    );
  });


}
