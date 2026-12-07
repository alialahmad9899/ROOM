class LocalBackupImportReport {
  const LocalBackupImportReport({
    required this.symbol,
    required this.candleRecords,
    required this.cursorRecords,
    this.candidateRecords = 0,
    this.candidateEventRecords = 0,
  });

  final String symbol;
  final int candleRecords;
  final int cursorRecords;
  final int candidateRecords;
  final int candidateEventRecords;
}
