import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/domain/market/candle.dart';
import 'package:orbit_ai/domain/market/candle_sequence_tracker.dart';
import 'package:orbit_ai/domain/market/market_interval.dart';

void main() {
  Candle makeCandle({
    required int openTimeMs,
    MarketInterval interval = MarketInterval.fifteenMinutes,
  }) {
    return Candle(
      symbol: 'BTCUSDT',
      interval: interval,
      openTimeMs: openTimeMs,
      closeTimeMs: openTimeMs + interval.duration.inMilliseconds - 1,
      open: 42000,
      high: 42200,
      low: 41900,
      close: 42100,
      volume: 10,
      isClosed: true,
      eventTimeMs: openTimeMs + interval.duration.inMilliseconds - 1,
      receivedAtMs: openTimeMs + interval.duration.inMilliseconds,
      processedAtMs: openTimeMs + interval.duration.inMilliseconds + 1,
      sourceClockOffsetMs: 0,
      sourceId: 'test',
    );
  }

  group('CandleSequenceTracker', () {
    test('accepts the first candle, repeated updates and the next boundary',
        () {
      const start = 1796258700000;
      const duration = 900000;
      final tracker = CandleSequenceTracker();

      expect(
        tracker.observe(makeCandle(openTimeMs: start)).state,
        CandleSequenceState.first,
      );
      expect(
        tracker.observe(makeCandle(openTimeMs: start)).state,
        CandleSequenceState.same,
      );
      expect(
        tracker.observe(makeCandle(openTimeMs: start + duration)).state,
        CandleSequenceState.next,
      );
    });

    test('detects missing candle boundaries and reports their count', () {
      const start = 1796258700000;
      const duration = 900000;
      final tracker = CandleSequenceTracker();

      tracker.seed(MarketInterval.fifteenMinutes, start);
      final observation = tracker.observe(
        makeCandle(openTimeMs: start + duration * 3),
      );

      expect(observation.state, CandleSequenceState.gap);
      expect(observation.missingCandles, 2);
    });

    test('detects an out-of-order event without moving the cursor backwards',
        () {
      const start = 1796258700000;
      const duration = 900000;
      final tracker = CandleSequenceTracker(
        initialPositions: {
          MarketInterval.fifteenMinutes: start + duration,
        },
      );

      final oldObservation = tracker.observe(
        makeCandle(openTimeMs: start),
      );
      expect(oldObservation.state, CandleSequenceState.outOfOrder);

      final expectedNext = tracker.observe(
        makeCandle(openTimeMs: start + duration * 2),
      );
      expect(expectedNext.state, CandleSequenceState.next);
    });

    test('seed only moves a sequence position forward', () {
      const start = 1796258700000;
      const duration = 900000;
      final tracker = CandleSequenceTracker(
        initialPositions: {
          MarketInterval.fifteenMinutes: start + duration * 2,
        },
      );

      tracker.seed(MarketInterval.fifteenMinutes, start);

      final next = tracker.observe(
        makeCandle(openTimeMs: start + duration * 3),
      );
      expect(next.state, CandleSequenceState.next);
    });

    test('keeps different intervals independent', () {
      const start = 1796258700000;
      const duration = 900000;
      final tracker = CandleSequenceTracker();

      tracker.observe(makeCandle(openTimeMs: start));
      final hourly = tracker.observe(
        makeCandle(
          openTimeMs: start,
          interval: MarketInterval.oneHour,
        ),
      );

      expect(hourly.state, CandleSequenceState.first);
      expect(
        tracker.observe(makeCandle(openTimeMs: start + duration)).state,
        CandleSequenceState.next,
      );
    });
  });
}
