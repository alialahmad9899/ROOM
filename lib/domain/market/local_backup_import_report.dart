class LocalBackupImportReport {
  const LocalBackupImportReport({
    required this.symbol,
    required this.candleRecords,
    required this.cursorRecords,
  });

  final String symbol;
  final int candleRecords;
  final int cursorRecords;
}
