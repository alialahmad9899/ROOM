import 'market_catalog.dart';

/// One timestamped bid/ask observation from a named market-data provider.
///
/// Quotes are deliberately separate from OHLC candles: a quote cannot be
/// treated as a candle close or used to synthesize historical bars.
class MarketQuote {
  const MarketQuote({
    required this.instrumentId,
    required this.symbol,
    required this.sourceId,
    required this.bid,
    required this.ask,
    required this.asOfUtc,
    required this.receivedAtUtc,
  });

  final String instrumentId;
  final String symbol;
  final String sourceId;
  final double bid;
  final double ask;
  final DateTime asOfUtc;
  final DateTime receivedAtUtc;

  double get spread => ask - bid;
  double get mid => (ask + bid) / 2;

  Duration ageAt(DateTime nowUtc) {
    if (!nowUtc.isUtc) {
      throw ArgumentError.value(nowUtc, 'nowUtc', 'Must be UTC.');
    }
    return nowUtc.difference(asOfUtc);
  }

  void validateAgainst(MarketInstrument instrument) {
    if (instrumentId != instrument.id || symbol != instrument.symbol) {
      throw const FormatException(
        'Quote instrument identity does not match the selected market.',
      );
    }
    if (sourceId.trim().isEmpty ||
        !bid.isFinite ||
        !ask.isFinite ||
        bid <= 0 ||
        ask < bid) {
      throw const FormatException('Quote bid/ask values are invalid.');
    }
    if (!asOfUtc.isUtc || !receivedAtUtc.isUtc) {
      throw const FormatException('Quote timestamps must be UTC.');
    }
    if (asOfUtc.isAfter(receivedAtUtc)) {
      throw const FormatException(
        'Quote source time cannot be later than application receipt time.',
      );
    }
  }
}
