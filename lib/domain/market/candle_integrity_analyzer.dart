import 'candle.dart';
import 'candle_integrity_report.dart';

class CandleIntegrityAnalyzer {
  const CandleIntegrityAnalyzer({
    this.maxLiveLatency = const Duration(seconds: 10),
  });

  final Duration maxLiveLatency;

  CandleIntegrityReport analyze(
    Iterable<Candle> input, {
    bool sourceClockSynchronized = true,
  }) {
    final candles = input.toList(growable: false);
    final issues = <CandleIntegrityIssue>[];
    final groups = <String, List<Candle>>{};

    for (final candle in candles) {
      try {
        candle.validate();
      } on FormatException catch (error) {
        issues.add(
          CandleIntegrityIssue(
            type: CandleIntegrityIssueType.invalid,
            symbol: candle.symbol,
            interval: candle.interval,
            openTimeMs: candle.openTimeMs,
            detail: 'بيانات الشمعة غير صالحة: ${error.message}',
          ),
        );
        continue;
      }

      final key = '${candle.instrumentId}|${candle.interval.exchangeCode}';
      groups.putIfAbsent(key, () => <Candle>[]).add(candle);

      if (sourceClockSynchronized &&
          _isLiveWebSocketEvent(candle) &&
          candle.estimatedLatencyMs > maxLiveLatency.inMilliseconds) {
        issues.add(
          CandleIntegrityIssue(
            type: CandleIntegrityIssueType.staleLiveEvent,
            symbol: candle.symbol,
            interval: candle.interval,
            openTimeMs: candle.openTimeMs,
            detail:
                'التأخير التقريبي ${candle.estimatedLatencyMs}ms يتجاوز الحد '
                '${maxLiveLatency.inMilliseconds}ms.',
          ),
        );
      }
    }

    for (final group in groups.values) {
      _analyzeSequence(group, issues);
    }

    return CandleIntegrityReport(
      checkedCandles: candles.length,
      issues: List<CandleIntegrityIssue>.unmodifiable(issues),
    );
  }

  void _analyzeSequence(
    List<Candle> candles,
    List<CandleIntegrityIssue> issues,
  ) {
    if (candles.length < 2) return;

    final seenEvents = <String>{};
    Candle? previous;

    for (final current in candles) {
      final eventKey = [
        current.instrumentId,
        current.interval.exchangeCode,
        current.openTimeMs,
        current.eventTimeMs,
      ].join('|');

      if (!seenEvents.add(eventKey)) {
        issues.add(
          CandleIntegrityIssue(
            type: CandleIntegrityIssueType.duplicate,
            symbol: current.symbol,
            interval: current.interval,
            openTimeMs: current.openTimeMs,
            detail: 'تكرر الحدث نفسه للشمعة.',
          ),
        );
        continue;
      }

      final prior = previous;
      if (prior == null) {
        previous = current;
        continue;
      }

      if (current.openTimeMs < prior.openTimeMs) {
        issues.add(
          CandleIntegrityIssue(
            type: CandleIntegrityIssueType.outOfOrder,
            symbol: current.symbol,
            interval: current.interval,
            openTimeMs: current.openTimeMs,
            relatedOpenTimeMs: prior.openTimeMs,
            detail: 'وصلت شمعة أقدم بعد شمعة أحدث.',
          ),
        );
        continue;
      }

      if (current.openTimeMs == prior.openTimeMs) {
        // Revisions to an open candle are expected. Only a regressing
        // event timestamp for that same candle is considered out of order.
        if (current.eventTimeMs < prior.eventTimeMs) {
          issues.add(
            CandleIntegrityIssue(
              type: CandleIntegrityIssueType.outOfOrder,
              symbol: current.symbol,
              interval: current.interval,
              openTimeMs: current.openTimeMs,
              relatedOpenTimeMs: prior.eventTimeMs,
              detail: 'وصل تحديث أقدم لنفس الشمعة بعد تحديث أحدث.',
            ),
          );
          continue;
        }

        previous = current;
        continue;
      }

      if (prior.isClosed && current.isClosed) {
        final intervalMs = prior.interval.duration.inMilliseconds;
        final difference = current.openTimeMs - prior.openTimeMs;

        if (difference > intervalMs) {
          final missing = (difference ~/ intervalMs) - 1;
          issues.add(
            CandleIntegrityIssue(
              type: CandleIntegrityIssueType.gap,
              symbol: current.symbol,
              interval: current.interval,
              openTimeMs: prior.openTimeMs,
              relatedOpenTimeMs: current.openTimeMs,
              missingCandles: missing > 0 ? missing : 1,
              detail: 'هناك شموع مغلقة مفقودة بين الحدثين.',
            ),
          );
        } else if (difference < intervalMs) {
          issues.add(
            CandleIntegrityIssue(
              type: CandleIntegrityIssueType.outOfOrder,
              symbol: current.symbol,
              interval: current.interval,
              openTimeMs: current.openTimeMs,
              relatedOpenTimeMs: prior.openTimeMs,
              detail: 'توقيت افتتاح الشموع لا يتوافق مع الفاصل المتوقع.',
            ),
          );
        }
      }

      previous = current;
    }
  }

  bool _isLiveWebSocketEvent(Candle candle) =>
      candle.transport == MarketDataTransport.webSocket;
}
