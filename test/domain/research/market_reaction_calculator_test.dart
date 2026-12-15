import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/domain/market/candle.dart';
import 'package:orbit_ai/domain/market/market_interval.dart';
import 'package:orbit_ai/domain/research/market_reaction_calculator.dart';
import 'package:orbit_ai/domain/research/research_models.dart';

void main() {
  const instrumentId = 'crypto.spot.binance.BTC.USDT';
  const sourceId = 'binance_spot_public';
  const interval = MarketInterval.fifteenMinutes;
  const stepMs = 15 * 60 * 1000;
  final eventAt = DateTime.utc(2026, 12, 16, 9, 5);
  final windowEnd = DateTime.utc(2026, 12, 16, 10, 0);
  final calculatedAt = DateTime.utc(2026, 12, 16, 10, 5);
  const calculator = MarketReactionCalculator();

  Candle candle(
    int index, {
    required double close,
    double? open,
    double? high,
    double? low,
    bool isClosed = true,
  }) {
    final openTime = DateTime.utc(2026, 12, 16, 8, 45)
        .millisecondsSinceEpoch + index * stepMs;
    final closeTime = openTime + stepMs - 1;
    final candleOpen = open ?? close;
    return Candle(
      symbol: 'BTCUSDT',
      instrumentId: instrumentId,
      interval: interval,
      openTimeMs: openTime,
      closeTimeMs: closeTime,
      open: candleOpen,
      high: high ?? (candleOpen > close ? candleOpen : close) + 1,
      low: low ?? (candleOpen < close ? candleOpen : close) - 1,
      close: close,
      volume: 100,
      isClosed: isClosed,
      eventTimeMs: closeTime,
      receivedAtMs: closeTime + 200,
      processedAtMs: closeTime + 300,
      sourceClockOffsetMs: 0,
      sourceId: sourceId,
    );
  }

  test('uses the last closed pre-event price and the last available post-event close', () {
    final record = calculator.calculate(
      reactionId: 'reaction-1',
      referenceKind: ResearchReferenceKind.economicCalendarEvent,
      referenceId: 'te_calendar:87220',
      eventClockBasis: ResearchEventClockBasis.economicScheduledTime,
      eventAtUtc: eventAt,
      windowEndUtc: windowEnd,
      instrumentId: instrumentId,
      marketSourceId: sourceId,
      interval: interval,
      historicalCandles: [
        for (var index = 0; index < 6; index++)
          candle(index, close: 100.0 + index),
        candle(6, close: 106.0, isClosed: false),
        candle(7, close: 999.0),
      ],
      calculatedAtUtc: calculatedAt,
    );

    expect(
      record.baselineCloseAtUtc,
      DateTime.utc(2026, 12, 16, 9, 0)
          .subtract(const Duration(milliseconds: 1)),
    );
    expect(
      record.reactionCloseAtUtc,
      DateTime.utc(2026, 12, 16, 10, 0)
          .subtract(const Duration(milliseconds: 1)),
    );
    expect(record.startPrice, 100);
    expect(record.endPrice, 104);
    expect(record.closedCandleCount, 5);
    expect(record.eventClockBasis, ResearchEventClockBasis.economicScheduledTime);
    expect(record.datasetDigest, matches(RegExp(r'^[0-9a-f]{64}$')));
    expect(
      record.observedReturnPercent,
      closeTo((104 - 100) / 100 * 100, 1e-10),
    );
  });

  test('future and open candles cannot leak into the reaction result', () {
    final candles = [
      for (var index = 0; index < 6; index++)
        candle(index, close: 100.0 + index),
      candle(6, close: 106.0, isClosed: false),
      candle(7, close: 999.0),
    ];
    final first = calculator.calculate(
      reactionId: 'reaction-a',
      referenceKind: ResearchReferenceKind.newsArticle,
      referenceId: 'news-1',
      eventClockBasis: ResearchEventClockBasis.providerObservedTime,
      eventAtUtc: eventAt,
      windowEndUtc: windowEnd,
      instrumentId: instrumentId,
      marketSourceId: sourceId,
      interval: interval,
      historicalCandles: candles,
      calculatedAtUtc: calculatedAt,
    );
    final second = calculator.calculate(
      reactionId: 'reaction-b',
      referenceKind: ResearchReferenceKind.newsArticle,
      referenceId: 'news-1',
      eventClockBasis: ResearchEventClockBasis.providerObservedTime,
      eventAtUtc: eventAt,
      windowEndUtc: windowEnd,
      instrumentId: instrumentId,
      marketSourceId: sourceId,
      interval: interval,
      historicalCandles: [...candles, candle(8, close: 5000.0)],
      calculatedAtUtc: calculatedAt,
    );

    expect(first.startPrice, second.startPrice);
    expect(first.endPrice, second.endPrice);
    expect(first.datasetDigest, second.datasetDigest);
  });

  test('rejects a reaction window without a baseline or a post-event close', () {
    expect(
      () => calculator.calculate(
        reactionId: 'no-baseline',
        referenceKind: ResearchReferenceKind.newsArticle,
        referenceId: 'news-2',
        eventClockBasis: ResearchEventClockBasis.publisherPublicationTime,
        eventAtUtc: DateTime.utc(2026, 12, 17, 15),
        windowEndUtc: DateTime.utc(2026, 12, 17, 16),
        instrumentId: instrumentId,
        marketSourceId: sourceId,
        interval: interval,
        historicalCandles: [candle(0, close: 100)],
        calculatedAtUtc: DateTime.utc(2026, 12, 17, 16, 5),
      ),
      throwsStateError,
    );
  });
}
