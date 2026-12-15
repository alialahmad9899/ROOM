import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/domain/market/candle.dart';
import 'package:orbit_ai/domain/market/market_interval.dart';
import 'package:orbit_ai/domain/market/point_in_time_replay_entry_simulator.dart';
import 'package:orbit_ai/domain/market/point_in_time_replay_frame.dart';
import 'package:orbit_ai/domain/market/point_in_time_replay_portfolio_runner.dart';
import 'package:orbit_ai/domain/market/point_in_time_replay_runner.dart';
import 'package:orbit_ai/domain/market/point_in_time_replay_trade_simulator.dart';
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
  final runner = PointInTimeReplayPortfolioRunner();

  DateTime utc(int milliseconds) =>
      DateTime.fromMillisecondsSinceEpoch(milliseconds, isUtc: true);

  Candle bar(
    int openTimeMs, {
    double open = 100,
    double high = 100.5,
    double low = 99.5,
    double close = 100,
  }) {
    final closeTimeMs = openTimeMs + stepMs - 1;
    return Candle(
      symbol: 'BTCUSDT',
      instrumentId: instrumentId,
      interval: interval,
      openTimeMs: openTimeMs,
      closeTimeMs: closeTimeMs,
      open: open,
      high: high,
      low: low,
      close: close,
      volume: 100,
      isClosed: true,
      eventTimeMs: closeTimeMs,
      receivedAtMs: closeTimeMs + 250,
      processedAtMs: closeTimeMs + 300,
      sourceClockOffsetMs: 0,
      sourceId: sourceId,
    );
  }

  StrategyAssessment candidate({
    StrategyDirection direction = StrategyDirection.long,
  }) =>
      StrategyAssessment(
        strategy: BaselineStrategyKind.trendFollowing,
        interval: interval,
        direction: direction,
        status: StrategyAssessmentStatus.monitoring,
        reason: 'candidate',
        evidence: const ['fixture'],
        pricePlan: StrategyPricePlan(
          referenceEntryPrice: 100,
          entryZoneLowerBound: 99,
          entryZoneUpperBound: 101,
          stopLoss: direction == StrategyDirection.long ? 95 : 105,
          riskDistance: 5,
          riskDistanceAtr: 2,
          targets: direction == StrategyDirection.long
              ? const [
                  StrategyPriceTarget(multipleR: 1, price: 105),
                  StrategyPriceTarget(multipleR: 2, price: 110),
                  StrategyPriceTarget(multipleR: 3, price: 115),
                ]
              : const [
                  StrategyPriceTarget(multipleR: 1, price: 95),
                  StrategyPriceTarget(multipleR: 2, price: 90),
                  StrategyPriceTarget(multipleR: 3, price: 85),
                ],
        ),
      );

  PointInTimeReplayDecision decision({
    required int index,
    required int timeMs,
    required List<Candle> candles,
    List<StrategyAssessment> assessments = const [],
  }) {
    final time = utc(timeMs);
    final frame = frameBuilder.build(
      instrumentId: instrumentId,
      sourceId: sourceId,
      candlesByInterval: {interval: candles},
      decisionTimeUtc: time,
      availabilityDelay: Duration.zero,
    );
    return PointInTimeReplayDecision(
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
        interval: assessments,
      },
    );
  }

  ReplayExecutionAssumptions execution({
    double feeBps = 10,
    double slippageBps = 0,
  }) =>
      ReplayExecutionAssumptions(
        executionDelay: Duration.zero,
        feeBasisPointsPerSide: feeBps,
        slippageBasisPointsPerSide: slippageBps,
        supportsShort: false,
      );

  StrategyPositionRiskPolicy positionPolicy() =>
      StrategyPositionRiskPolicy(
        riskPercentOfEquity: 1,
        maximumExposurePercentOfEquity: 100,
        minimumQuantity: 0.001,
        quantityStep: 0.001,
      );

  List<double> allocations() => const [30, 30, 40];

  test('connects decisions to one sequential position and updates equity after close', () {
    final signalBar = bar(baseMs);
    final entryBar = bar(
      baseMs + stepMs,
      high: 101,
      low: 99.5,
      close: 100.5,
    );
    final targetBar = bar(
      baseMs + 2 * stepMs,
      high: 116,
      low: 100,
      close: 115,
    );
    final archive = {
      interval: [signalBar, entryBar, targetBar],
    };

    final steps = runner.run(
      instrumentId: instrumentId,
      sourceId: sourceId,
      candlesByInterval: archive,
      decisions: [
        decision(
          index: 0,
          timeMs: signalBar.closeTimeMs,
          candles: [signalBar],
          assessments: [candidate()],
        ),
        decision(
          index: 1,
          timeMs: entryBar.closeTimeMs,
          candles: [signalBar, entryBar],
          assessments: [candidate(direction: StrategyDirection.short)],
        ),
        decision(
          index: 2,
          timeMs: targetBar.closeTimeMs,
          candles: [signalBar, entryBar, targetBar],
          assessments: [candidate(direction: StrategyDirection.short)],
        ),
      ],
      availabilityDelay: Duration.zero,
      maximumEntryWait: const Duration(hours: 1),
      execution: execution(),
      initialEquityQuote: 10000,
      positionPolicy: positionPolicy(),
      targetExitPercentages: allocations(),
    ).toList();

    expect(steps.map((step) => step.event), [
      ReplayPortfolioStepEvent.candidateCaptured,
      ReplayPortfolioStepEvent.positionOpen,
      ReplayPortfolioStepEvent.tradeClosed,
    ]);
    expect(steps[1].hasOpenPosition, isTrue);
    expect(steps[2].completedTrade?.status, ReplayTradeStatus.targetsCompleted);
    expect(steps[2].closedTradeCount, 1);
    expect(steps[2].equityQuote, greaterThan(10000));
    expect(steps[2].activeStrategy, isNull);
  });

  test('skips simultaneous candidates instead of selecting by hidden priority', () {
    final signalBar = bar(baseMs);
    final steps = runner.run(
      instrumentId: instrumentId,
      sourceId: sourceId,
      candlesByInterval: {interval: [signalBar]},
      decisions: [
        decision(
          index: 0,
          timeMs: signalBar.closeTimeMs,
          candles: [signalBar],
          assessments: [
            candidate(),
            candidate(direction: StrategyDirection.short),
          ],
        ),
      ],
      availabilityDelay: Duration.zero,
      maximumEntryWait: const Duration(hours: 1),
      execution: execution(),
      initialEquityQuote: 10000,
      positionPolicy: positionPolicy(),
      targetExitPercentages: allocations(),
    ).toList();

    expect(steps.single.event, ReplayPortfolioStepEvent.multipleCandidatesSkipped);
    expect(steps.single.ambiguousSignalCount, 1);
    expect(steps.single.activeStrategy, isNull);
  });

  test('does not open a second candidate while a position remains open', () {
    final signalBar = bar(baseMs);
    final entryBar = bar(baseMs + stepMs, high: 101, low: 99.5);
    final noExitBar = bar(
      baseMs + 2 * stepMs,
      high: 103,
      low: 99.8,
      close: 102,
    );
    final archive = {
      interval: [signalBar, entryBar, noExitBar],
    };

    final steps = runner.run(
      instrumentId: instrumentId,
      sourceId: sourceId,
      candlesByInterval: archive,
      decisions: [
        decision(
          index: 0,
          timeMs: signalBar.closeTimeMs,
          candles: [signalBar],
          assessments: [candidate()],
        ),
        decision(
          index: 1,
          timeMs: entryBar.closeTimeMs,
          candles: [signalBar, entryBar],
          assessments: [candidate()],
        ),
        decision(
          index: 2,
          timeMs: noExitBar.closeTimeMs,
          candles: [signalBar, entryBar, noExitBar],
          assessments: [candidate(direction: StrategyDirection.short)],
        ),
      ],
      availabilityDelay: Duration.zero,
      maximumEntryWait: const Duration(hours: 1),
      execution: execution(),
      initialEquityQuote: 10000,
      positionPolicy: positionPolicy(),
      targetExitPercentages: allocations(),
    ).toList();

    expect(steps[1].event, ReplayPortfolioStepEvent.positionOpen);
    expect(steps[2].event, ReplayPortfolioStepEvent.positionOpen);
    expect(steps[2].activeDirection, StrategyDirection.long);
    expect(steps[2].closedTradeCount, 0);
  });

  test('rejects replay decisions whose as-of frame does not match', () {
    final signalBar = bar(baseMs);
    expect(
      () => runner.run(
        instrumentId: instrumentId,
        sourceId: sourceId,
        candlesByInterval: {interval: [signalBar]},
        decisions: [
          decision(
            index: 0,
            timeMs: signalBar.closeTimeMs,
            candles: const [],
            assessments: [candidate()],
          ),
        ],
        availabilityDelay: Duration.zero,
        maximumEntryWait: const Duration(hours: 1),
        execution: execution(),
        initialEquityQuote: 10000,
        positionPolicy: positionPolicy(),
        targetExitPercentages: allocations(),
      ).toList(),
      throwsStateError,
    );
  });

  test('preserves negative equity after a gap loss and blocks new entries', () {
    final signalBar = bar(baseMs);
    final entryBar = bar(
      baseMs + stepMs,
      high: 100.5,
      low: 99.5,
      close: 100,
    );
    final gapThroughStop = bar(
      baseMs + 2 * stepMs,
      open: 1000,
      high: 1005,
      low: 999,
      close: 1000,
    );
    final laterBar = bar(
      baseMs + 3 * stepMs,
      open: 1000,
      high: 1002,
      low: 998,
      close: 1000,
    );

    final steps = runner.run(
      instrumentId: instrumentId,
      sourceId: sourceId,
      candlesByInterval: {
        interval: [signalBar, entryBar, gapThroughStop, laterBar],
      },
      decisions: [
        decision(
          index: 0,
          timeMs: signalBar.closeTimeMs,
          candles: [signalBar],
          assessments: [candidate(direction: StrategyDirection.short)],
        ),
        decision(
          index: 1,
          timeMs: entryBar.closeTimeMs,
          candles: [signalBar, entryBar],
        ),
        decision(
          index: 2,
          timeMs: gapThroughStop.closeTimeMs,
          candles: [signalBar, entryBar, gapThroughStop],
        ),
        decision(
          index: 3,
          timeMs: laterBar.closeTimeMs,
          candles: [signalBar, entryBar, gapThroughStop, laterBar],
          assessments: [candidate()],
        ),
      ],
      availabilityDelay: Duration.zero,
      maximumEntryWait: const Duration(hours: 1),
      execution: ReplayExecutionAssumptions(
        executionDelay: Duration.zero,
        feeBasisPointsPerSide: 0,
        slippageBasisPointsPerSide: 0,
        supportsShort: true,
      ),
      initialEquityQuote: 1000,
      positionPolicy: positionPolicy(),
      targetExitPercentages: allocations(),
    ).toList();

    expect(steps[0].event, ReplayPortfolioStepEvent.candidateCaptured);
    expect(steps[1].event, ReplayPortfolioStepEvent.positionOpen);
    expect(steps[2].event, ReplayPortfolioStepEvent.equityDepleted);
    expect(steps[2].completedTrade?.status, ReplayTradeStatus.stopped);
    expect(steps[2].equityQuote, lessThan(0));
    expect(steps[3].event, ReplayPortfolioStepEvent.equityDepleted);
    expect(steps[3].activeStrategy, isNull);
    expect(steps[3].equityQuote, steps[2].equityQuote);
  });

}
