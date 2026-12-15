import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/domain/market/candle.dart';
import 'package:orbit_ai/domain/market/market_interval.dart';
import 'package:orbit_ai/domain/market/point_in_time_replay_entry_simulator.dart';
import 'package:orbit_ai/domain/market/point_in_time_replay_frame.dart';
import 'package:orbit_ai/domain/market/point_in_time_replay_trade_simulator.dart';
import 'package:orbit_ai/domain/market/strategy_assessment.dart';
import 'package:orbit_ai/domain/market/strategy_risk_engine.dart';

void main() {
  const instrumentId = 'crypto.spot.binance.BTC.USDT';
  const sourceId = 'binance_spot_public';
  const interval = MarketInterval.fifteenMinutes;
  const stepMs = 15 * 60 * 1000;
  const baseMs = 1800000000000;

  final simulator = PointInTimeReplayTradeSimulator();
  final frameBuilder = PointInTimeReplayFrameBuilder();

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

  StrategyAssessment candidate(StrategyDirection direction) {
    return StrategyAssessment(
      strategy: BaselineStrategyKind.trendFollowing,
      interval: interval,
      direction: direction,
      status: StrategyAssessmentStatus.monitoring,
      reason: 'research candidate',
      evidence: const ['confirmed test fixture'],
      pricePlan: StrategyPricePlan(
        referenceEntryPrice: 100,
        entryZoneLowerBound: 99,
        entryZoneUpperBound: 101,
        stopLoss: direction == StrategyDirection.long ? 95 : 105,
        riskDistance: 5,
        riskDistanceAtr: 2.5,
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
  }

  PointInTimeReplayFrame frame(
    List<Candle> candles, {
    required int decisionTimeMs,
  }) {
    return frameBuilder.build(
      instrumentId: instrumentId,
      sourceId: sourceId,
      candlesByInterval: {interval: candles},
      decisionTimeUtc: utc(decisionTimeMs),
      availabilityDelay: Duration.zero,
    );
  }

  ReplayExecutionAssumptions execution({
    Duration delay = Duration.zero,
    bool supportsShort = false,
    double feeBps = 10,
    double slippageBps = 0,
  }) =>
      ReplayExecutionAssumptions(
        executionDelay: delay,
        feeBasisPointsPerSide: feeBps,
        slippageBasisPointsPerSide: slippageBps,
        supportsShort: supportsShort,
      );

  StrategyPositionRiskPolicy positionPolicy() =>
      StrategyPositionRiskPolicy(
        riskPercentOfEquity: 1,
        maximumExposurePercentOfEquity: 100,
        minimumQuantity: 0.001,
        quantityStep: 0.001,
      );

  List<double> allocations() => const [30, 30, 40];

  test('simulates three partial target exits and all fees', () {
    final signalBar = bar(baseMs);
    final entryBar = bar(
      baseMs + stepMs,
      open: 100,
      high: 101,
      low: 99.5,
      close: 100.5,
    );
    final targetBar = bar(
      baseMs + 2 * stepMs,
      open: 100.5,
      high: 116,
      low: 100,
      close: 115,
    );
    final pointInTimeFrame = frame(
      [signalBar, entryBar, targetBar],
      decisionTimeMs: baseMs + 3 * stepMs,
    );

    final result = simulator.simulate(
      frame: pointInTimeFrame,
      assessment: candidate(StrategyDirection.long),
      signalAvailableAtUtc: signalBar.closeTimeUtc,
      maximumEntryWait: const Duration(hours: 1),
      execution: execution(),
      accountEquityQuote: 10000,
      positionPolicy: positionPolicy(),
      targetExitPercentages: allocations(),
    );

    expect(result.status, ReplayTradeStatus.targetsCompleted);
    expect(result.initialQuantity, greaterThan(0));
    expect(result.remainingQuantity, 0);
    expect(result.exits, hasLength(3));
    expect(
      result.exits.map((exit) => exit.targetMultipleR),
      [1, 2, 3],
    );
    expect(result.closedAtUtc, targetBar.closeTimeUtc);
    expect(
      result.allocatedEntryFeesOnClosedQuantityQuote,
      closeTo(result.entryFeeQuote, 1e-8),
    );
    expect(
      result.netRealizedPnlQuote,
      closeTo(
        result.grossRealizedPnlQuote -
            result.entryFeeQuote -
            result.exitFeesQuote,
        1e-8,
      ),
    );
  });

  test('stop wins when a single candle touches stop and all targets', () {
    final signalBar = bar(baseMs);
    final entryBar = bar(baseMs + stepMs, high: 101, low: 99.5);
    final conflictBar = bar(
      baseMs + 2 * stepMs,
      high: 116,
      low: 94,
      close: 100,
    );
    final result = simulator.simulate(
      frame: frame(
        [signalBar, entryBar, conflictBar],
        decisionTimeMs: baseMs + 3 * stepMs,
      ),
      assessment: candidate(StrategyDirection.long),
      signalAvailableAtUtc: signalBar.closeTimeUtc,
      maximumEntryWait: const Duration(hours: 1),
      execution: execution(),
      accountEquityQuote: 10000,
      positionPolicy: positionPolicy(),
      targetExitPercentages: allocations(),
    );

    expect(result.status, ReplayTradeStatus.stopped);
    expect(result.exits, hasLength(1));
    expect(result.exits.single.kind, ReplayTradeExitKind.stop);
    expect(result.remainingQuantity, 0);
  });

  test('leaves a position open rather than inventing an end-of-sample exit', () {
    final signalBar = bar(baseMs);
    final entryBar = bar(
      baseMs + stepMs,
      high: 101,
      low: 99.5,
      close: 100.2,
    );
    final noExitBar = bar(
      baseMs + 2 * stepMs,
      high: 103,
      low: 99.8,
      close: 102,
    );
    final result = simulator.simulate(
      frame: frame(
        [signalBar, entryBar, noExitBar],
        decisionTimeMs: baseMs + 3 * stepMs,
      ),
      assessment: candidate(StrategyDirection.long),
      signalAvailableAtUtc: signalBar.closeTimeUtc,
      maximumEntryWait: const Duration(hours: 1),
      execution: execution(),
      accountEquityQuote: 10000,
      positionPolicy: positionPolicy(),
      targetExitPercentages: allocations(),
    );

    expect(result.status, ReplayTradeStatus.open);
    expect(result.remainingQuantity, greaterThan(0));
    expect(result.unrealizedGrossPnlQuote, greaterThan(0));
    expect(result.closedAtUtc, isNull);
  });

  test('applies adverse gap-through-stop open and exit slippage', () {
    final signalBar = bar(baseMs);
    final entryBar = bar(baseMs + stepMs, high: 101, low: 99.5);
    final gapStop = bar(
      baseMs + 2 * stepMs,
      open: 90,
      high: 91,
      low: 89,
      close: 90,
    );
    final result = simulator.simulate(
      frame: frame(
        [signalBar, entryBar, gapStop],
        decisionTimeMs: baseMs + 3 * stepMs,
      ),
      assessment: candidate(StrategyDirection.long),
      signalAvailableAtUtc: signalBar.closeTimeUtc,
      maximumEntryWait: const Duration(hours: 1),
      execution: execution(slippageBps: 25),
      accountEquityQuote: 10000,
      positionPolicy: positionPolicy(),
      targetExitPercentages: allocations(),
    );

    expect(result.status, ReplayTradeStatus.stopped);
    expect(result.exits.single.referenceExitPrice, 90);
    expect(result.exits.single.simulatedExitFillPrice, closeTo(89.775, 1e-9));
  });

  test('rejects short position on Spot unless explicitly permitted', () {
    final signalBar = bar(baseMs);
    final result = simulator.simulate(
      frame: frame(
        [signalBar, bar(baseMs + stepMs)],
        decisionTimeMs: baseMs + 2 * stepMs,
      ),
      assessment: candidate(StrategyDirection.short),
      signalAvailableAtUtc: signalBar.closeTimeUtc,
      maximumEntryWait: const Duration(hours: 1),
      execution: execution(),
      accountEquityQuote: 10000,
      positionPolicy: positionPolicy(),
      targetExitPercentages: allocations(),
    );

    expect(result.status, ReplayTradeStatus.unsupportedDirection);
  });

  test('expires a candidate that never enters before maximum entry wait', () {
    final signalBar = bar(baseMs);
    final result = simulator.simulate(
      frame: frame(
        [signalBar, bar(baseMs + stepMs)],
        decisionTimeMs: baseMs + 2 * stepMs,
      ),
      assessment: candidate(StrategyDirection.long),
      signalAvailableAtUtc: signalBar.closeTimeUtc,
      maximumEntryWait: const Duration(minutes: 1),
      execution: execution(delay: const Duration(days: 1)),
      accountEquityQuote: 10000,
      positionPolicy: positionPolicy(),
      targetExitPercentages: allocations(),
    );

    expect(result.status, ReplayTradeStatus.entryExpired);
  });

  test('portfolio exposure guard rejects overlapping and open-ended positions', () {
    final guard = const ReplayPortfolioExposureGuard();
    final positions = [
      ReplayPortfolioPositionWindow(
        positionId: 'one',
        entryAtUtc: utc(baseMs),
        closedAtUtc: utc(baseMs + 2 * stepMs),
      ),
      ReplayPortfolioPositionWindow(
        positionId: 'two',
        entryAtUtc: utc(baseMs + stepMs),
        closedAtUtc: utc(baseMs + 3 * stepMs),
      ),
    ];

    expect(guard.findViolations(positions), hasLength(1));
    expect(() => guard.validateNonOverlapping(positions), throwsStateError);

    expect(
      () => guard.validateNonOverlapping([
        ReplayPortfolioPositionWindow(
          positionId: 'open',
          entryAtUtc: utc(baseMs),
          closedAtUtc: null,
        ),
        ReplayPortfolioPositionWindow(
          positionId: 'later',
          entryAtUtc: utc(baseMs + 4 * stepMs),
          closedAtUtc: utc(baseMs + 5 * stepMs),
        ),
      ]),
      throwsStateError,
    );

    expect(
      guard.findViolations([
        ReplayPortfolioPositionWindow(
          positionId: 'long',
          entryAtUtc: utc(baseMs),
          closedAtUtc: utc(baseMs + 10 * stepMs),
        ),
        ReplayPortfolioPositionWindow(
          positionId: 'short',
          entryAtUtc: utc(baseMs + stepMs),
          closedAtUtc: utc(baseMs + 2 * stepMs),
        ),
        ReplayPortfolioPositionWindow(
          positionId: 'later-but-overlaps-long',
          entryAtUtc: utc(baseMs + 3 * stepMs),
          closedAtUtc: utc(baseMs + 4 * stepMs),
        ),
      ]),
      hasLength(2),
    );
  });
}
