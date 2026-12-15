import 'market_catalog.dart';
import 'market_quote.dart';

/// Read-only market quote stream contract. It has no trading/order actions.
abstract interface class MarketQuoteSource {
  String get sourceId;

  Future<MarketQuote> loadQuote(MarketInstrument instrument);

  Stream<MarketQuote> watchQuotes(Iterable<MarketInstrument> instruments);

  Future<void> dispose();
}
