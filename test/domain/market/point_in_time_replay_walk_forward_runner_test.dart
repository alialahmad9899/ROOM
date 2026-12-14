import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/domain/market/candle.dart';
import 'package:orbit_ai/domain/market/market_interval.dart';
import 'package:orbit_ai/domain/market/point_in_time_replay_entry_simulator.dart';
import 'package:orbit_ai/domain/market/point_in_time_replay_frame.dart';
import 'package:orbit_ai/domain/market/point_in_time_replay_research_evaluator.dart';
import 'package:orbit_ai/domain/market/point_in_time_replay_runner.dart';
import 'package:orbit_ai/domain/market/point_in_time_replay_walk_forward_runner.dart';
import 'package:orbit_ai/domain/market/strategy_assessment.dart';
import 'package:orbit_ai/domain/market/strategy_risk_engine.dart';
import 'package:orbit_ai/domain/market/technical_market_analysis.dart';

void main() {
  const instrumentId = 'crypto.spot.binance.BTC.USDT';
  const sourceId = 'binance_spot_public';
  const interval = MarketInterval.fifteenMinutes;
  const stepMs = 15 * 60 * 1000;
  const baseMs = 1800000000000;

  final frameBuilder = PointInTimeReplayFrameBuilder();
  final runner = ReplayWalkForwardStudyRunner();

  Candle bar(int index, {bool hitTargets = false}) {
    final openTimeMs = baseMs + index * stepMs;
    final closeTimeMs = openTimeMs + stepMs - 1;
    return Candle(
      symbol: 'BTCUSDT',
      instrumentId: instrumentId,
      interval: interval,
      openTimeMs: openTimeMs,
      closeTimeMs: closeTimeMs,
      open: 100,
      high: hitTargets ? 116 : 100.5,
      low: hitTargets ? 100 : 99.5,
      close: hitTargets ? 115 : 100,
      volume: 100,
      isClosed: true,
      eventTimeMs: closeTimeMs,
      receivedAtMs: closeTimeMs + 250,
      processedAtMs: closeTimeMs + 300,
      sourceClockOffsetMs: 0,
      sourceId: sourceId,
    );
  }

  StrategyAssessment candidate() => StrategyAssessment(
        strategy: BaselineStrategyKind.trendFollowing,
        interval: interval,
        direction: StrategyDirection.long,
        status: StrategyAssessmentStatus.monitoring,
        reason: 'research fixture',
        evidence: const ['confirmed test candidate'],
        pricePlan: const StrategyPricePlan(
          referenceEntryPrice: 100,
          entryZoneLowerBound: 99,
          entryZoneUpperBound: 101,
          stopLoss: 95,
          riskDistance: 5,
          riskDistanceAtr: 2,
          targets: [
            StrategyPriceTarget(multipleR: 1, price: 105),
            StrategyPriceTarget(multipleR: 2, price: 110),
            StrategyPriceTarget(multipleR: 3, price: 115),
          ],
        ),
      );

  ({
    List<Candle> archive,
    List<PointInTimeReplayDecision> decisions
  }) fixture() {
    final candles = [
      for (var index = 0; index < 12; index++)
        bar(index, hitTargets: index == 5 || index == 11),
    ];
    final points = <PointInTimeReplayDecision>[];
    for (var index = 0; index < candles.length; index++) {
      final time = candles[index].closeTimeUtc;
      final frame = frameBuilder.build(
        instrumentId: instrumentId,
        sourceId: sourceId,
        candlesByInterval: {interval: candles},
        decisionTimeUtc: time,
        availabilityDelay: Duration.zero,
      );
      points.add(
        PointInTimeReplayDecision(
          index: index,
          decisionTimeUtc: time,
          eligibleCandleCount: frame.candleCount,
          candleCounts: {
            for (final item in MarketInterval.values)
              item: frame.candlesFor(item).length,
          },
          latestClosedCandleCloseTimeMs: {
            for (final item in MarketInterval.values)
              item: frame.candlesFor(item).isEmpty
                  ? null
                  : frame.candlesFor(item).last.closeTimeMs,
          },
          marketAnalysis: MultiTimeframeMarketAnalysis(
            intervals: {
              for (final item in MarketInterval.values)
                item: IntervalTechnicalAnalysis.waiting(
                  interval: item,
                  reason: 'test fixture',
                  closedCandleCount: frame.candlesFor(item).length,
                ),
            },
          ),
          assessmentsByExecutionInterval: {
            interval: index == 3 || index == 9 ? [candidate()] : const [],
          },
        ),
      );
    }
    return (archive: candles, decisions: points);
  }

  ReplayWalkForwardPlan plan() => ReplayWalkForwardPlan.build(
        totalDecisionPoints: 12,
        initialTrainingFraction: 0.25,
        validationFraction: 0.25,
        stepFraction: 0.25,
        untouchedTestFraction: 0.25,
      );

  StrategyPositionRiskPolicy positionPolicy() =>
      StrategyPositionRiskPolicy(
        riskPercentOfEquity: 1,
        maximumExposurePercentOfEquity: 100,
        minimumQuantity: 0.001,
        quantityStep: 0.001,
      );

  ReplayExecutionAssumptions execution({
    Duration delay = Duration.zero,
  }) =>
      ReplayExecutionAssumptions(
        executionDelay: delay,
        feeBasisPointsPerSide: 10,
        slippageBasisPointsPerSide: 20,
        supportsShort: false,
      );

  test('runs each validation fold and the untouched test as separate portfolios', () {
    final data = fixture();
    final report = runner.run(
      plan: plan(),
      instrumentId: instrumentId,
      sourceId: sourceId,
      candlesByInterval: {interval: data.archive},
      decisions: data.decisions,
      availabilityDelay: Duration.zero,
      maximumEntryWait: const Duration(hours: 1),
      execution: execution(),
      initialEquityQuote: 10000,
      positionPolicy: positionPolicy(),
      targetExitPercentages: const [30, 30, 40],
      bootstrapSamples: 100,
    );

    expect(report.validationFolds, hasLength(2));
    expect(report.validationFolds[0].fold.trainingStartIndex, 0);
    expect(report.validationFolds[0].fold.trainingEndIndexExclusive, 3);
    expect(report.validationFolds[0].fold.validationStartIndex, 3);
    expect(report.validationFolds[0].fold.validationEndIndexExclusive, 6);
    expect(report.validationFolds[0].metrics.closedTradeCount, 1);
    expect(report.validationFolds[0].metrics.benchmark, isNotNull);
    expect(report.validationFolds[0].metrics.equityCurveObservationCount, 3);
    expect(report.validationFolds[1].metrics.closedTradeCount, 0);
    expect(report.validationFolds[1].metrics.benchmark, isNotNull);

    expect(report.untouchedTest.startIndex, 9);
    expect(report.untouchedTest.endIndexExclusive, 12);
    expect(report.untouchedTest.metrics.closedTradeCount, 1);
    expect(report.untouchedTest.metrics.benchmark, isNotNull);

    expect(report.profitableValidationFoldCount, 1);
    expect(report.averageValidationReturnPercent, isNotNull);
    expect(report.worstValidationReturnPercent, isNotNull);
    expect(report.strategyParametersRefit, isFalse);
    expect(report.publicationEligible, isFalse);
  });

  test('records missing benchmark history instead of inventing prices', () {
    final data = fixture();
    final report = runner.run(
      plan: plan(),
      instrumentId: instrumentId,
      sourceId: sourceId,
      candlesByInterval: {interval: data.archive},
      decisions: data.decisions,
      availabilityDelay: Duration.zero,
      maximumEntryWait: const Duration(hours: 1),
      execution: execution(delay: const Duration(days: 3)),
      initialEquityQuote: 10000,
      positionPolicy: positionPolicy(),
      targetExitPercentages: const [30, 30, 40],
      bootstrapSamples: 100,
    );

    expect(report.validationFolds.first.metrics.benchmark, isNull);
    expect(
      report.validationFolds.first.benchmarkUnavailableReason,
      isNotNull,
    );
  });

  test('rejects a plan whose point count does not match replay decisions', () {
    final data = fixture();
    expect(
      () => runner.run(
        plan: plan(),
        instrumentId: instrumentId,
        sourceId: sourceId,
        candlesByInterval: {interval: data.archive},
        decisions: data.decisions.take(11),
        availabilityDelay: Duration.zero,
        maximumEntryWait: const Duration(hours: 1),
        execution: execution(),
        initialEquityQuote: 10000,
        positionPolicy: positionPolicy(),
        targetExitPercentages: const [30, 30, 40],
      ),
      throwsArgumentError,
    );
  });
}
