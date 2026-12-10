import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/domain/market/candle.dart';
import 'package:orbit_ai/domain/market/market_interval.dart';

void main() {
  group('Candle.fromBinanceEnvelope', () {
    final receivedAt = DateTime.utc(2026, 12, 3, 1, 0);
    final processedAt = DateTime.utc(2026, 12, 3, 1, 0, 1);

    Map<String, dynamic> sample({
      String interval = '15m',
      bool closed = false,
      String close = '42001.50',
      String high = '42100.00',
      String low = '41900.00',
    }) {
      return {
        'stream': 'btcusdt@kline_$interval',
        'data': {
          'e': 'kline',
          'E': 1796259600000,
          's': 'BTCUSDT',
          'k': {
            't': 1796258700000,
            'T': 1796259599999,
            's': 'BTCUSDT',
            'i': interval,
            'o': '42000.00',
            'h': high,
            'l': low,
            'c': close,
            'v': '12.345',
            'x': closed,
          },
        },
      };
    }

    test('parses a live candle and preserves all source timestamps', () {
      final candle = Candle.fromBinanceEnvelope(
        sample(),
        receivedAt: receivedAt,
        processedAt: processedAt,
        sourceClockOffsetMs: 120,
        instrumentId: 'crypto.spot.binance.BTC.USDT',
        transport: MarketDataTransport.webSocket,
        sourceId: 'binance_public',
      );

      expect(candle.symbol, 'BTCUSDT');
      expect(candle.interval, MarketInterval.fifteenMinutes);
      expect(candle.open, 42000.00);
      expect(candle.close, 42001.50);
      expect(candle.volume, 12.345);
      expect(candle.isClosed, isFalse);
      expect(candle.receivedAtMs, receivedAt.millisecondsSinceEpoch);
      expect(candle.processedAtMs, processedAt.millisecondsSinceEpoch);
      expect(candle.sourceClockOffsetMs, 120);
      expect(candle.sourceId, 'binance_public');
      expect(candle.instrumentId, 'crypto.spot.binance.BTC.USDT');
      expect(candle.transport, MarketDataTransport.webSocket);
    });

    test('accepts a closed candle', () {
      final candle = Candle.fromBinanceEnvelope(
        sample(closed: true),
        receivedAt: receivedAt,
        processedAt: processedAt,
      );

      expect(candle.isClosed, isTrue);
      expect(
        candle.closeTimeUtc,
        DateTime.fromMillisecondsSinceEpoch(1796259599999, isUtc: true),
      );
    });

    test('rejects inconsistent OHLC data', () {
      expect(
        () => Candle.fromBinanceEnvelope(
          sample(high: '41999.00'),
          receivedAt: receivedAt,
          processedAt: processedAt,
        ),
        throwsFormatException,
      );
    });

    test('rejects unsupported interval payloads', () {
      expect(
        () => Candle.fromBinanceEnvelope(
          sample(interval: '1m'),
          receivedAt: receivedAt,
          processedAt: processedAt,
        ),
        throwsFormatException,
      );
    });

    test('normalizes legacy source suffixes when reading old backups', () {
      final legacyMap = Candle(
        symbol: 'BTCUSDT',
        interval: MarketInterval.fifteenMinutes,
        openTimeMs: 1796258700000,
        closeTimeMs: 1796259599999,
        open: 42000,
        high: 42100,
        low: 41900,
        close: 42001,
        volume: 12,
        isClosed: true,
        eventTimeMs: 1796259599999,
        receivedAtMs: 1796259600000,
        processedAtMs: 1796259600001,
        sourceClockOffsetMs: 0,
        sourceId: 'binance_public_ws',
      ).toDatabaseMap()
        ..remove('instrument_id')
        ..remove('transport');

      final restored = Candle.fromDatabaseMap(legacyMap);
      expect(restored.instrumentId, 'crypto.spot.binance.BTC.USDT');
      expect(restored.transport, MarketDataTransport.webSocket);
      expect(restored.sourceId, 'binance_spot_public');
    });

    test('round-trips a candle through its database map', () {
      final original = Candle.fromBinanceEnvelope(
        sample(closed: true),
        receivedAt: receivedAt,
        processedAt: processedAt,
        sourceClockOffsetMs: -250,
      );

      final restored = Candle.fromDatabaseMap(original.toDatabaseMap());

      expect(restored.symbol, original.symbol);
      expect(restored.interval, original.interval);
      expect(restored.openTimeMs, original.openTimeMs);
      expect(restored.closeTimeMs, original.closeTimeMs);
      expect(restored.close, original.close);
      expect(restored.isClosed, original.isClosed);
      expect(restored.eventTimeMs, original.eventTimeMs);
      expect(restored.sourceClockOffsetMs, -250);
      expect(restored.instrumentId, original.instrumentId);
      expect(restored.transport, original.transport);
      expect(restored.sourceId, original.sourceId);
    });
  });

  group('Candle.fromBinanceRestRow', () {
    const openTime = 1796258700000;
    const closeTime = 1796259599999;

    final closedRow = <dynamic>[
      openTime,
      '42000.00',
      '42100.00',
      '41900.00',
      '42001.50',
      '12.345',
      closeTime,
      '518000.00',
      250,
      '6.1',
      '256000.00',
      '0',
    ];

    test('marks historical candle closed relative to estimated source time', () {
      final candle = Candle.fromBinanceRestRow(
        closedRow,
        symbol: 'BTCUSDT',
        interval: MarketInterval.fifteenMinutes,
        receivedAt: DateTime.fromMillisecondsSinceEpoch(
          closeTime + 5000,
          isUtc: true,
        ),
        sourceClockOffsetMs: 0,
      );

      expect(candle.isClosed, isTrue);
      expect(candle.sourceId, 'binance_spot_public');
      expect(candle.transport, MarketDataTransport.rest);
      expect(candle.close, 42001.50);
    });

    test('does not mark the currently forming candle closed', () {
      final candle = Candle.fromBinanceRestRow(
        closedRow,
        symbol: 'BTCUSDT',
        interval: MarketInterval.fifteenMinutes,
        receivedAt: DateTime.fromMillisecondsSinceEpoch(
          closeTime - 1000,
          isUtc: true,
        ),
      );

      expect(candle.isClosed, isFalse);
    });

    test('rejects incomplete REST rows', () {
      expect(
        () => Candle.fromBinanceRestRow(
          [openTime, '42000'],
          symbol: 'BTCUSDT',
          interval: MarketInterval.fifteenMinutes,
        ),
        throwsFormatException,
      );
    });
  });
}
