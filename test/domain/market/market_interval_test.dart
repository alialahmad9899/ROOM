import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/domain/market/market_interval.dart';

void main() {
  group('MarketInterval', () {
    test('maps all supported exchange interval codes', () {
      expect(
        MarketInterval.fromExchangeCode('15m'),
        MarketInterval.fifteenMinutes,
      );
      expect(
        MarketInterval.fromExchangeCode('1h'),
        MarketInterval.oneHour,
      );
      expect(
        MarketInterval.fromExchangeCode('4h'),
        MarketInterval.fourHours,
      );
      expect(
        MarketInterval.fromExchangeCode('1d'),
        MarketInterval.oneDay,
      );
    });

    test('rejects unsupported intervals', () {
      expect(
        () => MarketInterval.fromExchangeCode('1m'),
        throwsFormatException,
      );
    });
  });
}
