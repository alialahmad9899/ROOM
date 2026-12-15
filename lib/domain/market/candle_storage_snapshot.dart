import 'market_interval.dart';

/// A read-only snapshot of the local SQLite candle archive.
class CandleStorageSnapshot {
  const CandleStorageSnapshot({
    required this.databaseFileBytes,
    this.databaseWalFileBytes = 0,
    this.databaseShmFileBytes = 0,
    this.databaseJournalFileBytes = 0,
    required this.databasePageSizeBytes,
    required this.databasePageCount,
    required this.reusablePageCount,
    required this.totalCandleCount,
    required this.candleCountsByInterval,
  });

  /// Actual main database file size when available.
  final int databaseFileBytes;

  /// SQLite write-ahead log sidecar size, when present.
  final int databaseWalFileBytes;

  /// SQLite shared-memory sidecar size, when present.
  final int databaseShmFileBytes;

  /// SQLite rollback-journal sidecar size, when present.
  final int databaseJournalFileBytes;

  /// SQLite page size and page counts, useful for tracking file growth.
  final int databasePageSizeBytes;
  final int databasePageCount;

  /// Pages SQLite currently marks as reusable inside the database file.
  final int reusablePageCount;

  final int totalCandleCount;
  final Map<MarketInterval, int> candleCountsByInterval;

  int get allocatedPageBytes => databasePageSizeBytes * databasePageCount;

  /// Current bytes occupied by the main database and SQLite sidecar files.
  int get physicalFileBytes =>
      databaseFileBytes +
      databaseWalFileBytes +
      databaseShmFileBytes +
      databaseJournalFileBytes;

  /// A conservative basis for temporary backup preflight.
  ///
  /// The logical page allocation can be larger than the main database file
  /// while pages are still represented in a journal/WAL sidecar.
  int get conservativeDatabaseFootprintBytes =>
      physicalFileBytes > allocatedPageBytes
          ? physicalFileBytes
          : allocatedPageBytes;

  /// Conservative free-space requirement for streaming a local backup.
  int get estimatedBackupWorkingBytes =>
      (conservativeDatabaseFootprintBytes * 4) + (8 * 1024 * 1024);

  int get reusablePageBytes => databasePageSizeBytes * reusablePageCount;

  int get activePageBytes => allocatedPageBytes - reusablePageBytes;
}
