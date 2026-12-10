import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/data/local/sqlite_candle_store.dart';
import 'package:orbit_ai/data/local/strategy_candidate_lifecycle_service.dart';
import 'package:orbit_ai/domain/market/candle.dart';
import 'package:orbit_ai/domain/market/market_interval.dart';
import 'package:orbit_ai/domain/market/strategy_assessment.dart';
import 'package:orbit_ai/domain/market/strategy_candidate_record.dart';
import 'package:orbit_ai/domain/market/strategy_lifecycle_evaluator.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory temporaryDirectory;
  late String databasePath;
  late SqliteCandleStore store;
  late StrategyCandidateLifecycleService service;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'orbit_ai_candidate_lifecycle_service_test_',
    );
    databasePath = p.join(temporaryDirectory.path, 'orbit_ai.db');
    store = await SqliteCandleStore.open(
      factory: databaseFactoryFfi,
      databasePath: databasePath,
    );
    service = StrategyCandidateLifecycleService(
      store: store,
      policy: const StrategyCandidateLifecyclePolicy(
        candidateValidityIntervals: 6,
        maximumDataAgeIntervals: 2,
      ),
    );
  });

  tearDown(() async {
    await store.close();
    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(recursive: true);
    }
  });

  const symbol = 'BTCUSDT';
  const instrumentId = 'crypto.spot.binance.BTC.USDT';
  const sourceId = 'binance_spot_public';

  const plan = StrategyPricePlan(
    referenceEntryPrice: 100,
    stopLoss: 95,
    riskDistance: 5,
    riskDistanceAtr: 2,
    entryZoneLowerBound: 99,
    entryZoneUpperBound: 101,
    targets: [
      StrategyPriceTarget(multipleR: 1, price: 105),
      StrategyPriceTarget(multipleR: 2, price: 110),
      StrategyPriceTarget(multipleR: 3, price: 115),
    ],
  );

  StrategyAssessment assessment() {
    return StrategyAssessment(
      strategy: BaselineStrategyKind.trendFollowing,
      interval: MarketInterval.oneHour,
      direction: StrategyDirection.long,
      status: StrategyAssessmentStatus.monitoring,
      reason: 'اتجاه وزخم وبنية متوافقة',
      evidence: const ['higher timeframes aligned', 'momentum confirmed'],
      pricePlan: plan,
    );
  }

  Candle candle(
    DateTime closeAt, {
    double open = 100,
    double high = 100.5,
    double low = 99.5,
    double close = 100,
  }) {
    final closeMs = closeAt.millisecondsSinceEpoch;
    final openMs =
        closeMs - MarketInterval.oneHour.duration.inMilliseconds + 1;
    return Candle(
      symbol: symbol,
      instrumentId: instrumentId,
      transport: MarketDataTransport.webSocket,
      interval: MarketInterval.oneHour,
      openTimeMs: openMs,
      closeTimeMs: closeMs,
      open: open,
      high: high,
      low: low,
      close: close,
      volume: 10,
      isClosed: true,
      eventTimeMs: closeMs,
      receivedAtMs: closeMs + 500,
      processedAtMs: closeMs + 600,
      sourceClockOffsetMs: 0,
      sourceId: sourceId,
    );
  }

  Future<StrategyCandidateProcessingReport> process(
    Candle value, {
    Iterable<StrategyAssessment> currentAssessments = const [],
  }) {
    return service.processClosedCandle(
      candle: value,
      symbol: symbol,
      instrumentId: instrumentId,
      sourceId: sourceId,
      assessments: currentAssessments,
      nowUtc: value.closeTimeUtc.add(const Duration(minutes: 2)),
    );
  }

  test('creates one stable candidate and preserves original expiry on replay',
      () async {
    final firstClose = DateTime.utc(2026, 12, 1, 10, 59, 59);
    final firstCandle = candle(firstClose);

    final first = await process(
      firstCandle,
      currentAssessments: [assessment()],
    );
    expect(first.createdCount, 1);
    expect(first.activeCount, 1);

    final candidates = await store.loadActiveStrategyCandidates(
      instrumentId: instrumentId,
      sourceId: sourceId,
      interval: MarketInterval.oneHour,
    );
    expect(candidates, hasLength(1));
    final original = candidates.single;
    expect(original.createdAt, firstClose);
    expect(
      original.validUntil,
      firstClose.add(const Duration(hours: 6)),
    );

    final replay = await process(
      firstCandle,
      currentAssessments: [assessment()],
    );
    expect(replay.createdCount, 0);
    expect(replay.updatedCount, 0);

    final restored = await store.loadStrategyCandidate(original.candidateId);
    expect(restored!.createdAt, original.createdAt);
    expect(restored.validUntil, original.validUntil);
    expect(
      await store.loadStrategyCandidateEvents(original.candidateId),
      hasLength(1),
    );
  });

  test('tracks entry, targets and final outcome from later closed candles',
      () async {
    final firstClose = DateTime.utc(2026, 12, 1, 10, 59, 59);
    final firstCandle = candle(firstClose);
    await process(firstCandle, currentAssessments: [assessment()]);

    final nextCandle = candle(
      DateTime.utc(2026, 12, 1, 11, 59, 59),
      high: 101,
      low: 99,
    );
    final entry = await process(nextCandle);
    expect(entry.updatedCount, 1);
    var candidate = (await store.loadActiveStrategyCandidates(
      instrumentId: instrumentId,
      sourceId: sourceId,
      interval: MarketInterval.oneHour,
    )).single;
    expect(candidate.status, StrategyLifecycleStatus.entryReached);
    expect(candidate.entryReachedAt, nextCandle.closeTimeUtc);

    final duplicateEntryCandle = await process(nextCandle);
    expect(duplicateEntryCandle.updatedCount, 0);
    expect(duplicateEntryCandle.activeCount, 1);
    expect(
      await store.loadStrategyCandidateEvents(candidate.candidateId),
      hasLength(2),
    );

    final targetOne = candle(
      DateTime.utc(2026, 12, 1, 12, 59, 59),
      open: 102,
      high: 106,
      low: 102,
      close: 105,
    );
    await process(targetOne);
    candidate = (await store.loadActiveStrategyCandidates(
      instrumentId: instrumentId,
      sourceId: sourceId,
      interval: MarketInterval.oneHour,
    )).single;
    expect(candidate.status, StrategyLifecycleStatus.targetReached);
    expect(candidate.reachedTarget?.multipleR, 1);

    final targetTwo = candle(
      DateTime.utc(2026, 12, 1, 13, 59, 59),
      open: 107,
      high: 111,
      low: 107,
      close: 110,
    );
    await process(targetTwo);
    final targetThree = candle(
      DateTime.utc(2026, 12, 1, 14, 59, 59),
      open: 112,
      high: 116,
      low: 112,
      close: 115,
    );
    final finalReport = await process(targetThree);
    expect(finalReport.finalizedCount, 1);
    expect(finalReport.activeCount, 0);

    final events = await store.loadStrategyCandidateEvents(
      candidate.candidateId,
    );
    expect(
      events.where((event) => event.type == StrategyCandidateEventType.targetProgress),
      hasLength(3),
    );
    expect(events.last.type, StrategyCandidateEventType.evaluationCompleted);
    final completed = await store.loadStrategyCandidate(candidate.candidateId);
    expect(completed!.status, StrategyLifecycleStatus.evaluated);
    expect(completed.outcomeStatus, StrategyLifecycleStatus.targetReached);
    expect(completed.reachedTarget?.multipleR, 3);
  });

  test('expires and finalizes a candidate at its immutable validity boundary',
      () async {
    final firstClose = DateTime.utc(2026, 12, 1, 10, 59, 59);
    await process(candle(firstClose), currentAssessments: [assessment()]);

    final afterExpiry = candle(
      DateTime.utc(2026, 12, 1, 17, 59, 59),
    );
    final report = await process(afterExpiry);
    expect(report.finalizedCount, 1);
    expect(report.activeCount, 0);

    final candidateId = '$instrumentId|$sourceId|trendFollowing|1h|'
        '${firstClose.millisecondsSinceEpoch}';
    final record = await store.loadStrategyCandidate(candidateId);
    expect(record, isNotNull);
    expect(record!.status, StrategyLifecycleStatus.evaluated);
    expect(record.outcomeStatus, StrategyLifecycleStatus.expired);
    expect(
      record.validUntil,
      firstClose.add(const Duration(hours: 6)),
    );
  });

  test('rejects open candles and mismatched instrument identity', () async {
    final closeAt = DateTime.utc(2026, 12, 1, 10, 59, 59);
    final open = candle(closeAt);
    final openCandle = Candle(
      symbol: open.symbol,
      instrumentId: open.instrumentId,
      transport: open.transport,
      interval: open.interval,
      openTimeMs: open.openTimeMs,
      closeTimeMs: open.closeTimeMs,
      open: open.open,
      high: open.high,
      low: open.low,
      close: open.close,
      volume: open.volume,
      isClosed: false,
      eventTimeMs: open.eventTimeMs,
      receivedAtMs: open.receivedAtMs,
      processedAtMs: open.processedAtMs,
      sourceClockOffsetMs: open.sourceClockOffsetMs,
      sourceId: open.sourceId,
    );
    await expectLater(
      process(openCandle, currentAssessments: [assessment()]),
      throwsArgumentError,
    );

    final wrongIdentity = Candle(
      symbol: symbol,
      instrumentId: 'other.instrument',
      transport: open.transport,
      interval: open.interval,
      openTimeMs: open.openTimeMs,
      closeTimeMs: open.closeTimeMs,
      open: open.open,
      high: open.high,
      low: open.low,
      close: open.close,
      volume: open.volume,
      isClosed: true,
      eventTimeMs: open.eventTimeMs,
      receivedAtMs: open.receivedAtMs,
      processedAtMs: open.processedAtMs,
      sourceClockOffsetMs: open.sourceClockOffsetMs,
      sourceId: sourceId,
    );
    await expectLater(
      service.processClosedCandle(
        candle: wrongIdentity,
        symbol: symbol,
        instrumentId: instrumentId,
        sourceId: sourceId,
        assessments: [assessment()],
        nowUtc: closeAt.add(const Duration(minutes: 2)),
      ),
      throwsArgumentError,
    );
  });

  test('requires explicit bounded lifecycle timing policy', () {
    expect(
      () => StrategyCandidateLifecycleService(
        store: store,
        policy: const StrategyCandidateLifecyclePolicy(
          candidateValidityIntervals: 0,
          maximumDataAgeIntervals: 2,
        ),
      ),
      throwsArgumentError,
    );
    expect(
      () => StrategyCandidateLifecycleService(
        store: store,
        policy: const StrategyCandidateLifecyclePolicy(
          candidateValidityIntervals: 3,
          maximumDataAgeIntervals: 21,
        ),
      ),
      throwsArgumentError,
    );
  });
}
