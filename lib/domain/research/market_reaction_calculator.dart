import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../market/candle.dart';
import '../market/market_interval.dart';
import '../market/point_in_time_replay_frame.dart';
import 'research_models.dart';

/// Measures one explicitly anchored market reaction using only closed candles
/// that were available at [calculatedAtUtc].
///
/// [eventAtUtc] must be selected by the caller according to [eventClockBasis].
/// The calculator never substitutes a provider-observed clock for a publisher
/// publication time or an economic scheduled time.
class MarketReactionCalculator {
  const MarketReactionCalculator({
    this.frameBuilder = const PointInTimeReplayFrameBuilder(),
  });

  final PointInTimeReplayFrameBuilder frameBuilder;

  MarketReactionRecord calculate({
    required String reactionId,
    required ResearchReferenceKind referenceKind,
    required String referenceId,
    required ResearchEventClockBasis eventClockBasis,
    required DateTime eventAtUtc,
    required DateTime windowEndUtc,
    required String instrumentId,
    required String marketSourceId,
    required MarketInterval interval,
    required Iterable<Candle> historicalCandles,
    required DateTime calculatedAtUtc,
    Duration availabilityDelay = Duration.zero,
  }) {
    if (!eventAtUtc.isUtc ||
        !windowEndUtc.isUtc ||
        !calculatedAtUtc.isUtc ||
        !windowEndUtc.isAfter(eventAtUtc) ||
        calculatedAtUtc.isBefore(windowEndUtc) ||
        availabilityDelay.isNegative) {
      throw ArgumentError(
        'Reaction event time, window and calculation time are invalid.',
      );
    }

    final frame = frameBuilder.build(
      instrumentId: instrumentId,
      sourceId: marketSourceId,
      candlesByInterval: {interval: historicalCandles},
      decisionTimeUtc: calculatedAtUtc,
      availabilityDelay: availabilityDelay,
    );
    final candles = frame.candlesFor(interval);

    Candle? baseline;
    Candle? reactionEnd;
    var baselineIndex = -1;
    var reactionEndIndex = -1;
    for (var index = 0; index < candles.length; index++) {
      final candle = candles[index];
      if (!candle.closeTimeUtc.isAfter(eventAtUtc)) {
        baseline = candle;
        baselineIndex = index;
      }
      if (!candle.closeTimeUtc.isAfter(windowEndUtc)) {
        reactionEnd = candle;
        reactionEndIndex = index;
      }
    }

    if (baseline == null) {
      throw StateError(
        'No eligible closed candle exists at or before the selected event clock.',
      );
    }
    if (reactionEnd == null ||
        reactionEndIndex <= baselineIndex ||
        reactionEnd.closeTimeUtc.isBefore(
          windowEndUtc.subtract(interval.duration),
        )) {
      throw StateError(
        'Insufficient closed candles cover the post-event reaction window.',
      );
    }

    final usedCandles =
        candles.sublist(baselineIndex, reactionEndIndex + 1);
    final canonicalData = jsonEncode([
      instrumentId,
      marketSourceId,
      interval.exchangeCode,
      eventAtUtc.toIso8601String(),
      windowEndUtc.toIso8601String(),
      eventClockBasis.name,
      availabilityDelay.inMicroseconds,
      for (final candle in usedCandles)
        [
          candle.openTimeMs,
          candle.closeTimeMs,
          candle.eventTimeMs,
          candle.open,
          candle.high,
          candle.low,
          candle.close,
          candle.volume,
        ],
    ]);
    final digest = sha256.convert(utf8.encode(canonicalData)).toString();

    final reaction = MarketReactionRecord(
      reactionId: reactionId,
      referenceKind: referenceKind,
      referenceId: referenceId,
      instrumentId: instrumentId,
      marketSourceId: marketSourceId,
      interval: interval,
      windowStartUtc: eventAtUtc,
      windowEndUtc: windowEndUtc,
      eventClockBasis: eventClockBasis,
      baselineCloseAtUtc: baseline.closeTimeUtc,
      reactionCloseAtUtc: reactionEnd.closeTimeUtc,
      startPrice: baseline.close,
      endPrice: reactionEnd.close,
      calculatedAtUtc: calculatedAtUtc,
      closedCandleCount: usedCandles.length,
      datasetDigest: digest,
    );
    reaction.validate();
    return reaction;
  }
}
