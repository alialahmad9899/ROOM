import 'market_catalog.dart';
import 'market_feed_event.dart';

abstract interface class MarketDataSource {
  MarketInstrument get instrument;

  MarketSourceDescriptor get descriptor;

  /// True only after a successful source-server time synchronization.
  bool get isServerClockSynchronized;

  /// Null when the current source-clock offset is not trustworthy.
  int? get serverClockOffsetMs;

  Stream<MarketFeedEvent> get events;

  Future<void> start();

  Future<void> stop();

  Future<void> dispose();
}
