import 'market_interval.dart';

/// A read-only snapshot of the local SQLite candle archive.
class CandleStorageSnapshot {
  const CandleStorageSnapshot({
    required this.databaseFileBytes,
    required this.databasePageSizeBytes,
    required this.databasePageCount,
    required this.reusablePageCount,
    required this.totalCandleCount,
    required this.candleCountsByInterval,
  });

  /// Actual main database file size when available.
  final int databaseFileBytes;

  /// SQLite page size and page counts, useful for tracking file growth.
  final int databasePageSizeBytes;
  final int databasePageCount;

  /// Pages SQLite currently marks as reusable inside the database file.
  final int reusablePageCount;

  final int totalCandleCount;
  final Map<MarketInterval, int> candleCountsByInterval;

  int get allocatedPageBytes => databasePageSizeBytes * databasePageCount;

  int get reusablePageBytes => databasePageSizeBytes * reusablePageCount;

  int get activePageBytes => allocatedPageBytes - reusablePageBytes;
}
