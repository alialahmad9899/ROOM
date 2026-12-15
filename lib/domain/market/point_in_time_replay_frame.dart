import 'candle.dart';
import 'market_interval.dart';

/// Immutable market history that was available at one historical decision time.
///
/// A replay consumer can pass [candlesByInterval] directly to
/// [TechnicalMarketAnalyzer] and use [decisionTimeUtc] as its simulated clock.
class PointInTimeReplayFrame {
  PointInTimeReplayFrame._({
    required this.instrumentId,
    required this.sourceId,
    required this.decisionTimeUtc,
    required this.assumedAvailabilityDelay,
    required Map<MarketInterval, List<Candle>> candlesByInterval,
  }) : candlesByInterval = Map.unmodifiable({
          for (final interval in MarketInterval.values)
            interval: List<Candle>.unmodifiable(
              candlesByInterval[interval] ?? const <Candle>[],
            ),
        });

  final String instrumentId;
  final String sourceId;
  final DateTime decisionTimeUtc;

  /// Explicit conservative delay applied after the candle's known source time.
  final Duration assumedAvailabilityDelay;

  /// Contains an immutable, chronologically sorted list for every interval.
  final Map<MarketInterval, List<Candle>> candlesByInterval;

  int get candleCount => candlesByInterval.values.fold<int>(
        0,
        (total, candles) => total + candles.length,
      );

  List<Candle> candlesFor(MarketInterval interval) =>
      candlesByInterval[interval] ?? const <Candle>[];
}

/// Builds leakage-resistant point-in-time frames for historical replay.
///
/// A candle is eligible only when it is marked closed and both its close time
/// and source event time (whichever is later), plus the explicit availability
/// delay, are at or before the decision timestamp. The builder intentionally
/// does not use receivedAtMs or processedAtMs: REST history is often downloaded
/// long after the market event and those local timestamps are not historical
/// evidence of when the candle first became available.
class PointInTimeReplayFrameBuilder {
  const PointInTimeReplayFrameBuilder();

  PointInTimeReplayFrame build({
    required String instrumentId,
    required String sourceId,
    required Map<MarketInterval, Iterable<Candle>> candlesByInterval,
    required DateTime decisionTimeUtc,
    required Duration availabilityDelay,
  }) {
    if (instrumentId.trim().isEmpty) {
      throw ArgumentError.value(instrumentId, 'instrumentId');
    }
    if (sourceId.trim().isEmpty) {
      throw ArgumentError.value(sourceId, 'sourceId');
    }
    if (!decisionTimeUtc.isUtc) {
      throw ArgumentError.value(
        decisionTimeUtc,
        'decisionTimeUtc',
        'Must be a UTC timestamp.',
      );
    }
    if (availabilityDelay.isNegative) {
      throw ArgumentError.value(
        availabilityDelay,
        'availabilityDelay',
        'Cannot be negative.',
      );
    }

    // Round up to milliseconds so a sub-millisecond delay is never shortened.
    final delayMs = (availabilityDelay.inMicroseconds + 999) ~/ 1000;
    final latestKnownAtMs =
        decisionTimeUtc.millisecondsSinceEpoch - delayMs;
    final framed = <MarketInterval, List<Candle>>{};

    for (final interval in MarketInterval.values) {
      final supplied = candlesByInterval[interval] ?? const <Candle>[];
      final eligible = <Candle>[];
      final seenOpenTimes = <int>{};
      String? scopedSymbol;

      for (final candle in supplied) {
        if (candle.instrumentId != instrumentId || !candle.isClosed) {
          continue;
        }

        // Do not inspect data that was not available at this historical
        // decision time. Even a future source mismatch or corrupt future row
        // must not change an earlier replay result.
        final knownAtMs = candle.eventTimeMs > candle.closeTimeMs
            ? candle.eventTimeMs
            : candle.closeTimeMs;
        if (knownAtMs > latestKnownAtMs) continue;

        candle.validate();
        if (candle.interval != interval) {
          throw ArgumentError(
            'A replay interval contains a candle for a different interval.',
          );
        }
        if (candle.sourceId != sourceId) {
          throw StateError(
            'Replay input contains a different data source for the selected instrument.',
          );
        }
        if (scopedSymbol == null) {
          scopedSymbol = candle.symbol;
        } else if (candle.symbol != scopedSymbol) {
          throw StateError(
            'Replay input contains multiple provider symbols for one instrument.',
          );
        }

        if (!seenOpenTimes.add(candle.openTimeMs)) {
          throw StateError(
            'Replay input contains duplicate closed candles for one interval.',
          );
        }
        eligible.add(candle);
      }

      eligible.sort(
        (left, right) => left.openTimeMs.compareTo(right.openTimeMs),
      );
      framed[interval] = eligible;
    }

    return PointInTimeReplayFrame._(
      instrumentId: instrumentId,
      sourceId: sourceId,
      decisionTimeUtc: decisionTimeUtc,
      assumedAvailabilityDelay: availabilityDelay,
      candlesByInterval: framed,
    );
  }
}
