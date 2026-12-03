import 'market_catalog.dart';
import 'market_feed_event.dart';

abstract interface class MarketDataSource {
  MarketInstrument get instrument;

  MarketSourceDescriptor get descriptor;

  Stream<MarketFeedEvent> get events;

  Future<void> start();

  Future<void> stop();

  Future<void> dispose();
}
