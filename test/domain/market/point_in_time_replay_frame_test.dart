import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/domain/market/candle.dart';
import 'package:orbit_ai/domain/market/market_interval.dart';
import 'package:orbit_ai/domain/market/point_in_time_replay_frame.dart';
import 'package:orbit_ai/domain/market/technical_market_analysis.dart';
import 'package:orbit_ai/domain/market/technical_market_analyzer.dart';

void main() {
  const instrumentId = 'crypto.spot.binance.BTC.USDT';
  const sourceId = 'binance_spot_public';
  const builder = PointInTimeReplayFrameBuilder();

  Candle makeCandle({
    required MarketInterval interval,
    required int openTimeMs,
    String candleInstrumentId = instrumentId,
    String candleSourceId = sourceId,
    String symbol = 'BTCUSDT',
    bool isClosed = true,
    int? eventTimeMs,
    int? receivedAtMs,
    int? processedAtMs,
    double price = 100,
  }) {
    final closeTimeMs =
        openTimeMs + interval.duration.inMilliseconds - 1;
    final event = eventTimeMs ?? closeTimeMs;
    final received = receivedAtMs ?? event + 100;
    return Candle(
      symbol: symbol,
      instrumentId: candleInstrumentId,
      interval: interval,
      openTimeMs: openTimeMs,
      closeTimeMs: closeTimeMs,
      open: price,
      high: price + 2,
      low: price - 2,
      close: price,
      volume: 100,
      isClosed: isClosed,
      eventTimeMs: event,
      receivedAtMs: received,
      processedAtMs: processedAtMs ?? received + 1,
      sourceClockOffsetMs: 0,
      sourceId: candleSourceId,
    );
  }

  DateTime utc(int milliseconds) =>
      DateTime.fromMillisecondsSinceEpoch(milliseconds, isUtc: true);

  test('includes a candle only when close and source event plus delay are known',
      () {
    const interval = MarketInterval.fifteenMinutes;
    final openTime = 1_700_000_000_000;
    final candle = makeCandle(
      interval: interval,
      openTimeMs: openTime,
      eventTimeMs:
          openTime + interval.duration.inMilliseconds - 1 + 3000,
      // Historical REST data can be downloaded after the replay decision.
      receivedAtMs: 1_900_000_000_000,
      processedAtMs: 1_900_000_000_001,
    );
    final sourceKnownAt = candle.eventTimeMs;
    final delay = const Duration(milliseconds: 2500);
    final decision = utc(sourceKnownAt + delay.inMilliseconds);

    final included = builder.build(
      instrumentId: instrumentId,
      sourceId: sourceId,
      candlesByInterval: {interval: [candle]},
      decisionTimeUtc: decision,
      availabilityDelay: delay,
    );
    final oneMillisecondEarly = builder.build(
      instrumentId: instrumentId,
      sourceId: sourceId,
      candlesByInterval: {interval: [candle]},
      decisionTimeUtc: utc(decision.millisecondsSinceEpoch - 1),
      availabilityDelay: delay,
    );

    expect(included.candlesFor(interval), [candle]);
    expect(oneMillisecondEarly.candlesFor(interval), isEmpty);
  });

  test('excludes open candles and candles that close after decision time', () {
    const interval = MarketInterval.oneHour;
    final openTime = 1_700_000_000_000;
    final closed = makeCandle(interval: interval, openTimeMs: openTime);
    final stillOpen = makeCandle(
      interval: interval,
      openTimeMs: openTime + interval.duration.inMilliseconds,
      isClosed: false,
    );
    final futureClosed = makeCandle(
      interval: interval,
      openTimeMs: openTime + 2 * interval.duration.inMilliseconds,
    );
    final frame = builder.build(
      instrumentId: instrumentId,
      sourceId: sourceId,
      candlesByInterval: {
        interval: [futureClosed, stillOpen, closed],
      },
      decisionTimeUtc: utc(closed.closeTimeMs + 1000),
      availabilityDelay: Duration.zero,
    );

    expect(frame.candlesFor(interval), [closed]);
  });

  test('sorts candles and returns an immutable frame for every interval', () {
    const interval = MarketInterval.fifteenMinutes;
    final first = makeCandle(
      interval: interval,
      openTimeMs: 1_700_000_000_000,
    );
    final second = makeCandle(
      interval: interval,
      openTimeMs: first.openTimeMs + interval.duration.inMilliseconds,
    );
    final frame = builder.build(
      instrumentId: instrumentId,
      sourceId: sourceId,
      candlesByInterval: {
        interval: [second, first],
      },
      decisionTimeUtc: utc(second.closeTimeMs + 1000),
      availabilityDelay: Duration.zero,
    );

    expect(frame.candlesFor(interval), [first, second]);
    expect(frame.candlesByInterval.keys, containsAll(MarketInterval.values));
    expect(frame.candleCount, 2);
    expect(
      () => frame.candlesFor(interval).add(first),
      throwsA(isA<UnsupportedError>()),
    );
    expect(
      () => frame.candlesByInterval.clear(),
      throwsA(isA<UnsupportedError>()),
    );
  });

  test('rejects source mixing and duplicate closed candle timestamps', () {
    const interval = MarketInterval.fifteenMinutes;
    final first = makeCandle(
      interval: interval,
      openTimeMs: 1_700_000_000_000,
    );

    expect(
      () => builder.build(
        instrumentId: instrumentId,
        sourceId: sourceId,
        candlesByInterval: {
          interval: [
            first,
            makeCandle(
              interval: interval,
              openTimeMs: first.openTimeMs + interval.duration.inMilliseconds,
              candleSourceId: 'another_source',
            ),
          ],
        },
        decisionTimeUtc: utc(first.closeTimeMs + 1_000_000),
        availabilityDelay: Duration.zero,
      ),
      throwsStateError,
    );

    expect(
      () => builder.build(
        instrumentId: instrumentId,
        sourceId: sourceId,
        candlesByInterval: {
          interval: [first, first],
        },
        decisionTimeUtc: utc(first.closeTimeMs + 1000),
        availabilityDelay: Duration.zero,
      ),
      throwsStateError,
    );
  });

  test('rejects interval mismatch, non-UTC time and negative delay', () {
    const interval = MarketInterval.fifteenMinutes;
    final candle = makeCandle(
      interval: MarketInterval.oneHour,
      openTimeMs: 1_700_000_000_000,
    );

    expect(
      () => builder.build(
        instrumentId: instrumentId,
        sourceId: sourceId,
        candlesByInterval: {interval: [candle]},
        decisionTimeUtc: utc(candle.closeTimeMs + 1000),
        availabilityDelay: Duration.zero,
      ),
      throwsArgumentError,
    );
    expect(
      () => builder.build(
        instrumentId: instrumentId,
        sourceId: sourceId,
        candlesByInterval: <MarketInterval, Iterable<Candle>>{},
        decisionTimeUtc: DateTime(2026, 12, 1),
        availabilityDelay: Duration.zero,
      ),
      throwsArgumentError,
    );
    expect(
      () => builder.build(
        instrumentId: instrumentId,
        sourceId: sourceId,
        candlesByInterval: <MarketInterval, Iterable<Candle>>{},
        decisionTimeUtc: DateTime.utc(2026, 12, 1),
        availabilityDelay: const Duration(seconds: -1),
      ),
      throwsArgumentError,
    );
  });

  test('future candles cannot change historical technical analysis', () {
    const interval = MarketInterval.fifteenMinutes;
    final step = interval.duration.inMilliseconds;
    const count = 230;
    const lastCloseTimeMs = 1_765_000_000_000;
    final firstOpenTimeMs =
        lastCloseTimeMs - (count - 1) * step - (step - 1);
    final history = <Candle>[];
    var previousClose = 30_000.0;

    for (var index = 0; index < count; index++) {
      final openTime = firstOpenTimeMs + index * step;
      final close = 30_000.0 + index * 9 + (index % 7) * 0.5;
      final open = index == 0 ? close : previousClose;
      final closeTime = openTime + step - 1;
      history.add(
        Candle(
          symbol: 'BTCUSDT',
          instrumentId: instrumentId,
          interval: interval,
          openTimeMs: openTime,
          closeTimeMs: closeTime,
          open: open,
          high: (open > close ? open : close) + 3,
          low: (open < close ? open : close) - 3,
          close: close,
          volume: 100 + (index % 5) * 10,
          isClosed: true,
          eventTimeMs: closeTime,
          // These timestamps represent a later REST download, not historical
          // market availability; the frame builder must not use them.
          receivedAtMs: closeTime + 60_000,
          processedAtMs: closeTime + 60_001,
          sourceClockOffsetMs: 0,
          sourceId: sourceId,
        ),
      );
      previousClose = close;
    }

    final decision = utc(lastCloseTimeMs + 1000);
    final futureOpenTime = firstOpenTimeMs + count * step;
    final futureClosed = makeCandle(
      interval: interval,
      openTimeMs: futureOpenTime,
      price: 90_000,
    );
    final futureOpen = makeCandle(
      interval: interval,
      openTimeMs: futureOpenTime + step,
      isClosed: false,
      price: 91_000,
    );

    final beforeFutureData = builder.build(
      instrumentId: instrumentId,
      sourceId: sourceId,
      candlesByInterval: {interval: history},
      decisionTimeUtc: decision,
      availabilityDelay: Duration.zero,
    );
    final afterFutureData = builder.build(
      instrumentId: instrumentId,
      sourceId: sourceId,
      candlesByInterval: {
        interval: [...history, futureClosed, futureOpen],
      },
      decisionTimeUtc: decision,
      availabilityDelay: Duration.zero,
    );

    final analyzer = TechnicalMarketAnalyzer(
      readinessPolicy: TechnicalMarketAnalyzer.conservativeReadinessPolicy(),
    );
    final baseline = analyzer.analyze(
      instrumentId: instrumentId,
      sourceId: sourceId,
      candlesByInterval: beforeFutureData.candlesByInterval,
      nowUtc: beforeFutureData.decisionTimeUtc,
      clockSynchronized: true,
    );
    final withFutureRows = analyzer.analyze(
      instrumentId: instrumentId,
      sourceId: sourceId,
      candlesByInterval: afterFutureData.candlesByInterval,
      nowUtc: afterFutureData.decisionTimeUtc,
      clockSynchronized: true,
    );

    final before = baseline.intervals[interval]!;
    final after = withFutureRows.intervals[interval]!;
    expect(before.state, MarketAnalysisState.ready);
    expect(after.state, before.state);
    expect(after.closedCandleCount, before.closedCandleCount);
    expect(after.latestClose, before.latestClose);
    expect(after.ema20, before.ema20);
    expect(after.ema50, before.ema50);
    expect(after.ema200, before.ema200);
    expect(after.rsi14, before.rsi14);
    expect(after.macdHistogram, before.macdHistogram);
    expect(after.atr14, before.atr14);
    expect(after.regime, before.regime);
  });

  test('future source mismatches are invisible until their availability time', () {
    const interval = MarketInterval.fifteenMinutes;
    final primary = makeCandle(
      interval: interval,
      openTimeMs: 1_700_000_000_000,
    );
    final futureOtherSource = makeCandle(
      interval: interval,
      openTimeMs: primary.openTimeMs + interval.duration.inMilliseconds,
      candleSourceId: 'future_alternate_source',
    );

    final beforeAvailability = builder.build(
      instrumentId: instrumentId,
      sourceId: sourceId,
      candlesByInterval: {
        interval: [primary, futureOtherSource],
      },
      decisionTimeUtc: utc(primary.closeTimeMs + 1000),
      availabilityDelay: Duration.zero,
    );
    expect(beforeAvailability.candlesFor(interval), [primary]);

    expect(
      () => builder.build(
        instrumentId: instrumentId,
        sourceId: sourceId,
        candlesByInterval: {
          interval: [primary, futureOtherSource],
        },
        decisionTimeUtc: utc(futureOtherSource.closeTimeMs + 1000),
        availabilityDelay: Duration.zero,
      ),
      throwsStateError,
    );
  });

}
