import 'market_feed_event.dart';

abstract interface class MarketDataSource {
  Stream<MarketFeedEvent> get events;

  Future<void> start();

  Future<void> stop();

  Future<void> dispose();
}
