import 'market_catalog.dart';
import 'market_quote.dart';

/// Read-only market quote stream contract. It has no trading/order actions.
abstract interface class MarketQuoteSource {
  String get sourceId;

  Future<MarketQuote> loadQuote(MarketInstrument instrument);

  Future<List<MarketQuote>> loadQuotes(Iterable<MarketInstrument> instruments);

  /// Loads a bounded batch of quotes in one provider request when supported.
  Future<List<MarketQuote>> loadQuotes(Iterable<MarketInstrument> instruments);

  Stream<MarketQuote> watchQuotes(Iterable<MarketInstrument> instruments);

  Future<void> dispose();
}
