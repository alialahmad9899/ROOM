import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/domain/market/candle.dart';
import 'package:orbit_ai/domain/market/market_interval.dart';
import 'package:orbit_ai/domain/market/point_in_time_replay_entry_simulator.dart';
import 'package:orbit_ai/domain/market/point_in_time_replay_frame.dart';
import 'package:orbit_ai/domain/market/strategy_assessment.dart';

void main() {
  const instrumentId = 'crypto.spot.binance.BTC.USDT';
  const sourceId = 'binance_spot_public';
  const interval = MarketInterval.fifteenMinutes;
  const stepMs = 15 * 60 * 1000;
  const baseMs = 1800000000000;

  final simulator = PointInTimeReplayEntrySimulator();
  final frameBuilder = PointInTimeReplayFrameBuilder();

  DateTime utc(int milliseconds) =>
      DateTime.fromMillisecondsSinceEpoch(milliseconds, isUtc: true);

  Candle bar(int openTimeMs, {double open = 100}) {
    final closeTimeMs = openTimeMs + stepMs - 1;
    return Candle(
      symbol: 'BTCUSDT',
      instrumentId: instrumentId,
      interval: interval,
      openTimeMs: openTimeMs,
      closeTimeMs: closeTimeMs,
      open: open,
      high: open + 2,
      low: open - 2,
      close: open,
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
      pricePlan: const StrategyPricePlan(
        referenceEntryPrice: 100,
        entryZoneLowerBound: 99,
        entryZoneUpperBound: 101,
        stopLoss: 95,
        riskDistance: 5,
        riskDistanceAtr: 2.5,
        targets: [
          StrategyPriceTarget(multipleR: 1, price: 105),
          StrategyPriceTarget(multipleR: 2, price: 110),
          StrategyPriceTarget(multipleR: 3, price: 115),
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

  ReplayExecutionAssumptions assumptions({
    Duration delay = Duration.zero,
    double feeBps = 10,
    double slippageBps = 20,
    bool supportsShort = false,
  }) {
    return ReplayExecutionAssumptions(
      executionDelay: delay,
      feeBasisPointsPerSide: feeBps,
      slippageBasisPointsPerSide: slippageBps,
      supportsShort: supportsShort,
    );
  }

  test('fills at the first eligible bar open after delay and applies costs', () {
    final first = bar(baseMs);
    final second = bar(baseMs + stepMs);
    final third = bar(baseMs + 2 * stepMs);
    final pointInTimeFrame = frame(
      [first, second, third],
      decisionTimeMs: baseMs + 3 * stepMs,
    );
    final signalTime = utc(first.closeTimeMs);
    final result = simulator.simulate(
      frame: pointInTimeFrame,
      assessment: candidate(StrategyDirection.long),
      signalAvailableAtUtc: signalTime,
      assumptions: assumptions(delay: const Duration(minutes: 5)),
    );

    expect(result.status, ReplayEntryFillStatus.filled);
    expect(result.executionCandleOpenTimeUtc, third.openTimeUtc);
    expect(result.referenceOpenPrice, 100);
    expect(result.simulatedFillPrice, closeTo(100.2, 1e-10));
    expect(result.estimatedEntryFeePerUnitQuote, closeTo(0.1002, 1e-10));
    expect(result.slippageCostPerUnitQuote, closeTo(0.2, 1e-10));
    expect(
      result.earliestEligibleBarOpenAtUtc,
      utc(signalTime.millisecondsSinceEpoch + 5 * 60 * 1000),
    );
  });

  test('waits when no closed bar has opened after the configured delay', () {
    final first = bar(baseMs);
    final second = bar(baseMs + stepMs);
    final pointInTimeFrame = frame(
      [first, second],
      decisionTimeMs: baseMs + 2 * stepMs,
    );
    final signalTime = utc(first.closeTimeMs);
    final result = simulator.simulate(
      frame: pointInTimeFrame,
      assessment: candidate(StrategyDirection.long),
      signalAvailableAtUtc: signalTime,
      assumptions: assumptions(delay: const Duration(minutes: 5)),
    );

    expect(result.status, ReplayEntryFillStatus.waitingForEligibleBar);
    expect(result.isFilled, isFalse);
    expect(result.simulatedFillPrice, isNull);
  });

  test('does not chase when the first eligible bar opens outside the entry zone', () {
    final first = bar(baseMs);
    final second = bar(baseMs + stepMs, open: 102);
    final third = bar(baseMs + 2 * stepMs, open: 100);
    final pointInTimeFrame = frame(
      [first, second, third],
      decisionTimeMs: baseMs + 3 * stepMs,
    );
    final result = simulator.simulate(
      frame: pointInTimeFrame,
      assessment: candidate(StrategyDirection.long),
      signalAvailableAtUtc: utc(first.closeTimeMs),
      assumptions: assumptions(),
    );

    expect(result.status, ReplayEntryFillStatus.entryZoneMissed);
    expect(result.executionCandleOpenTimeUtc, second.openTimeUtc);
    expect(result.referenceOpenPrice, 102);
    expect(result.simulatedFillPrice, isNull);
  });

  test('rejects short entry unless the explicit assumptions permit it', () {
    final first = bar(baseMs);
    final second = bar(baseMs + stepMs);
    final pointInTimeFrame = frame(
      [first, second],
      decisionTimeMs: baseMs + 2 * stepMs,
    );
    final signalTime = utc(first.closeTimeMs);

    final blocked = simulator.simulate(
      frame: pointInTimeFrame,
      assessment: candidate(StrategyDirection.short),
      signalAvailableAtUtc: signalTime,
      assumptions: assumptions(),
    );
    expect(blocked.status, ReplayEntryFillStatus.unsupportedDirection);

    final permitted = simulator.simulate(
      frame: pointInTimeFrame,
      assessment: candidate(StrategyDirection.short),
      signalAvailableAtUtc: signalTime,
      assumptions: assumptions(supportsShort: true),
    );
    expect(permitted.status, ReplayEntryFillStatus.filled);
    expect(permitted.simulatedFillPrice, closeTo(99.8, 1e-10));
    expect(permitted.estimatedEntryFeePerUnitQuote, closeTo(0.0998, 1e-10));
  });

  test('rejects future or non-UTC signal timestamps', () {
    final first = bar(baseMs);
    final pointInTimeFrame = frame(
      [first],
      decisionTimeMs: baseMs + stepMs,
    );

    expect(
      () => simulator.simulate(
        frame: pointInTimeFrame,
        assessment: candidate(StrategyDirection.long),
        signalAvailableAtUtc: utc(baseMs + 2 * stepMs),
        assumptions: assumptions(),
      ),
      throwsArgumentError,
    );

    expect(
      () => simulator.simulate(
        frame: pointInTimeFrame,
        assessment: candidate(StrategyDirection.long),
        signalAvailableAtUtc: DateTime.fromMillisecondsSinceEpoch(
          first.closeTimeMs,
        ),
        assumptions: assumptions(),
      ),
      throwsArgumentError,
    );
  });

  test('rejects invalid cost assumptions', () {
    expect(
      () => ReplayExecutionAssumptions(
        executionDelay: const Duration(seconds: -1),
        feeBasisPointsPerSide: 10,
        slippageBasisPointsPerSide: 20,
        supportsShort: false,
      ),
      throwsArgumentError,
    );
    expect(
      () => ReplayExecutionAssumptions(
        executionDelay: Duration.zero,
        feeBasisPointsPerSide: 10000,
        slippageBasisPointsPerSide: 20,
        supportsShort: false,
      ),
      throwsArgumentError,
    );
  });
}
