import 'candle.dart';
import 'candle_integrity_report.dart';
import 'market_interval.dart';

enum MarketDataReadinessState {
  ready,
  clockUnsynchronized,
  noData,
  insufficientHistory,
  integrityFailure,
  sourceMismatch,
  futureDated,
  stale,
}

class MarketDataReadinessResult {
  const MarketDataReadinessResult({
    required this.state,
    required this.reason,
    required this.closedCandleCount,
    this.latestClosedCandleCloseTimeMs,
    this.dataAge,
  });

  final MarketDataReadinessState state;
  final String reason;
  final int closedCandleCount;
  final int? latestClosedCandleCloseTimeMs;
  final Duration? dataAge;

  bool get isReady => state == MarketDataReadinessState.ready;
}

/// Explicit per-interval safety thresholds for analysis input.
///
/// This policy does not create a signal. It only confirms whether a specific
/// instrument/interval has sufficiently recent, closed and integrity-checked
/// data for a downstream analysis engine.
class MarketDataReadinessPolicy {
  MarketDataReadinessPolicy({
    required Map<MarketInterval, Duration> maxClosedCandleAge,
    required Map<MarketInterval, int> minimumClosedCandles,
  })  : maxClosedCandleAge = Map.unmodifiable(maxClosedCandleAge),
        minimumClosedCandles = Map.unmodifiable(minimumClosedCandles) {
    for (final interval in MarketInterval.values) {
      final maxAge = this.maxClosedCandleAge[interval];
      final minCount = this.minimumClosedCandles[interval];
      if (maxAge == null || maxAge.inMilliseconds <= 0) {
        throw ArgumentError(
          'A positive maximum closed-candle age is required for ${interval.exchangeCode}.',
        );
      }
      if (minCount == null || minCount < 1) {
        throw ArgumentError(
          'At least one required closed candle must be configured for ${interval.exchangeCode}.',
        );
      }
    }
    if (this.maxClosedCandleAge.length != MarketInterval.values.length ||
        this.minimumClosedCandles.length != MarketInterval.values.length) {
      throw ArgumentError(
        'Readiness thresholds must be configured for supported intervals only.',
      );
    }
  }

  final Map<MarketInterval, Duration> maxClosedCandleAge;
  final Map<MarketInterval, int> minimumClosedCandles;

  MarketDataReadinessResult evaluate({
    required String instrumentId,
    required String sourceId,
    required MarketInterval interval,
    required Iterable<Candle> candles,
    required DateTime nowUtc,
    required bool clockSynchronized,
    required CandleIntegrityReport integrityReport,
  }) {
    if (instrumentId.trim().isEmpty) {
      throw ArgumentError.value(instrumentId, 'instrumentId');
    }
    if (sourceId.trim().isEmpty) {
      throw ArgumentError.value(sourceId, 'sourceId');
    }
    if (!nowUtc.isUtc) {
      throw ArgumentError.value(nowUtc, 'nowUtc', 'Must be a UTC timestamp.');
    }

    final instrumentIntervalCandles = candles
        .where(
          (candle) =>
              candle.instrumentId == instrumentId &&
              candle.interval == interval,
        )
        .toList(growable: false);
    final matching = instrumentIntervalCandles
        .where((candle) => candle.sourceId == sourceId)
        .toList(growable: false);

    final closed = matching.where((candle) => candle.isClosed).toList()
      ..sort((left, right) {
        final openTime = left.openTimeMs.compareTo(right.openTimeMs);
        if (openTime != 0) return openTime;
        return left.eventTimeMs.compareTo(right.eventTimeMs);
      });

    if (!clockSynchronized) {
      return MarketDataReadinessResult(
        state: MarketDataReadinessState.clockUnsynchronized,
        reason: 'ساعة مصدر البيانات غير متزامنة؛ لا يمكن اعتماد توقيت الشموع.',
        closedCandleCount: closed.length,
      );
    }

    if (instrumentIntervalCandles.isEmpty) {
      return const MarketDataReadinessResult(
        state: MarketDataReadinessState.noData,
        reason: 'لا توجد بيانات لهذا الأصل والفاصل الزمني.',
        closedCandleCount: 0,
      );
    }

    if (matching.length != instrumentIntervalCandles.length) {
      return MarketDataReadinessResult(
        state: MarketDataReadinessState.sourceMismatch,
        reason: 'البيانات تحتوي على أكثر من مصدر لهذا الأصل والفاصل؛ يجب فصل المصادر قبل التحليل.',
        closedCandleCount: closed.length,
      );
    }

    final requiredCount = minimumClosedCandles[interval]!;
    if (closed.length < requiredCount) {
      return MarketDataReadinessResult(
        state: MarketDataReadinessState.insufficientHistory,
        reason:
            'عدد الشموع المغلقة غير كافٍ: المطلوب $requiredCount والمتوفر ${closed.length}.',
        closedCandleCount: closed.length,
      );
    }

    if (integrityReport.checkedCandles != matching.length ||
        !integrityReport.isClean) {
      return MarketDataReadinessResult(
        state: MarketDataReadinessState.integrityFailure,
        reason: 'فحص سلامة البيانات غير مكتمل أو يحتوي على مشكلات.',
        closedCandleCount: closed.length,
      );
    }

    final latest = closed.last;
    final nowMs = nowUtc.millisecondsSinceEpoch;
    if (latest.closeTimeMs > nowMs) {
      return MarketDataReadinessResult(
        state: MarketDataReadinessState.futureDated,
        reason: 'وقت إغلاق آخر شمعة يقع في المستقبل مقارنة بساعة التقييم.',
        closedCandleCount: closed.length,
        latestClosedCandleCloseTimeMs: latest.closeTimeMs,
      );
    }

    final dataAge = Duration(milliseconds: nowMs - latest.closeTimeMs);
    final maxAge = maxClosedCandleAge[interval]!;
    if (dataAge > maxAge) {
      return MarketDataReadinessResult(
        state: MarketDataReadinessState.stale,
        reason:
            'آخر شمعة مغلقة قديمة: عمرها ${dataAge.inSeconds} ثانية والحد المسموح ${maxAge.inSeconds} ثانية.',
        closedCandleCount: closed.length,
        latestClosedCandleCloseTimeMs: latest.closeTimeMs,
        dataAge: dataAge,
      );
    }

    return MarketDataReadinessResult(
      state: MarketDataReadinessState.ready,
      reason: 'البيانات المغلقة حديثة وسليمة وجاهزة للتحليل.',
      closedCandleCount: closed.length,
      latestClosedCandleCloseTimeMs: latest.closeTimeMs,
      dataAge: dataAge,
    );
  }
}
