import 'market_interval.dart';

enum CandleIntegrityIssueType {
  gap,
  duplicate,
  outOfOrder,
  staleLiveEvent,
  invalid,
}

class CandleIntegrityIssue {
  const CandleIntegrityIssue({
    required this.type,
    required this.symbol,
    required this.interval,
    required this.detail,
    this.openTimeMs,
    this.relatedOpenTimeMs,
    this.missingCandles,
  });

  final CandleIntegrityIssueType type;
  final String symbol;
  final MarketInterval interval;
  final String detail;
  final int? openTimeMs;
  final int? relatedOpenTimeMs;
  final int? missingCandles;
}

class CandleIntegrityReport {
  const CandleIntegrityReport({
    required this.checkedCandles,
    required this.issues,
  });

  final int checkedCandles;
  final List<CandleIntegrityIssue> issues;

  bool get isClean => issues.isEmpty;

  int count(CandleIntegrityIssueType type) =>
      issues.where((issue) => issue.type == type).length;

  int get gapCount => count(CandleIntegrityIssueType.gap);
  int get duplicateCount => count(CandleIntegrityIssueType.duplicate);
  int get outOfOrderCount =>
      count(CandleIntegrityIssueType.outOfOrder);
  int get staleLiveEventCount =>
      count(CandleIntegrityIssueType.staleLiveEvent);
  int get invalidCount => count(CandleIntegrityIssueType.invalid);

  String get summary {
    if (isClean) {
      return 'سلامة البيانات: تم فحص $checkedCandles شمعة دون اكتشاف مشكلة.';
    }

    final parts = <String>[];
    if (gapCount > 0) parts.add('فجوات: $gapCount');
    if (duplicateCount > 0) parts.add('تكرار: $duplicateCount');
    if (outOfOrderCount > 0) parts.add('ترتيب غير صحيح: $outOfOrderCount');
    if (staleLiveEventCount > 0) {
      parts.add('تحديثات حية متأخرة: $staleLiveEventCount');
    }
    if (invalidCount > 0) parts.add('شموع غير صالحة: $invalidCount');

    return 'تحذير جودة البيانات — ${parts.join(' • ')}';
  }
}
