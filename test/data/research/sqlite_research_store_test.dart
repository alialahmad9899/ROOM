import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/data/research/sqlite_research_store.dart';
import 'package:orbit_ai/domain/market/market_interval.dart';
import 'package:orbit_ai/domain/research/research_models.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory temporaryDirectory;
  late SqliteResearchStore store;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'orbit_research_test_',
    );
    store = await SqliteResearchStore.open(
      factory: databaseFactoryFfi,
      databasePath: p.join(temporaryDirectory.path, 'orbit_research.db'),
    );
  });

  tearDown(() async {
    await store.close();
    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(recursive: true);
    }
  });

  final receivedAt = DateTime.utc(2026, 12, 15, 8);
  final scheduledAt = DateTime.utc(2026, 12, 16, 13, 30);

  NewsArticleRecord article({
    String title = 'Central bank comments',
    DateTime? received,
  }) =>
      NewsArticleRecord(
        articleId: 'gdelt:article-1',
        sourceId: 'gdelt_doc_2',
        title: title,
        url: 'https://news.example.com/central-bank',
        publisherDomain: 'news.example.com',
        publishedAtUtc: null,
        providerObservedAtUtc: DateTime.utc(2026, 12, 15, 7, 50),
        receivedAtUtc: received ?? receivedAt,
        language: 'English',
        sourceCountry: 'United States',
        metadataJson: '{"provider":"GDELT DOC 2.0"}',
      );

  EconomicCalendarEventRecord calendarEvent({
    String? actual,
    String? forecast = '2.5%',
    DateTime? providerUpdate,
    DateTime? received,
  }) =>
      EconomicCalendarEventRecord(
        eventId: 'te_calendar:87220',
        sourceId: 'trading_economics_calendar',
        country: 'United States',
        category: 'Inflation Rate',
        eventName: 'CPI YoY',
        scheduledAtUtc: scheduledAt,
        timePrecisionCode: 0,
        importance: 3,
        currency: 'USD',
        actual: actual,
        previous: '2.4%',
        forecast: forecast,
        revised: null,
        providerForecast: '2.5%',
        unit: '%',
        referencePeriod: 'Nov/26',
        sourceName: 'Bureau of Labor Statistics',
        sourceUrl: 'https://www.bls.gov',
        eventUrl: 'https://tradingeconomics.com/united-states/inflation-cpi',
        providerLastUpdateAtUtc:
            providerUpdate ?? DateTime.utc(2026, 12, 15, 8, 1),
        receivedAtUtc: received ?? receivedAt,
        metadataJson: '{"provider":"Trading Economics"}',
      );

  ResearchEvaluationRecord evaluation({
    String id = 'evaluation-v1',
    String modelId = 'trend-v1',
  }) =>
      ResearchEvaluationRecord(
        evaluationId: id,
        modelVersionId: modelId,
        evaluatedAtUtc: DateTime.utc(2026, 12, 15, 12),
        validationFoldCount: 4,
        closedTradeCount: 100,
        netReturnPercent: 12.5,
        maximumDrawdownPercent: 8.5,
        profitFactor: 1.55,
        winRate: 0.58,
        winRateConfidenceLower: 0.52,
        expectancyConfidenceLower: 0.12,
        benchmarkOutperformancePercentagePoints: 4.2,
        untouchedTestStartUtc: DateTime.utc(2026, 10, 1),
        untouchedTestEndUtc: DateTime.utc(2026, 11, 1),
        untouchedTestClosedTradeCount: 35,
        untouchedTestNetReturnPercent: 5.1,
        reportDigest: 'sha256:replay-report',
      );

  test('opens an independent research database schema v1', () async {
    expect(await store.schemaVersion, 1);
    expect(
      await store.loadLatestNewsArticles(),
      isEmpty,
    );
    expect(
      await store.loadCalendarEvents(
        startUtc: DateTime.utc(2026, 12, 1),
        endUtc: DateTime.utc(2027, 1, 1),
      ),
      isEmpty,
    );
  });

  test('stores news publication, provider observation and local receipt separately', () async {
    expect(await store.saveNewsArticle(article()), isTrue);
    expect(
      await store.saveNewsArticle(
        article(
          title: 'Updated central bank headline',
          received: receivedAt.add(const Duration(minutes: 5)),
        ),
      ),
      isFalse,
    );

    final rows = await store.loadLatestNewsArticles();
    expect(rows, hasLength(1));
    expect(rows.single.title, 'Updated central bank headline');
    expect(rows.single.publishedAtUtc, isNull);
    expect(
      rows.single.providerObservedAtUtc,
      DateTime.utc(2026, 12, 15, 7, 50),
    );
    expect(rows.single.receivedAtUtc, receivedAt);
  });

  test('stores calendar revisions when provider values change', () async {
    expect(await store.saveEconomicCalendarEvent(calendarEvent()), isTrue);
    expect(await store.countCalendarRevisions('te_calendar:87220'), 1);

    final updatedAt = DateTime.utc(2026, 12, 16, 13, 30, 30);
    expect(
      await store.saveEconomicCalendarEvent(
        calendarEvent(
          actual: '2.7%',
          forecast: '2.6%',
          providerUpdate: updatedAt,
          received: receivedAt.add(const Duration(hours: 5)),
        ),
      ),
      isFalse,
    );
    expect(await store.countCalendarRevisions('te_calendar:87220'), 2);

    final events = await store.loadCalendarEvents(
      startUtc: DateTime.utc(2026, 12, 16),
      endUtc: DateTime.utc(2026, 12, 17),
    );
    expect(events, hasLength(1));
    expect(events.single.actual, '2.7%');
    expect(events.single.forecast, '2.6%');
    expect(events.single.providerLastUpdateAtUtc, updatedAt);
    expect(events.single.receivedAtUtc, receivedAt);
  });

  test('stores market reaction with source and dataset provenance', () async {
    final reaction = MarketReactionRecord(
      reactionId: 'reaction-1',
      referenceKind: ResearchReferenceKind.economicCalendarEvent,
      referenceId: 'te_calendar:87220',
      instrumentId: 'crypto.spot.binance.BTC.USDT',
      marketSourceId: 'binance_spot_public',
      interval: MarketInterval.fifteenMinutes,
      windowStartUtc: DateTime.utc(2026, 12, 16, 13, 30),
      windowEndUtc: DateTime.utc(2026, 12, 16, 14, 30),
      eventClockBasis: ResearchEventClockBasis.economicScheduledTime,
      baselineCloseAtUtc: DateTime.utc(2026, 12, 16, 13, 14, 59, 999),
      reactionCloseAtUtc: DateTime.utc(2026, 12, 16, 14, 29, 59, 999),
      startPrice: 90000,
      endPrice: 90900,
      calculatedAtUtc: DateTime.utc(2026, 12, 16, 14, 31),
      closedCandleCount: 4,
      datasetDigest: 'sha256:candle-window',
    );
    expect(reaction.observedReturnPercent, closeTo(1, 1e-12));
    expect(await store.saveMarketReaction(reaction), isTrue);
    expect(await store.saveMarketReaction(reaction), isFalse);

    final revisedDatasetReaction = MarketReactionRecord(
      reactionId: 'reaction-2',
      referenceKind: reaction.referenceKind,
      referenceId: reaction.referenceId,
      instrumentId: reaction.instrumentId,
      marketSourceId: reaction.marketSourceId,
      interval: reaction.interval,
      windowStartUtc: reaction.windowStartUtc,
      windowEndUtc: reaction.windowEndUtc,
      eventClockBasis: reaction.eventClockBasis,
      baselineCloseAtUtc: reaction.baselineCloseAtUtc,
      reactionCloseAtUtc: reaction.reactionCloseAtUtc,
      startPrice: reaction.startPrice,
      endPrice: 90800.0,
      calculatedAtUtc: DateTime.utc(2026, 12, 16, 14, 32),
      closedCandleCount: reaction.closedCandleCount,
      datasetDigest: 'sha256:revised-candle-window',
    );
    expect(await store.saveMarketReaction(revisedDatasetReaction), isTrue);
    expect(await store.countMarketReactions(), 2);
  });

  test('records experiments and user trades as journal data only', () async {
    final userTradeNote = ResearchJournalEntry(
      entryId: 'journal-trade-1',
      kind: ResearchJournalEntryKind.userTrade,
      createdAtUtc: receivedAt,
      title: 'صفقة BTC سجلها المستخدم',
      body: 'سجل توثيقي فقط؛ لا يعني أن التطبيق نفذ أمراً.',
      instrumentId: 'crypto.spot.binance.BTC.USDT',
      marketSourceId: 'binance_spot_public',
      strategyCode: 'trendFollowing',
      modelVersionId: 'trend-v1',
      details: const {
        'direction': 'long',
        'entryPrice': 90000,
        'exitPrice': 90500,
        'feesQuote': 2.5,
      },
    );
    expect(await store.saveJournalEntry(userTradeNote), isTrue);
    expect(await store.saveJournalEntry(userTradeNote), isFalse);
    await expectLater(
      store.saveJournalEntry(
        ResearchJournalEntry(
          entryId: 'journal-trade-1',
          kind: ResearchJournalEntryKind.userTrade,
          createdAtUtc: receivedAt,
          title: 'صفقة BTC سجلها المستخدم',
          body: 'سجل توثيقي فقط؛ لا يعني أن التطبيق نفذ أمراً.',
          instrumentId: 'crypto.spot.binance.BTC.USDT',
          marketSourceId: 'binance_spot_public',
          strategyCode: 'meanReversion',
          modelVersionId: 'trend-v1',
          details: const {
            'direction': 'long',
            'entryPrice': 90000,
            'exitPrice': 90500,
            'feesQuote': 2.5,
          },
        ),
      ),
      throwsStateError,
    );

    final rows = await store.loadJournalEntries(
      kind: ResearchJournalEntryKind.userTrade,
    );
    expect(rows, hasLength(1));
    expect(rows.single.details['entryPrice'], 90000);
    expect(rows.single.title, 'صفقة BTC سجلها المستخدم');
  });

  test('a model cannot be saved as Champion without a human review audit', () async {
    await expectLater(
      store.saveModelVersion(
        ResearchModelVersionRecord(
          modelVersionId: 'unreviewed-champion',
          strategyCode: 'trendFollowing',
          versionLabel: 'unreviewed',
          role: ResearchModelRole.champion,
          createdAtUtc: receivedAt,
        ),
      ),
      throwsStateError,
    );
  });

  test('candidate eligibility only creates a human review request, never promotion', () async {
    final candidate = ResearchModelVersionRecord(
      modelVersionId: 'trend-v1',
      strategyCode: 'trendFollowing',
      versionLabel: '1.0-candidate',
      role: ResearchModelRole.candidate,
      createdAtUtc: receivedAt,
      parameterDigest: 'sha256:params',
      datasetDigest: 'sha256:training-data',
    );
    expect(await store.saveModelVersion(candidate), isTrue);
    await store.saveEvaluation(evaluation());

    const policy = CandidateReviewPolicy(
      minimumValidationFolds: 3,
      minimumClosedTrades: 30,
      minimumUntouchedTrades: 20,
      maximumDrawdownPercent: 20,
      minimumProfitFactor: 1.2,
      minimumWinRateConfidenceLower: 0.50,
      minimumBenchmarkOutperformancePercentagePoints: 0,
    );
    final review = policy.evaluate(evaluation());
    expect(review.status, CandidateReviewStatus.readyForHumanReview);
    expect(review.canAutomaticallyPromote, isFalse);

    await expectLater(
      store.recordHumanModelReview(
        modelVersionId: 'trend-v1',
        newRole: ResearchModelRole.champion,
        reviewerId: 'local-user',
        reviewerNote: 'Test',
        explicitHumanApproval: false,
        reviewedAtUtc: receivedAt,
      ),
      throwsStateError,
    );

    await store.recordHumanModelReview(
      modelVersionId: 'trend-v1',
      newRole: ResearchModelRole.champion,
      reviewerId: 'local-user',
      reviewerNote: 'اعتماد بشري تجريبي موثق',
      explicitHumanApproval: true,
      reviewedAtUtc: receivedAt.add(const Duration(hours: 1)),
    );
    final versions = await store.loadModelVersions(
      strategyCode: 'trendFollowing',
    );
    expect(versions.single.role, ResearchModelRole.champion);
    expect(await store.countHumanReviewAudits('trend-v1'), 1);
  });

  test('records drift without automatically replacing the champion', () async {
    await store.saveModelVersion(
      ResearchModelVersionRecord(
        modelVersionId: 'trend-v1',
        strategyCode: 'trendFollowing',
        versionLabel: '1.0',
        role: ResearchModelRole.candidate,
        createdAtUtc: receivedAt,
      ),
    );
    await store.recordHumanModelReview(
      modelVersionId: 'trend-v1',
      newRole: ResearchModelRole.champion,
      reviewerId: 'local-user',
      reviewerNote: 'اعتماد بشري تجريبي موثق',
      explicitHumanApproval: true,
      reviewedAtUtc: receivedAt,
    );
    const monitor = ModelDriftMonitor(
      minimumTradesPerWindow: 20,
      reviewDeclinePercent: 20,
      criticalDeclinePercent: 40,
    );
    final observation = monitor.evaluate(
      observationId: 'drift-1',
      modelVersionId: 'trend-v1',
      observedAtUtc: DateTime.utc(2026, 12, 15, 12),
      referenceWindowStartUtc: DateTime.utc(2026, 10, 1),
      referenceWindowEndUtc: DateTime.utc(2026, 11, 1),
      recentWindowStartUtc: DateTime.utc(2026, 11, 1),
      recentWindowEndUtc: DateTime.utc(2026, 12, 1),
      referenceTradeCount: 50,
      recentTradeCount: 50,
      referenceExpectancyQuote: 10,
      recentExpectancyQuote: 5,
    );
    expect(observation.status, ModelDriftStatus.critical);
    expect(observation.expectancyDeclinePercent, 50);
    expect(monitor.canChangeChampionAutomatically, isFalse);
    await store.saveDriftObservation(observation);
  });

  test('rejects local timestamps and malformed news URLs', () {
    expect(
      () => NewsArticleRecord(
        articleId: 'bad',
        sourceId: 'test',
        title: 'Bad URL',
        url: 'file:///private/article',
        publisherDomain: 'local',
        receivedAtUtc: receivedAt,
      ).validate(),
      throwsFormatException,
    );
    expect(
      () => article(
        received: DateTime(2026, 12, 15, 8),
      ).validate(),
      throwsFormatException,
    );
  });

  test('exports and restores all research tables with integrity verification', () async {
    await store.saveNewsArticle(article());
    await store.saveEconomicCalendarEvent(calendarEvent());
    await store.saveJournalEntry(
      ResearchJournalEntry(
        entryId: 'backup-note-1',
        kind: ResearchJournalEntryKind.note,
        createdAtUtc: receivedAt,
        title: 'ملاحظة للاختبار',
        body: 'سجل محلي محفوظ.',
        details: const {'topic': 'restore'},
      ),
    );
    await store.saveModelVersion(
      ResearchModelVersionRecord(
        modelVersionId: 'backup-candidate-1',
        strategyCode: 'trendFollowing',
        versionLabel: 'candidate-1',
        role: ResearchModelRole.candidate,
        createdAtUtc: receivedAt,
      ),
    );

    final backup = await store.exportBackupJson(
      exportedAtUtc: DateTime.utc(2026, 12, 15, 13),
    );
    final restored = await SqliteResearchStore.open(
      factory: databaseFactoryFfi,
      databasePath: p.join(temporaryDirectory.path, 'restored.db'),
    );
    addTearDown(restored.close);

    final report = await restored.importBackupJson(backup);
    expect(report.importedRecords, 5);
    expect(report.unchangedRecords, 0);
    expect(await restored.countNewsArticles(), 1);
    expect(await restored.countCalendarEvents(), 1);
    expect(await restored.countJournalEntries(), 1);
    expect((await restored.loadModelVersions()).single.modelVersionId,
        'backup-candidate-1');

    final repeat = await restored.importBackupJson(backup);
    expect(repeat.importedRecords, 0);
    expect(repeat.unchangedRecords, 5);
  });

  test('rejects a research backup with a modified record or unsupported format', () async {
    final backup = jsonDecode(await store.exportBackupJson()) as Map<String, dynamic>;
    final tables = backup['tables'] as Map<String, dynamic>;
    tables['research_news_articles'] = [
      {
        'article_id': 'tampered',
        'source_id': 'gdelt_doc_2',
        'title': 'changed after checksum',
        'url': 'https://news.example.com/tampered',
        'publisher_domain': 'news.example.com',
        'published_at_ms': null,
        'provider_observed_at_ms': null,
        'first_received_at_ms': receivedAt.millisecondsSinceEpoch,
        'last_received_at_ms': receivedAt.millisecondsSinceEpoch,
        'language': null,
        'source_country': null,
        'metadata_json': '{}',
      },
    ];
    await expectLater(
      store.importBackupJson(jsonEncode(backup)),
      throwsFormatException,
    );

    final unsupported = jsonDecode(await store.exportBackupJson())
        as Map<String, dynamic>;
    unsupported['backupVersion'] = 999;
    await expectLater(
      store.importBackupJson(jsonEncode(unsupported)),
      throwsFormatException,
    );
  });

}
