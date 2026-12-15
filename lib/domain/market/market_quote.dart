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
    this.isLive = false,
  });

  final String instrumentId;
  final String symbol;
  final String sourceId;
  final double bid;
  final double ask;
  final DateTime asOfUtc;
  final DateTime receivedAtUtc;
  final bool isLive;

  double get spread => ask - bid;
  double get mid => (ask + bid) / 2;

  Duration ageAt(DateTime nowUtc) {
    if (!nowUtc.isUtc) {
      throw ArgumentError.value(nowUtc, 'nowUtc', 'Must be UTC.');
    }
    return nowUtc.difference(asOfUtc);
  }

  factory MarketQuote.fromDatabase(Map<String, Object?> row) {
    return MarketQuote(
      instrumentId: row['instrument_id']! as String,
      symbol: row['symbol']! as String,
      sourceId: row['source_id']! as String,
      bid: (row['bid']! as num).toDouble(),
      ask: (row['ask']! as num).toDouble(),
      asOfUtc: DateTime.fromMillisecondsSinceEpoch(
        (row['as_of_ms']! as num).toInt(),
        isUtc: true,
      ),
      receivedAtUtc: DateTime.fromMillisecondsSinceEpoch(
        (row['received_at_ms']! as num).toInt(),
        isUtc: true,
      ),
      isLive: (row['is_live'] as num?)?.toInt() == 1,
    );
  }

  void validate() {
    if (instrumentId.trim().isEmpty ||
        symbol.trim().isEmpty ||
        sourceId.trim().isEmpty ||
        !bid.isFinite ||
        !ask.isFinite ||
        bid <= 0 ||
        ask < bid) {
      throw const FormatException('Quote identity or bid/ask values are invalid.');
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

  void validateAgainst(MarketInstrument instrument) {
    if (instrumentId != instrument.id || symbol != instrument.symbol) {
      throw const FormatException(
        'Quote instrument identity does not match the selected market.',
      );
    }
    validate();
  }
}
