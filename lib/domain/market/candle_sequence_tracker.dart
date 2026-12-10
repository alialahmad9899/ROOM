import 'candle.dart';
import 'market_interval.dart';

enum CandleSequenceState {
  first,
  same,
  next,
  gap,
  outOfOrder,
}

class CandleSequenceObservation {
  const CandleSequenceObservation({
    required this.state,
    required this.currentOpenTimeMs,
    this.previousOpenTimeMs,
    this.missingCandles = 0,
  });

  final CandleSequenceState state;
  final int? previousOpenTimeMs;
  final int currentOpenTimeMs;
  final int missingCandles;
}

/// Tracks candle-open-time progression independently for each interval.
///
/// The tracker is intentionally small and deterministic. It detects a
/// skipped candle boundary or an old event arriving after a newer one, then
/// lets the market-data source decide how to reconcile the sequence.
class CandleSequenceTracker {
  CandleSequenceTracker({
    Map<MarketInterval, int>? initialPositions,
  }) : _lastOpenTimeMs = Map<MarketInterval, int>.of(
          initialPositions ?? const {},
        );

  final Map<MarketInterval, int> _lastOpenTimeMs;

  /// Seeds a durable historical position without ever moving the live
  /// sequence backwards.
  void seed(MarketInterval interval, int openTimeMs) {
    if (openTimeMs <= 0) {
      throw ArgumentError.value(openTimeMs, 'openTimeMs');
    }
    final current = _lastOpenTimeMs[interval];
    if (current == null || openTimeMs > current) {
      _lastOpenTimeMs[interval] = openTimeMs;
    }
  }

  CandleSequenceObservation observe(Candle candle) {
    final currentOpenTimeMs = candle.openTimeMs;
    final previousOpenTimeMs = _lastOpenTimeMs[candle.interval];

    if (previousOpenTimeMs == null) {
      _lastOpenTimeMs[candle.interval] = currentOpenTimeMs;
      return CandleSequenceObservation(
        state: CandleSequenceState.first,
        currentOpenTimeMs: currentOpenTimeMs,
      );
    }

    if (currentOpenTimeMs == previousOpenTimeMs) {
      return CandleSequenceObservation(
        state: CandleSequenceState.same,
        previousOpenTimeMs: previousOpenTimeMs,
        currentOpenTimeMs: currentOpenTimeMs,
      );
    }

    if (currentOpenTimeMs < previousOpenTimeMs) {
      return CandleSequenceObservation(
        state: CandleSequenceState.outOfOrder,
        previousOpenTimeMs: previousOpenTimeMs,
        currentOpenTimeMs: currentOpenTimeMs,
      );
    }

    final durationMs = candle.interval.duration.inMilliseconds;
    final deltaMs = currentOpenTimeMs - previousOpenTimeMs;
    _lastOpenTimeMs[candle.interval] = currentOpenTimeMs;

    if (deltaMs == durationMs) {
      return CandleSequenceObservation(
        state: CandleSequenceState.next,
        previousOpenTimeMs: previousOpenTimeMs,
        currentOpenTimeMs: currentOpenTimeMs,
      );
    }

    final steps = (deltaMs + durationMs - 1) ~/ durationMs;
    final missingCandles = steps > 0 ? steps - 1 : 0;
    return CandleSequenceObservation(
      state: CandleSequenceState.gap,
      previousOpenTimeMs: previousOpenTimeMs,
      currentOpenTimeMs: currentOpenTimeMs,
      missingCandles: missingCandles,
    );
  }
}
