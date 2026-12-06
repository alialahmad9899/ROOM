import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/domain/market/market_interval.dart';
import 'package:orbit_ai/domain/market/strategy_assessment.dart';
import 'package:orbit_ai/domain/market/strategy_lifecycle_evaluator.dart';

void main() {
  const evaluator = StrategyLifecycleEvaluator();
  final createdAt = DateTime.utc(2026, 12, 1, 10);
  final validUntil = DateTime.utc(2026, 12, 1, 12);
  final now = DateTime.utc(2026, 12, 1, 10, 30);
  final latestClosedCandleAt = DateTime.utc(2026, 12, 1, 10, 15);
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
    DateTime? evaluatedAt,
    DateTime? dataAt,
    DateTime? expiry,
    Duration dataAgeLimit = maximumDataAge,
  }) {
    return evaluator.evaluate(
      assessment: candidate ?? assessment(),
      candidateCreatedAt: createdAt,
      validUntil: expiry ?? validUntil,
      now: evaluatedAt ?? now,
      latestClosedCandleAt: dataAt ?? latestClosedCandleAt,
      maximumDataAge: dataAgeLimit,
      latestPrice: price,
    );
  }

  test('keeps a valid candidate under monitoring', () {
    final result = evaluate();

    expect(result.status, StrategyLifecycleStatus.monitoring);
    expect(result.isMonitoring, isTrue);
    expect(result.isTerminal, isFalse);
    expect(result.latestPrice, 102);
    expect(result.reachedTarget, isNull);
  });

  test('invalidates a long candidate when stop is touched or breached', () {
    final atStop = evaluate(price: 95);
    final belowStop = evaluate(price: 93);

    expect(atStop.status, StrategyLifecycleStatus.invalidated);
    expect(belowStop.status, StrategyLifecycleStatus.invalidated);
    expect(atStop.isTerminal, isTrue);
  });

  test('invalidates a short candidate when stop is touched or breached', () {
    final result = evaluate(
      candidate: assessment(
        direction: StrategyDirection.short,
        plan: shortPlan,
      ),
      price: 105,
    );

    expect(result.status, StrategyLifecycleStatus.invalidated);
  });

  test('records the highest achieved target for a long candidate', () {
    final result = evaluate(price: 111);

    expect(result.status, StrategyLifecycleStatus.targetReached);
    expect(result.reachedTarget?.multipleR, 2);
    expect(result.reason, contains('2.0R'));
  });

  test('records the highest achieved target for a short candidate', () {
    final result = evaluate(
      candidate: assessment(
        direction: StrategyDirection.short,
        plan: shortPlan,
      ),
      price: 89,
    );

    expect(result.status, StrategyLifecycleStatus.targetReached);
    expect(result.reachedTarget?.multipleR, 2);
  });

  test('expires at the exact exclusive validity deadline', () {
    final result = evaluate(evaluatedAt: validUntil);

    expect(result.status, StrategyLifecycleStatus.expired);
    expect(result.isTerminal, isTrue);
  });

  test('stale data prevents stop and target evaluation', () {
    final result = evaluate(
      price: 120,
      dataAt: DateTime.utc(2026, 12, 1, 8),
      dataAgeLimit: const Duration(minutes: 30),
    );

    expect(result.status, StrategyLifecycleStatus.dataStale);
    expect(result.isTerminal, isFalse);
  });

  test('an expired candidate is marked expired even if market data is stale', () {
    final result = evaluate(
      evaluatedAt: validUntil,
      dataAt: DateTime.utc(2026, 12, 1, 7),
    );

    expect(result.status, StrategyLifecycleStatus.expired);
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

  test('rejects future candle timestamps and invalid input durations', () {
    final futureCandle = evaluate(
      dataAt: DateTime.utc(2026, 12, 1, 11),
    );
    final invalidAge = evaluate(dataAgeLimit: Duration.zero);

    expect(futureCandle.status, StrategyLifecycleStatus.invalidInput);
    expect(invalidAge.status, StrategyLifecycleStatus.invalidInput);
  });

  test('rejects inconsistent price plans', () {
    const invalidPlan = StrategyPricePlan(
      referenceEntryPrice: 100,
      stopLoss: 95,
      riskDistance: 4,
      riskDistanceAtr: 2,
      targets: [StrategyPriceTarget(multipleR: 1, price: 105)],
    );
    final result = evaluate(candidate: assessment(plan: invalidPlan));

    expect(result.status, StrategyLifecycleStatus.invalidInput);
  });

  test('rejects inverted validity windows and future candidate creation', () {
    final invertedWindow = evaluate(
      expiry: createdAt,
    );
    final futureCreated = evaluator.evaluate(
      assessment: assessment(),
      candidateCreatedAt: now.add(const Duration(minutes: 1)),
      validUntil: validUntil,
      now: now,
      latestClosedCandleAt: latestClosedCandleAt,
      maximumDataAge: maximumDataAge,
      latestPrice: 102,
    );

    expect(invertedWindow.status, StrategyLifecycleStatus.invalidInput);
    expect(futureCreated.status, StrategyLifecycleStatus.invalidInput);
  });
}
