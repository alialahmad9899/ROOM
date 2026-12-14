import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/domain/market/point_in_time_replay_research_evaluator.dart';
import 'package:orbit_ai/domain/market/point_in_time_replay_trade_simulator.dart';

void main() {
  const evaluator = ReplayResearchEvaluator();
  final start = DateTime.utc(2026, 1, 1);

  PointInTimeReplayTradeResult trade({
    required int index,
    required double netPnl,
    ReplayTradeStatus status = ReplayTradeStatus.targetsCompleted,
    bool overlapping = false,
  }) {
    final entryAt = start.add(Duration(hours: index * 2));
    final closedAt = status == ReplayTradeStatus.open
        ? null
        : entryAt.add(Duration(hours: overlapping ? 4 : 1));
    const fee = 1.0;
    return PointInTimeReplayTradeResult(
      status: status,
      reason: 'test',
      signalAvailableAtUtc: entryAt.subtract(const Duration(minutes: 1)),
      replayEndedAtUtc: closedAt ?? entryAt.add(const Duration(hours: 5)),
      entryBarOpenTimeUtc: entryAt,
      entryObservedAtUtc: entryAt.add(const Duration(minutes: 15)),
      closedAtUtc: closedAt,
      referenceEntryPrice: 100,
      simulatedEntryFillPrice: 100,
      initialQuantity: 1,
      remainingQuantity: status == ReplayTradeStatus.open ? 1 : 0,
      initialAccountEquityQuote: 10000,
      entryFeeQuote: fee,
      grossRealizedPnlQuote: netPnl + fee,
      exitFeesQuote: 0,
      allocatedEntryFeesOnClosedQuantityQuote: fee,
      unallocatedEntryFeesOnOpenQuantityQuote: 0,
      unrealizedGrossPnlQuote: 0,
      entrySlippageCostQuote: 0,
      exitSlippageCostQuote: 0,
      exits: const [],
    );
  }

  test('calculates net metrics, drawdown and deterministic confidence intervals', () {
    final trades = [
      trade(index: 0, netPnl: 100),
      trade(index: 1, netPnl: -50),
      trade(index: 2, netPnl: 20),
    ];
    final benchmark = ReplayBuyAndHoldBenchmark(
      label: 'BTC buy and hold',
      startPrice: 100,
      endPrice: 105,
      feeBasisPointsPerSide: 10,
      slippageBasisPointsPerSide: 20,
    );

    final result = evaluator.evaluate(
      trades: trades,
      initialEquityQuote: 10000,
      benchmark: benchmark,
      bootstrapSamples: 1000,
      randomSeed: 77,
    );
    final repeat = evaluator.evaluate(
      trades: trades,
      initialEquityQuote: 10000,
      benchmark: benchmark,
      bootstrapSamples: 1000,
      randomSeed: 77,
    );

    expect(result.closedTradeCount, 3);
    expect(result.winnerCount, 2);
    expect(result.loserCount, 1);
    expect(result.winRate, closeTo(2 / 3, 1e-12));
    expect(result.grossProfitQuote, 122);
    expect(result.grossLossQuote, 49);
    expect(result.netWinningProfitQuote, 120);
    expect(result.netLosingLossQuote, 50);
    expect(result.profitFactor, closeTo(2.4, 1e-12));
    expect(result.netProfitQuote, 70);
    expect(result.expectancyPerTradeQuote, closeTo(70 / 3, 1e-12));
    expect(result.endingEquityQuote, 10070);
    expect(result.maximumDrawdownQuote, 50);
    expect(result.maximumDrawdownPercent, greaterThan(0));
    expect(result.winRateConfidenceInterval, isNotNull);
    expect(result.expectancyConfidenceInterval?.lower,
        repeat.expectancyConfidenceInterval?.lower);
    expect(result.expectancyConfidenceInterval?.upper,
        repeat.expectancyConfidenceInterval?.upper);
    expect(result.benchmark?.returnPercent, isNotNull);
    expect(result.outperformancePercentagePoints, isNotNull);
    expect(result.publicationEligible, isFalse);
  });

  test('does not treat open positions as closed performance observations', () {
    final result = evaluator.evaluate(
      trades: [
        trade(index: 0, netPnl: 10),
        trade(index: 1, netPnl: 0, status: ReplayTradeStatus.open),
      ],
      initialEquityQuote: 5000,
    );

    expect(result.closedTradeCount, 1);
    expect(result.openPositionCount, 1);
    expect(result.netProfitQuote, 10);
    expect(result.expectancyConfidenceInterval, isNull);
  });

  test('rejects overlapping positions before calculating portfolio metrics', () {
    expect(
      () => evaluator.evaluate(
        trades: [
          trade(index: 0, netPnl: 10, overlapping: true),
          trade(index: 1, netPnl: 5),
        ],
        initialEquityQuote: 10000,
      ),
      throwsStateError,
    );
  });

  test('constructs expanding walk-forward folds and a final untouched test', () {
    final plan = ReplayWalkForwardPlan.build(
      totalDecisionPoints: 100,
      initialTrainingFraction: 0.5,
      validationFraction: 0.1,
      stepFraction: 0.1,
      untouchedTestFraction: 0.2,
    );

    expect(plan.folds, hasLength(3));
    expect(plan.folds.first.trainingStartIndex, 0);
    expect(plan.folds.first.trainingEndIndexExclusive, 50);
    expect(plan.folds.first.validationStartIndex, 50);
    expect(plan.folds.first.validationEndIndexExclusive, 60);
    expect(plan.folds.last.trainingEndIndexExclusive, 70);
    expect(plan.folds.last.validationEndIndexExclusive, 80);
    expect(plan.untouchedTestStartIndex, 80);
    expect(plan.untouchedTestEndIndexExclusive, 100);
    expect(
      plan.folds.every(
        (fold) => fold.validationEndIndexExclusive <=
            plan.untouchedTestStartIndex,
      ),
      isTrue,
    );
  });

  test('rejects overlapping validation windows and splits that overlap the untouched test', () {

    expect(
      () => ReplayWalkForwardPlan.build(
        totalDecisionPoints: 100,
        initialTrainingFraction: 0.5,
        validationFraction: 0.2,
        stepFraction: 0.1,
        untouchedTestFraction: 0.2,
      ),
      throwsArgumentError,
    );

    expect(
      () => ReplayWalkForwardPlan.build(
        totalDecisionPoints: 100,
        initialTrainingFraction: 0.7,
        validationFraction: 0.2,
        stepFraction: 0.1,
        untouchedTestFraction: 0.2,
      ),
      throwsArgumentError,
    );
  });

  test('rejects benchmark assumptions outside valid ranges', () {
    expect(
      () => ReplayBuyAndHoldBenchmark(
        label: 'invalid',
        startPrice: 100,
        endPrice: 105,
        feeBasisPointsPerSide: 10000,
        slippageBasisPointsPerSide: 0,
      ),
      throwsArgumentError,
    );
  });

  test('uses the supplied mark-to-market equity curve for drawdown and ending equity', () {
    final result = evaluator.evaluate(
      trades: [
        trade(index: 0, netPnl: 100),
      ],
      initialEquityQuote: 10000,
      equityObservations: [
        ReplayEquityObservation(atUtc: start, equityQuote: 10000),
        ReplayEquityObservation(
          atUtc: start.add(const Duration(hours: 1)),
          equityQuote: 10500,
        ),
        ReplayEquityObservation(
          atUtc: start.add(const Duration(hours: 2)),
          equityQuote: 9800,
        ),
      ],
    );

    expect(result.endingEquityQuote, 9800);
    expect(result.netReturnPercent, closeTo(-2, 1e-12));
    expect(result.maximumDrawdownQuote, 700);
    expect(result.maximumDrawdownPercent, closeTo(700 / 10500 * 100, 1e-12));
    expect(result.equityCurveObservationCount, 3);
  });

  test('rejects unordered or non-finite equity observations', () {
    expect(
      () => evaluator.evaluate(
        trades: const [],
        initialEquityQuote: 10000,
        equityObservations: [
          ReplayEquityObservation(atUtc: start, equityQuote: 10000),
          ReplayEquityObservation(
            atUtc: start,
            equityQuote: 9900,
          ),
        ],
      ),
      throwsArgumentError,
    );
    expect(
      () => evaluator.evaluate(
        trades: const [],
        initialEquityQuote: 10000,
        equityObservations: [
          ReplayEquityObservation(atUtc: start, equityQuote: double.infinity),
        ],
      ),
      throwsArgumentError,
    );
  });

}
