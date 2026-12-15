import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/domain/market/market_catalog.dart';
import 'package:orbit_ai/domain/market/market_quote.dart';

void main() {
  test('validates a quote against its instrument and keeps bid/ask separate', () {
    final quote = MarketQuote(
      instrumentId: 'metal.cfd.gcc_brokers.XAU.USD',
      symbol: 'XAUUSD',
      sourceId: 'gcc_brokers_public_quotes',
      bid: 3662.60,
      ask: 3662.98,
      asOfUtc: DateTime.utc(2026, 12, 15, 10),
      receivedAtUtc: DateTime.utc(2026, 12, 15, 10, 0, 1),
      isLive: true,
    );

    quote.validateAgainst(MarketCatalog.gccGoldXauUsd);
    expect(quote.spread, closeTo(0.38, 1e-10));
    expect(quote.mid, closeTo(3662.79, 1e-10));
    expect(quote.isLive, isTrue);
    expect(
      quote.ageAt(DateTime.utc(2026, 12, 15, 10, 0, 2)),
      const Duration(seconds: 2),
    );
  });

  test('rejects a quote whose ticker or instrument identity is mismatched', () {
    final quote = MarketQuote(
      instrumentId: 'metal.cfd.gcc_brokers.XAG.USD',
      symbol: 'XAUUSD',
      sourceId: 'gcc_brokers_public_quotes',
      bid: 30,
      ask: 30.1,
      asOfUtc: DateTime.utc(2026, 12, 15, 10),
      receivedAtUtc: DateTime.utc(2026, 12, 15, 10),
    );
    expect(
      () => quote.validateAgainst(MarketCatalog.gccGoldXauUsd),
      throwsFormatException,
    );
  });

  test('rejects crossed or future-dated quotes', () {
    final crossed = MarketQuote(
      instrumentId: 'metal.cfd.gcc_brokers.XAU.USD',
      symbol: 'XAUUSD',
      sourceId: 'gcc_brokers_public_quotes',
      bid: 3663,
      ask: 3662,
      asOfUtc: DateTime.utc(2026, 12, 15, 10),
      receivedAtUtc: DateTime.utc(2026, 12, 15, 10),
    );
    expect(
      () => crossed.validateAgainst(MarketCatalog.gccGoldXauUsd),
      throwsFormatException,
    );

    final future = MarketQuote(
      instrumentId: 'metal.cfd.gcc_brokers.XAU.USD',
      symbol: 'XAUUSD',
      sourceId: 'gcc_brokers_public_quotes',
      bid: 3662,
      ask: 3663,
      asOfUtc: DateTime.utc(2026, 12, 15, 10, 0, 2),
      receivedAtUtc: DateTime.utc(2026, 12, 15, 10),
    );
    expect(
      () => future.validateAgainst(MarketCatalog.gccGoldXauUsd),
      throwsFormatException,
    );
  });
}
