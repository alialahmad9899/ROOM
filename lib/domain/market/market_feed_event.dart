import 'candle.dart';
import 'candle_integrity_report.dart';

enum MarketConnectionStatus {
  disconnected,
  connecting,
  connected,
  reconnecting,
}

sealed class MarketFeedEvent {
  const MarketFeedEvent();
}

class MarketStatusEvent extends MarketFeedEvent {
  const MarketStatusEvent(this.status, {this.detail});

  final MarketConnectionStatus status;
  final String? detail;
}

class MarketCandleEvent extends MarketFeedEvent {
  const MarketCandleEvent(this.candle);

  final Candle candle;
}

class MarketCandlesEvent extends MarketFeedEvent {
  MarketCandlesEvent(Iterable<Candle> candles)
      : candles = List<Candle>.unmodifiable(candles);

  final List<Candle> candles;
}

class MarketDataQualityEvent extends MarketFeedEvent {
  const MarketDataQualityEvent(this.report);

  final CandleIntegrityReport report;
}
