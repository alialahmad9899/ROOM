import 'market_interval.dart';

class HistoricalArchiveBackfillResult {
  const HistoricalArchiveBackfillResult({
    required this.interval,
    required this.pagesDownloaded,
    required this.candlesDownloaded,
    required this.earliestOpenTimeMs,
    required this.reachedBeginning,
    required this.stoppedForStorage,
  });

  final MarketInterval interval;
  final int pagesDownloaded;
  final int candlesDownloaded;
  final int earliestOpenTimeMs;
  final bool reachedBeginning;
  final bool stoppedForStorage;
}

/// Optional, bounded backward-archive capability for market-data sources.
abstract interface class HistoricalArchiveSource {
  Future<HistoricalArchiveBackfillResult> fetchOlderCandles({
    required MarketInterval interval,
    required int beforeOpenTimeMs,
    int pageSize = 1000,
    int maxPages = 10,
  });
}
