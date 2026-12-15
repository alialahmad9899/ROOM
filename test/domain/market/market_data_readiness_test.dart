import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/domain/market/candle.dart';
import 'package:orbit_ai/domain/market/candle_integrity_report.dart';
import 'package:orbit_ai/domain/market/market_data_readiness.dart';
import 'package:orbit_ai/domain/market/market_interval.dart';

void main() {
  const instrumentId = 'crypto.spot.binance.BTC.USDT';
  const sourceId = 'binance_spot_public';
  final now = DateTime.utc(2026, 12, 3, 12);
  final policy = MarketDataReadinessPolicy(
    maxClosedCandleAge: {
      for (final interval in MarketInterval.values)
        interval: const Duration(minutes: 30),
    },
    minimumClosedCandles: {
      for (final interval in MarketInterval.values) interval: 3,
    },
  );

  List<Candle> history({
    MarketInterval interval = MarketInterval.fifteenMinutes,
    int count = 3,
    Duration age = const Duration(seconds: 20),
    bool includeOpenCandle = false,
    String targetInstrumentId = instrumentId,
    String targetSourceId = sourceId,
  }) {
    final intervalMs = interval.duration.inMilliseconds;
    final latestClose = now.millisecondsSinceEpoch - age.inMilliseconds;
    final latestOpen = latestClose - intervalMs + 1;
    final values = <Candle>[
      for (var index = count - 1; index >= 0; index--)
        Candle(
          symbol: 'BTCUSDT',
          instrumentId: targetInstrumentId,
          interval: interval,
          openTimeMs: latestOpen - index * intervalMs,
          closeTimeMs: latestOpen - index * intervalMs + intervalMs - 1,
          open: 100,
          high: 102,
          low: 99,
          close: 101,
          volume: 12,
          isClosed: true,
          eventTimeMs: latestOpen - index * intervalMs + intervalMs - 1,
          receivedAtMs: now.millisecondsSinceEpoch,
          processedAtMs: now.millisecondsSinceEpoch + 1,
          sourceClockOffsetMs: 0,
          sourceId: targetSourceId,
        ),
    ];
    if (includeOpenCandle) {
      values.add(
        Candle(
          symbol: 'BTCUSDT',
          instrumentId: targetInstrumentId,
          interval: interval,
          openTimeMs: latestOpen + intervalMs,
          closeTimeMs: latestOpen + intervalMs * 2 - 1,
          open: 101,
          high: 103,
          low: 100,
          close: 102,
          volume: 5,
          isClosed: false,
          eventTimeMs: now.millisecondsSinceEpoch,
          receivedAtMs: now.millisecondsSinceEpoch,
          processedAtMs: now.millisecondsSinceEpoch + 1,
          sourceClockOffsetMs: 0,
          sourceId: targetSourceId,
        ),
      );
    }
    return values;
  }

  CandleIntegrityReport reportFor(List<Candle> candles) =>
      CandleIntegrityReport(
        checkedCandles: candles.length,
        issues: const [],
      );

  test('accepts enough recent closed candles and ignores the open candle', () {
    final candles = history(includeOpenCandle: true);
    final result = policy.evaluate(
      instrumentId: instrumentId,
      sourceId: sourceId,
      interval: MarketInterval.fifteenMinutes,
      candles: candles,
      nowUtc: now,
      clockSynchronized: true,
      integrityReport: reportFor(candles),
    );

    expect(result.isReady, isTrue);
    expect(result.state, MarketDataReadinessState.ready);
    expect(result.closedCandleCount, 3);
    expect(result.dataAge, const Duration(seconds: 20));
  });

  test('blocks when source clock has not been synchronized', () {
    final candles = history();
    final result = policy.evaluate(
      instrumentId: instrumentId,
      sourceId: sourceId,
      interval: MarketInterval.fifteenMinutes,
      candles: candles,
      nowUtc: now,
      clockSynchronized: false,
      integrityReport: reportFor(candles),
    );

    expect(result.state, MarketDataReadinessState.clockUnsynchronized);
    expect(result.isReady, isFalse);
  });

  test('blocks when no candles exist for the selected instrument', () {
    final result = policy.evaluate(
      instrumentId: instrumentId,
      sourceId: sourceId,
      interval: MarketInterval.fifteenMinutes,
      candles: const [],
      nowUtc: now,
      clockSynchronized: true,
      integrityReport: const CandleIntegrityReport(
        checkedCandles: 0,
        issues: [],
      ),
    );

    expect(result.state, MarketDataReadinessState.noData);
  });

  test('does not use candles belonging to another instrument', () {
    final candles = history(targetInstrumentId: 'crypto.other.BTC.USDT');
    final result = policy.evaluate(
      instrumentId: instrumentId,
      sourceId: sourceId,
      interval: MarketInterval.fifteenMinutes,
      candles: candles,
      nowUtc: now,
      clockSynchronized: true,
      integrityReport: reportFor(candles),
    );

    expect(result.state, MarketDataReadinessState.noData);
  });

  test('rejects candles from a different provider for the selected instrument', () {
    final candles = history(targetSourceId: 'alternate_public');
    final result = policy.evaluate(
      instrumentId: instrumentId,
      sourceId: sourceId,
      interval: MarketInterval.fifteenMinutes,
      candles: candles,
      nowUtc: now,
      clockSynchronized: true,
      integrityReport: reportFor(candles),
    );

    expect(result.state, MarketDataReadinessState.sourceMismatch);
    expect(result.isReady, isFalse);
  });

  test('rejects inputs that mix the selected provider with another provider', () {
    final candles = [
      ...history(),
      ...history(targetSourceId: 'alternate_public'),
    ];
    final result = policy.evaluate(
      instrumentId: instrumentId,
      sourceId: sourceId,
      interval: MarketInterval.fifteenMinutes,
      candles: candles,
      nowUtc: now,
      clockSynchronized: true,
      integrityReport: reportFor(candles),
    );

    expect(result.state, MarketDataReadinessState.sourceMismatch);
  });

  test('blocks when the number of closed candles is insufficient', () {
    final candles = history(count: 2);
    final result = policy.evaluate(
      instrumentId: instrumentId,
      sourceId: sourceId,
      interval: MarketInterval.fifteenMinutes,
      candles: candles,
      nowUtc: now,
      clockSynchronized: true,
      integrityReport: reportFor(candles),
    );

    expect(result.state, MarketDataReadinessState.insufficientHistory);
    expect(result.closedCandleCount, 2);
  });

  test('blocks when integrity report has issues', () {
    final candles = history();
    final result = policy.evaluate(
      instrumentId: instrumentId,
      sourceId: sourceId,
      interval: MarketInterval.fifteenMinutes,
      candles: candles,
      nowUtc: now,
      clockSynchronized: true,
      integrityReport: const CandleIntegrityReport(
        checkedCandles: 3,
        issues: [
          CandleIntegrityIssue(
            type: CandleIntegrityIssueType.gap,
            symbol: 'BTCUSDT',
            interval: MarketInterval.fifteenMinutes,
            detail: 'missing candle',
            missingCandles: 1,
          ),
        ],
      ),
    );

    expect(result.state, MarketDataReadinessState.integrityFailure);
  });

  test('blocks when integrity report does not cover all supplied candles', () {
    final candles = history(includeOpenCandle: true);
    final result = policy.evaluate(
      instrumentId: instrumentId,
      sourceId: sourceId,
      interval: MarketInterval.fifteenMinutes,
      candles: candles,
      nowUtc: now,
      clockSynchronized: true,
      integrityReport: const CandleIntegrityReport(
        checkedCandles: 3,
        issues: [],
      ),
    );

    expect(result.state, MarketDataReadinessState.integrityFailure);
  });

  test('blocks when the latest closed candle is older than configured age', () {
    final candles = history(age: const Duration(minutes: 31));
    final result = policy.evaluate(
      instrumentId: instrumentId,
      sourceId: sourceId,
      interval: MarketInterval.fifteenMinutes,
      candles: candles,
      nowUtc: now,
      clockSynchronized: true,
      integrityReport: reportFor(candles),
    );

    expect(result.state, MarketDataReadinessState.stale);
    expect(result.dataAge, const Duration(minutes: 31));
  });

  test('blocks timestamps that are ahead of the evaluation clock', () {
    final candles = history(age: const Duration(seconds: -1));
    final result = policy.evaluate(
      instrumentId: instrumentId,
      sourceId: sourceId,
      interval: MarketInterval.fifteenMinutes,
      candles: candles,
      nowUtc: now,
      clockSynchronized: true,
      integrityReport: reportFor(candles),
    );

    expect(result.state, MarketDataReadinessState.futureDated);
  });

  test('requires explicit thresholds for every supported interval', () {
    expect(
      () => MarketDataReadinessPolicy(
        maxClosedCandleAge: {
          MarketInterval.fifteenMinutes: const Duration(minutes: 30),
        },
        minimumClosedCandles: {
          MarketInterval.fifteenMinutes: 3,
        },
      ),
      throwsArgumentError,
    );
  });

  test('rejects local-time evaluation instead of UTC', () {
    final candles = history();
    expect(
      () => policy.evaluate(
        instrumentId: instrumentId,
        sourceId: sourceId,
        interval: MarketInterval.fifteenMinutes,
        candles: candles,
        nowUtc: now.toLocal(),
        clockSynchronized: true,
        integrityReport: reportFor(candles),
      ),
      throwsArgumentError,
    );
  });
}
