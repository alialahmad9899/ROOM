import 'baseline_strategy_engine.dart';
import 'candle.dart';
import 'market_interval.dart';
import 'point_in_time_replay_frame.dart';
import 'strategy_assessment.dart';
import 'technical_market_analysis.dart';
import 'technical_market_analyzer.dart';

/// One strategy-analysis snapshot produced at a historical decision time.
///
/// The result deliberately keeps summaries and assessments, not the full
/// candle windows, so callers can stream a long replay without retaining every
/// growing history frame in memory.
class PointInTimeReplayDecision {
  PointInTimeReplayDecision({
    required this.index,
    required this.decisionTimeUtc,
    required this.eligibleCandleCount,
    required Map<MarketInterval, int> candleCounts,
    required Map<MarketInterval, int?> latestClosedCandleCloseTimeMs,
    required this.marketAnalysis,
    required Map<MarketInterval, List<StrategyAssessment>>
        assessmentsByExecutionInterval,
  })  : candleCounts = Map.unmodifiable(candleCounts),
        latestClosedCandleCloseTimeMs =
            Map.unmodifiable(latestClosedCandleCloseTimeMs),
        assessmentsByExecutionInterval = Map.unmodifiable({
          for (final entry in assessmentsByExecutionInterval.entries)
            entry.key: List<StrategyAssessment>.unmodifiable(entry.value),
        });

  /// Zero-based position in the caller-supplied decision-time sequence.
  final int index;
  final DateTime decisionTimeUtc;
  final int eligibleCandleCount;
  final Map<MarketInterval, int> candleCounts;
  final Map<MarketInterval, int?> latestClosedCandleCloseTimeMs;
  final MultiTimeframeMarketAnalysis marketAnalysis;
  final Map<MarketInterval, List<StrategyAssessment>>
      assessmentsByExecutionInterval;

  Iterable<StrategyAssessment> get assessments =>
      assessmentsByExecutionInterval.values.expand((items) => items);

  int get candidateCount => assessments.where((item) => item.isCandidate).length;
}

/// Sequential point-in-time analysis runner for historical research.
///
/// Decision timestamps must be strictly increasing and UTC. At each timestamp
/// the runner builds a fresh as-of frame, performs technical analysis with a
/// simulated clock, then evaluates the selected baseline strategies. Output is
/// lazy: a caller may aggregate each result and discard it before requesting
/// the next point.
class PointInTimeReplayRunner {
  PointInTimeReplayRunner({
    required this.technicalAnalyzer,
    BaselineStrategyEngine? strategyEngine,
    this.frameBuilder = const PointInTimeReplayFrameBuilder(),
    this.maximumDecisionPoints = 10000,
  }) : strategyEngine = strategyEngine ?? BaselineStrategyEngine() {
    if (maximumDecisionPoints < 1) {
      throw ArgumentError.value(
        maximumDecisionPoints,
        'maximumDecisionPoints',
        'Must be positive.',
      );
    }
  }

  final TechnicalMarketAnalyzer technicalAnalyzer;
  final BaselineStrategyEngine strategyEngine;
  final PointInTimeReplayFrameBuilder frameBuilder;
  final int maximumDecisionPoints;

  /// Runs one analysis snapshot per supplied historical decision timestamp.
  ///
  /// The supported execution intervals match the current research strategies:
  /// 15m and 1h. More intervals can be added when corresponding strategies and
  /// execution rules have been validated.
  Iterable<PointInTimeReplayDecision> run({
    required String instrumentId,
    required String sourceId,
    required Map<MarketInterval, Iterable<Candle>> candlesByInterval,
    required Iterable<DateTime> decisionTimesUtc,
    required Duration availabilityDelay,
    required bool clockSynchronized,
    Iterable<MarketInterval> executionIntervals = const [
      MarketInterval.fifteenMinutes,
      MarketInterval.oneHour,
    ],
  }) {
    final selectedIntervals = executionIntervals.toList(growable: false);
    if (selectedIntervals.isEmpty ||
        selectedIntervals.toSet().length != selectedIntervals.length ||
        selectedIntervals.any(
          (interval) =>
              interval != MarketInterval.fifteenMinutes &&
              interval != MarketInterval.oneHour,
        )) {
      throw ArgumentError(
        'Replay execution intervals must be a non-empty, unique subset of 15m and 1h.',
      );
    }
    if (availabilityDelay.isNegative) {
      throw ArgumentError.value(
        availabilityDelay,
        'availabilityDelay',
        'Cannot be negative.',
      );
    }
    if (instrumentId.trim().isEmpty || sourceId.trim().isEmpty) {
      throw ArgumentError('Instrument and source identifiers are required.');
    }

    return _run(
      instrumentId: instrumentId,
      sourceId: sourceId,
      candlesByInterval: candlesByInterval,
      decisionTimesUtc: decisionTimesUtc,
      availabilityDelay: availabilityDelay,
      clockSynchronized: clockSynchronized,
      executionIntervals: selectedIntervals,
    );
  }

  Iterable<PointInTimeReplayDecision> _run({
    required String instrumentId,
    required String sourceId,
    required Map<MarketInterval, Iterable<Candle>> candlesByInterval,
    required Iterable<DateTime> decisionTimesUtc,
    required Duration availabilityDelay,
    required bool clockSynchronized,
    required List<MarketInterval> executionIntervals,
  }) sync* {
    DateTime? previousDecisionTime;
    var index = 0;

    for (final decisionTime in decisionTimesUtc) {
      if (!decisionTime.isUtc) {
        throw ArgumentError.value(
          decisionTime,
          'decisionTimesUtc',
          'Every replay decision timestamp must be UTC.',
        );
      }
      if (previousDecisionTime != null &&
          !decisionTime.isAfter(previousDecisionTime)) {
        throw ArgumentError(
          'Replay decision timestamps must be strictly increasing.',
        );
      }
      if (index >= maximumDecisionPoints) {
        throw StateError(
          'Replay exceeded the configured limit of $maximumDecisionPoints decision points.',
        );
      }

      final frame = frameBuilder.build(
        instrumentId: instrumentId,
        sourceId: sourceId,
        candlesByInterval: candlesByInterval,
        decisionTimeUtc: decisionTime,
        availabilityDelay: availabilityDelay,
      );
      final analysis = technicalAnalyzer.analyze(
        instrumentId: instrumentId,
        sourceId: sourceId,
        candlesByInterval: frame.candlesByInterval,
        nowUtc: decisionTime,
        clockSynchronized: clockSynchronized,
      );

      final assessments = <MarketInterval, List<StrategyAssessment>>{};
      for (final interval in executionIntervals) {
        assessments[interval] = strategyEngine.assessBoth(
          market: analysis,
          executionInterval: interval,
        );
      }

      final candleCounts = <MarketInterval, int>{};
      final latestCloseTimes = <MarketInterval, int?>{};
      for (final interval in MarketInterval.values) {
        final candles = frame.candlesFor(interval);
        candleCounts[interval] = candles.length;
        latestCloseTimes[interval] =
            candles.isEmpty ? null : candles.last.closeTimeMs;
      }

      yield PointInTimeReplayDecision(
        index: index,
        decisionTimeUtc: decisionTime,
        eligibleCandleCount: frame.candleCount,
        candleCounts: candleCounts,
        latestClosedCandleCloseTimeMs: latestCloseTimes,
        marketAnalysis: analysis,
        assessmentsByExecutionInterval: assessments,
      );

      previousDecisionTime = decisionTime;
      index++;
    }
  }
}
