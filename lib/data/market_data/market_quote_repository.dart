import '../../domain/market/market_catalog.dart';
import '../../domain/market/market_quote.dart';
import '../../domain/market/market_quote_source.dart';
import '../local/sqlite_candle_store.dart';

/// Validates broker snapshots and persists them separately from OHLC candles.
class MarketQuoteRepository {
  MarketQuoteRepository({
    required this.store,
    required this.source,
    MarketCatalog? catalog,
  }) : catalog = catalog ?? MarketCatalog.initial;

  final SqliteCandleStore store;
  final MarketQuoteSource source;
  final MarketCatalog catalog;

  Future<List<MarketQuote>> refresh(
    Iterable<MarketInstrument> instruments,
  ) async {
    final selected = instruments.toList(growable: false);
    if (selected.isEmpty) return const [];
    final quotes = await source.loadQuotes(selected);
    final requested = {for (final item in selected) item.id: item};
    for (final quote in quotes) {
      final instrument = requested[quote.instrumentId];
      if (instrument == null) {
        throw StateError('Quote source returned an unrequested instrument.');
      }
      quote.validateAgainst(instrument);
      await store.saveLatestQuote(instrument: instrument, quote: quote);
    }
    return List.unmodifiable(quotes);
  }

  Future<List<MarketQuote>> loadLatest(
    Iterable<MarketInstrument> instruments,
  ) async {
    final selected = instruments.toList(growable: false);
    final result = <MarketQuote>[];
    for (final instrument in selected) {
      final quote = await store.latestQuote(
        instrument: instrument,
        sourceId: source.sourceId,
      );
      if (quote != null) result.add(quote);
    }
    return List.unmodifiable(result);
  }

  Stream<MarketQuote> watch(Iterable<MarketInstrument> instruments) {
    final selected = {for (final item in instruments) item.id: item};
    return source.watchQuotes(selected.values).asyncMap((quote) async {
      final instrument = selected[quote.instrumentId];
      if (instrument == null) {
        throw StateError('Quote source emitted an unrequested instrument.');
      }
      quote.validateAgainst(instrument);
      await store.saveLatestQuote(instrument: instrument, quote: quote);
      return quote;
    });
  }

  Future<void> dispose() => source.dispose();
}
