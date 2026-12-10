import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/domain/market/baseline_strategy_engine.dart';
import 'package:orbit_ai/domain/market/candle.dart';
import 'package:orbit_ai/domain/market/market_interval.dart';
import 'package:orbit_ai/domain/market/point_in_time_replay_runner.dart';
import 'package:orbit_ai/domain/market/strategy_assessment.dart';
import 'package:orbit_ai/domain/market/technical_market_analysis.dart';
import 'package:orbit_ai/domain/market/technical_market_analyzer.dart';

void main() {
  const instrumentId = 'crypto.spot.binance.BTC.USDT';
  const sourceId = 'binance_spot_public';

  final analyzer = TechnicalMarketAnalyzer(
    readinessPolicy: TechnicalMarketAnalyzer.conservativeReadinessPolicy(),
  );
  final runner = PointInTimeReplayRunner(technicalAnalyzer: analyzer);

  DateTime utc(int milliseconds) =>
      DateTime.fromMillisecondsSinceEpoch(milliseconds, isUtc: true);

  List<Candle> history({
    required MarketInterval interval,
    required int lastCloseTimeMs,
    int count = 220,
    double startingPrice = 30000,
    String dataSourceId = sourceId,
  }) {
    final step = interval.duration.inMilliseconds;
    final finalOpenTime = lastCloseTimeMs - step + 1;
    final firstOpenTime = finalOpenTime - (count - 1) * step;
    final candles = <Candle>[];
    var previousClose = startingPrice;

    for (var index = 0; index < count; index++) {
      final openTime = firstOpenTime + index * step;
      final closeTime = openTime + step - 1;
      final close = startingPrice + index * 8 + (index % 5) * 0.25;
      final open = index == 0 ? close : previousClose;
      candles.add(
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
          volume: 100 + (index % 7) * 5,
          isClosed: true,
          eventTimeMs: closeTime,
          receivedAtMs: closeTime + 250,
          processedAtMs: closeTime + 300,
          sourceClockOffsetMs: 0,
          sourceId: dataSourceId,
        ),
      );
      previousClose = close;
    }
    return candles;
  }

  Map<MarketInterval, List<Candle>> allIntervals({
    required int lastCloseTimeMs,
  }) {
    return {
      for (final interval in MarketInterval.values)
        interval: history(
          interval: interval,
          lastCloseTimeMs: lastCloseTimeMs,
        ),
    };
  }

  Candle futureCandle(Candle previous, {double price = 90000}) {
    final openTime = previous.openTimeMs +
        previous.interval.duration.inMilliseconds;
    final closeTime =
        openTime + previous.interval.duration.inMilliseconds - 1;
    return Candle(
      symbol: previous.symbol,
      instrumentId: previous.instrumentId,
      interval: previous.interval,
      openTimeMs: openTime,
      closeTimeMs: closeTime,
      open: previous.close,
      high: price + 10,
      low: previous.close - 10,
      close: price,
      volume: 1000,
      isClosed: true,
      eventTimeMs: closeTime,
      receivedAtMs: closeTime + 250,
      processedAtMs: closeTime + 300,
      sourceClockOffsetMs: 0,
      sourceId: previous.sourceId,
    );
  }

  PointInTimeReplayDecision replayOne({
    required Map<MarketInterval, Iterable<Candle>> candles,
    required DateTime decisionTime,
  }) {
    return runner
        .run(
          instrumentId: instrumentId,
          sourceId: sourceId,
          candlesByInterval: candles,
          decisionTimesUtc: [decisionTime],
          availabilityDelay: Duration.zero,
          clockSynchronized: true,
        )
        .single;
  }

  test('produces ordered snapshots and both configured strategies per interval', () {
    final decisionMs = 1_800_000_000_000;
    final candles = allIntervals(lastCloseTimeMs: decisionMs - 60000);
    final decisionTimes = [
      utc(decisionMs),
      utc(decisionMs + const Duration(minutes: 15).inMilliseconds),
    ];

    final results = runner.run(
      instrumentId: instrumentId,
      sourceId: sourceId,
      candlesByInterval: candles,
      decisionTimesUtc: decisionTimes,
      availabilityDelay: Duration.zero,
      clockSynchronized: true,
    ).toList();

    expect(results, hasLength(2));
    expect(results.map((item) => item.index), [0, 1]);
    expect(
      results.map((item) => item.decisionTimeUtc),
      decisionTimes,
    );
    expect(
      results.first.assessmentsByExecutionInterval.keys,
      [MarketInterval.fifteenMinutes, MarketInterval.oneHour],
    );
    expect(
      results.first.assessmentsByExecutionInterval.values.every(
        (items) => items.length == 2,
      ),
      isTrue,
    );
    expect(results.first.candleCounts.values, everyElement(220));
    expect(results.first.eligibleCandleCount, 880);
    expect(
      results.first.marketAnalysis.intervals.keys,
      containsAll(MarketInterval.values),
    );
  });

  test('a later candle cannot change an earlier replay assessment', () {
    final decisionMs = 1_800_000_000_000;
    final initial = allIntervals(lastCloseTimeMs: decisionMs - 60000);
    final extended = {
      for (final entry in initial.entries)
        entry.key: List<Candle>.of(entry.value),
    };
    final previous = extended[MarketInterval.fifteenMinutes]!.last;
    extended[MarketInterval.fifteenMinutes]!.add(
      futureCandle(previous),
    );

    final withoutFuture = replayOne(
      candles: initial,
      decisionTime: utc(decisionMs),
    );
    final withFuture = replayOne(
      candles: extended,
      decisionTime: utc(decisionMs),
    );

    expect(withFuture.candleCounts, withoutFuture.candleCounts);
    expect(
      withFuture.latestClosedCandleCloseTimeMs,
      withoutFuture.latestClosedCandleCloseTimeMs,
    );
    for (final interval in MarketInterval.values) {
      final before = withoutFuture.marketAnalysis.intervals[interval]!;
      final after = withFuture.marketAnalysis.intervals[interval]!;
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
    }
    expect(
      withFuture.assessments.map((item) => item.direction),
      withoutFuture.assessments.map((item) => item.direction),
    );
    expect(
      withFuture.assessments.map((item) => item.reason),
      withoutFuture.assessments.map((item) => item.reason),
    );
  });

  test('newly available bars appear only at the later decision point', () {
    final decisionMs = 1_800_000_000_000;
    final candles = allIntervals(lastCloseTimeMs: decisionMs - 60000);
    final firstFifteen = candles[MarketInterval.fifteenMinutes]!.last;
    final nextFifteen = futureCandle(firstFifteen);
    candles[MarketInterval.fifteenMinutes]!.add(nextFifteen);

    final results = runner.run(
      instrumentId: instrumentId,
      sourceId: sourceId,
      candlesByInterval: candles,
      decisionTimesUtc: [
        utc(decisionMs),
        utc(decisionMs + const Duration(minutes: 15).inMilliseconds),
      ],
      availabilityDelay: Duration.zero,
      clockSynchronized: true,
    ).toList();

    expect(
      results[0].candleCounts[MarketInterval.fifteenMinutes],
      220,
    );
    expect(
      results[1].candleCounts[MarketInterval.fifteenMinutes],
      221,
    );
    expect(
      results[1].latestClosedCandleCloseTimeMs[MarketInterval.fifteenMinutes],
      nextFifteen.closeTimeMs,
    );
  });

  test('rejects unsorted or duplicate decision times', () {
    final decisionMs = 1_800_000_000_000;
    final candles = allIntervals(lastCloseTimeMs: decisionMs - 60000);

    expect(
      () => runner.run(
        instrumentId: instrumentId,
        sourceId: sourceId,
        candlesByInterval: candles,
        decisionTimesUtc: [
          utc(decisionMs + 60000),
          utc(decisionMs),
        ],
        availabilityDelay: Duration.zero,
        clockSynchronized: true,
      ).toList(),
      throwsArgumentError,
    );
    expect(
      () => runner.run(
        instrumentId: instrumentId,
        sourceId: sourceId,
        candlesByInterval: candles,
        decisionTimesUtc: [
          utc(decisionMs),
          utc(decisionMs),
        ],
        availabilityDelay: Duration.zero,
        clockSynchronized: true,
      ).toList(),
      throwsArgumentError,
    );
  });

  test('rejects unsupported execution intervals and enforces the decision cap', () {
    final decisionMs = 1_800_000_000_000;
    final candles = allIntervals(lastCloseTimeMs: decisionMs - 60000);

    expect(
      () => runner.run(
        instrumentId: instrumentId,
        sourceId: sourceId,
        candlesByInterval: candles,
        decisionTimesUtc: [utc(decisionMs)],
        availabilityDelay: Duration.zero,
        clockSynchronized: true,
        executionIntervals: const [MarketInterval.fourHours],
      ),
      throwsArgumentError,
    );

    final capped = PointInTimeReplayRunner(
      technicalAnalyzer: analyzer,
      maximumDecisionPoints: 1,
    );
    expect(
      () => capped.run(
        instrumentId: instrumentId,
        sourceId: sourceId,
        candlesByInterval: candles,
        decisionTimesUtc: [
          utc(decisionMs),
          utc(decisionMs + const Duration(minutes: 15).inMilliseconds),
        ],
        availabilityDelay: Duration.zero,
        clockSynchronized: true,
      ).toList(),
      throwsStateError,
    );
  });

  test('rejects a non-UTC replay timestamp', () {
    final decisionMs = 1_800_000_000_000;
    final candles = allIntervals(lastCloseTimeMs: decisionMs - 60000);

    expect(
      () => runner.run(
        instrumentId: instrumentId,
        sourceId: sourceId,
        candlesByInterval: candles,
        decisionTimesUtc: [DateTime.fromMillisecondsSinceEpoch(decisionMs)],
        availabilityDelay: Duration.zero,
        clockSynchronized: true,
      ).toList(),
      throwsArgumentError,
    );
  });
}
