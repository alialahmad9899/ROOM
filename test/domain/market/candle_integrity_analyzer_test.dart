import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/domain/market/candle.dart';
import 'package:orbit_ai/domain/market/candle_integrity_analyzer.dart';
import 'package:orbit_ai/domain/market/market_interval.dart';

void main() {
  const analyzer = CandleIntegrityAnalyzer();

  Candle candle({
    required int openTimeMs,
    required int eventTimeMs,
    bool closed = true,
    String sourceId = 'binance_public',
    MarketDataTransport transport = MarketDataTransport.rest,
    double close = 100,
    int receivedAtMs = 2000000000000,
    int sourceClockOffsetMs = 0,
  }) {
    return Candle(
      symbol: 'BTCUSDT',
      interval: MarketInterval.fifteenMinutes,
      openTimeMs: openTimeMs,
      closeTimeMs:
          openTimeMs + MarketInterval.fifteenMinutes.duration.inMilliseconds - 1,
      open: 100,
      high: 102,
      low: 99,
      close: close,
      volume: 10,
      isClosed: closed,
      eventTimeMs: eventTimeMs,
      receivedAtMs: receivedAtMs,
      processedAtMs: receivedAtMs + 2,
      sourceClockOffsetMs: sourceClockOffsetMs,
      transport: transport,
      sourceId: sourceId,
    );
  }

  group('CandleIntegrityAnalyzer', () {
    test('accepts a contiguous closed-candle sequence', () {
      final step = MarketInterval.fifteenMinutes.duration.inMilliseconds;
      final report = analyzer.analyze([
        candle(openTimeMs: 1000000, eventTimeMs: 1899999),
        candle(openTimeMs: 1000000 + step, eventTimeMs: 2799999),
        candle(openTimeMs: 1000000 + step * 2, eventTimeMs: 3699999),
      ]);

      expect(report.isClean, isTrue);
      expect(report.checkedCandles, 3);
    });

    test('reports a missing closed candle and its count', () {
      final step = MarketInterval.fifteenMinutes.duration.inMilliseconds;
      final report = analyzer.analyze([
        candle(openTimeMs: 1000000, eventTimeMs: 1899999),
        candle(openTimeMs: 1000000 + step * 3, eventTimeMs: 4599999),
      ]);

      expect(report.gapCount, 1);
      expect(report.issues.single.missingCandles, 2);
      expect(report.isClean, isFalse);
    });

    test('reports an exact duplicate event', () {
      final first = candle(openTimeMs: 1000000, eventTimeMs: 1899999);
      final report = analyzer.analyze([first, first]);

      expect(report.duplicateCount, 1);
    });

    test('allows revisions to an open candle with increasing event time', () {
      final report = analyzer.analyze([
        candle(
          openTimeMs: 1000000,
          eventTimeMs: 1200000,
          closed: false,
          sourceId: 'binance_public',
          transport: MarketDataTransport.webSocket,
        ),
        candle(
          openTimeMs: 1000000,
          eventTimeMs: 1300000,
          closed: false,
          sourceId: 'binance_public',
          transport: MarketDataTransport.webSocket,
          close: 101,
        ),
      ]);

      expect(report.duplicateCount, 0);
      expect(report.outOfOrderCount, 0);
      expect(report.gapCount, 0);
    });

    test('reports an older candle arriving after a newer one', () {
      final report = analyzer.analyze([
        candle(openTimeMs: 2000000, eventTimeMs: 2899999),
        candle(openTimeMs: 1000000, eventTimeMs: 1899999),
      ]);

      expect(report.outOfOrderCount, 1);
    });

    test('reports a regressing event timestamp for the same candle', () {
      final report = analyzer.analyze([
        candle(
          openTimeMs: 1000000,
          eventTimeMs: 1500000,
          closed: false,
          sourceId: 'binance_public',
          transport: MarketDataTransport.webSocket,
        ),
        candle(
          openTimeMs: 1000000,
          eventTimeMs: 1400000,
          closed: false,
          sourceId: 'binance_public',
          transport: MarketDataTransport.webSocket,
        ),
      ]);

      expect(report.outOfOrderCount, 1);
    });

    test('does not label historical REST candles as stale live events', () {
      final report = analyzer.analyze([
        candle(
          openTimeMs: 1000000,
          eventTimeMs: 1899999,
          sourceId: 'binance_public',
          receivedAtMs: 2000000000000,
        ),
      ]);

      expect(report.staleLiveEventCount, 0);
    });

    test('does not judge live latency when the source clock is unsynchronized', () {
      final report = analyzer.analyze(
        [
          candle(
            openTimeMs: 1000000,
            eventTimeMs: 1999990000000,
            transport: MarketDataTransport.webSocket,
            receivedAtMs: 2000000000000,
          ),
        ],
        sourceClockSynchronized: false,
      );

      expect(report.staleLiveEventCount, 0);
    });

    test('reports a delayed live WebSocket event', () {
      final report = analyzer.analyze([
        candle(
          openTimeMs: 1000000,
          eventTimeMs: 1999990000000,
          sourceId: 'binance_public',
          transport: MarketDataTransport.webSocket,
          receivedAtMs: 2000000000000,
        ),
      ]);

      expect(report.staleLiveEventCount, 1);
    });

    test('exposes a concise quality summary', () {
      final report = analyzer.analyze([
        candle(openTimeMs: 1000000, eventTimeMs: 1899999),
        candle(openTimeMs: 1000000, eventTimeMs: 1899999),
      ]);

      expect(report.summary, contains('تكرار: 1'));
    });

    test('reports invalid OHLC data', () {
      final invalid = Candle(
        symbol: 'BTCUSDT',
        interval: MarketInterval.fifteenMinutes,
        openTimeMs: 1000000,
        closeTimeMs: 1899999,
        open: 100,
        high: 98,
        low: 99,
        close: 100,
        volume: 1,
        isClosed: true,
        eventTimeMs: 1899999,
        receivedAtMs: 2000000000000,
        processedAtMs: 2000000000001,
        sourceClockOffsetMs: 0,
        sourceId: 'binance_public',
      );

      final report = analyzer.analyze([invalid]);

      expect(report.invalidCount, 1);
    });
  });
}
