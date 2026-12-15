import 'dart:convert';

import '../market/market_interval.dart';

enum ResearchReferenceKind { newsArticle, economicCalendarEvent }

enum ResearchEventClockBasis {
  publisherPublicationTime,
  providerObservedTime,
  economicScheduledTime,
  economicProviderUpdateTime,
  manuallyConfirmedTime,
}

enum ResearchJournalEntryKind {
  note,
  recommendation,
  outcome,
  experiment,
  userTrade,
}

enum ResearchModelRole {
  candidate,
  challenger,
  champion,
  underReview,
  retired,
}

enum ModelDriftStatus { insufficientData, normal, underReview, critical }

enum CandidateReviewStatus { notEligible, readyForHumanReview }

class NewsArticleRecord {
  const NewsArticleRecord({
    required this.articleId,
    required this.sourceId,
    required this.title,
    required this.url,
    required this.publisherDomain,
    required this.receivedAtUtc,
    this.publishedAtUtc,
    this.providerObservedAtUtc,
    this.language,
    this.sourceCountry,
    this.metadataJson = '{}',
  });

  final String articleId;
  final String sourceId;
  final String title;
  final String url;
  final String publisherDomain;

  /// Publisher timestamp, only when the provider can actually establish it.
  final DateTime? publishedAtUtc;

  /// Provider observation/ingestion timestamp, not a substitute for publication.
  final DateTime? providerObservedAtUtc;

  /// Local application receipt timestamp.
  final DateTime receivedAtUtc;
  final String? language;
  final String? sourceCountry;
  final String metadataJson;

  void validate() {
    if (articleId.trim().isEmpty ||
        articleId.length > 256 ||
        sourceId.trim().isEmpty ||
        title.trim().isEmpty ||
        title.length > 1000 ||
        publisherDomain.trim().isEmpty) {
      throw const FormatException('News article identity or metadata is invalid.');
    }
    _validateHttpUrl(url, 'news URL');
    _validateUtc(receivedAtUtc, 'receivedAtUtc');
    if (publishedAtUtc != null) {
      _validateUtc(publishedAtUtc!, 'publishedAtUtc');
    }
    if (providerObservedAtUtc != null) {
      _validateUtc(providerObservedAtUtc!, 'providerObservedAtUtc');
    }
    _validateJsonObject(metadataJson, 'news metadata');
  }

  factory NewsArticleRecord.fromDatabase(Map<String, Object?> row) {
    return NewsArticleRecord(
      articleId: row['article_id']! as String,
      sourceId: row['source_id']! as String,
      title: row['title']! as String,
      url: row['url']! as String,
      publisherDomain: row['publisher_domain']! as String,
      publishedAtUtc: _dateFromMs(row['published_at_ms']),
      providerObservedAtUtc: _dateFromMs(row['provider_observed_at_ms']),
      receivedAtUtc: _dateFromMs(row['first_received_at_ms'])!,
      language: row['language'] as String?,
      sourceCountry: row['source_country'] as String?,
      metadataJson: row['metadata_json']! as String,
    );
  }
}

class EconomicCalendarEventRecord {
  const EconomicCalendarEventRecord({
    required this.eventId,
    required this.sourceId,
    required this.country,
    required this.category,
    required this.eventName,
    required this.scheduledAtUtc,
    required this.receivedAtUtc,
    this.timePrecisionCode = 0,
    this.importance,
    this.currency,
    this.actual,
    this.previous,
    this.forecast,
    this.providerForecast,
    this.revised,
    this.unit,
    this.referencePeriod,
    this.sourceName,
    this.sourceUrl,
    this.eventUrl,
    this.providerLastUpdateAtUtc,
    this.metadataJson = '{}',
  });

  final String eventId;
  final String sourceId;
  final String country;
  final String category;
  final String eventName;
  final DateTime scheduledAtUtc;
  final int timePrecisionCode;
  final int? importance;
  final String? currency;
  final String? actual;
  final String? previous;
  final String? forecast;
  final String? providerForecast;
  final String? revised;
  final String? unit;
  final String? referencePeriod;
  final String? sourceName;
  final String? sourceUrl;
  final String? eventUrl;
  final DateTime? providerLastUpdateAtUtc;
  final DateTime receivedAtUtc;
  final String metadataJson;

  bool get isEstimatedTime => timePrecisionCode == 1;

  void validate() {
    if (eventId.trim().isEmpty ||
        eventId.length > 256 ||
        sourceId.trim().isEmpty ||
        country.trim().isEmpty ||
        category.trim().isEmpty ||
        eventName.trim().isEmpty) {
      throw const FormatException('Economic calendar event identity is invalid.');
    }
    _validateUtc(scheduledAtUtc, 'scheduledAtUtc');
    _validateUtc(receivedAtUtc, 'receivedAtUtc');
    if (providerLastUpdateAtUtc != null) {
      _validateUtc(providerLastUpdateAtUtc!, 'providerLastUpdateAtUtc');
    }
    if (timePrecisionCode != 0 && timePrecisionCode != 1) {
      throw const FormatException('Unsupported calendar time precision.');
    }
    if (importance != null && (importance! < 1 || importance! > 3)) {
      throw const FormatException('Calendar importance must be 1, 2 or 3.');
    }
    if (sourceUrl != null) _validateHttpUrl(sourceUrl!, 'calendar source URL');
    if (eventUrl != null) _validateHttpUrl(eventUrl!, 'calendar event URL');
    _validateJsonObject(metadataJson, 'calendar metadata');
  }

  factory EconomicCalendarEventRecord.fromDatabase(
    Map<String, Object?> row,
  ) {
    return EconomicCalendarEventRecord(
      eventId: row['event_id']! as String,
      sourceId: row['source_id']! as String,
      country: row['country']! as String,
      category: row['category']! as String,
      eventName: row['event_name']! as String,
      scheduledAtUtc: _dateFromMs(row['scheduled_at_ms'])!,
      timePrecisionCode: row['time_precision_code']! as int,
      importance: row['importance'] as int?,
      currency: row['currency'] as String?,
      actual: row['actual'] as String?,
      previous: row['previous'] as String?,
      forecast: row['forecast'] as String?,
      providerForecast: row['provider_forecast'] as String?,
      revised: row['revised'] as String?,
      unit: row['unit'] as String?,
      referencePeriod: row['reference_period'] as String?,
      sourceName: row['source_name'] as String?,
      sourceUrl: row['source_url'] as String?,
      eventUrl: row['event_url'] as String?,
      providerLastUpdateAtUtc: _dateFromMs(row['provider_last_update_ms']),
      receivedAtUtc: _dateFromMs(row['first_received_at_ms'])!,
      metadataJson: row['metadata_json']! as String,
    );
  }
}

class MarketReactionRecord {
  const MarketReactionRecord({
    required this.reactionId,
    required this.referenceKind,
    required this.referenceId,
    required this.instrumentId,
    required this.marketSourceId,
    required this.interval,
    required this.windowStartUtc,
    required this.windowEndUtc,
    required this.eventClockBasis,
    required this.baselineCloseAtUtc,
    required this.reactionCloseAtUtc,
    required this.startPrice,
    required this.endPrice,
    required this.calculatedAtUtc,
    required this.closedCandleCount,
    required this.datasetDigest,
  });

  final String reactionId;
  final ResearchReferenceKind referenceKind;
  final String referenceId;
  final String instrumentId;
  final String marketSourceId;
  final MarketInterval interval;
  final DateTime windowStartUtc;
  final DateTime windowEndUtc;
  final ResearchEventClockBasis eventClockBasis;
  final DateTime baselineCloseAtUtc;
  final DateTime reactionCloseAtUtc;
  final double startPrice;
  final double endPrice;
  final DateTime calculatedAtUtc;
  final int closedCandleCount;
  final String datasetDigest;

  double get observedReturnPercent => (endPrice - startPrice) / startPrice * 100;

  void validate() {
    if (reactionId.trim().isEmpty ||
        referenceId.trim().isEmpty ||
        instrumentId.trim().isEmpty ||
        marketSourceId.trim().isEmpty ||
        datasetDigest.trim().isEmpty) {
      throw const FormatException('Market reaction identity is incomplete.');
    }
    _validateUtc(windowStartUtc, 'windowStartUtc');
    _validateUtc(windowEndUtc, 'windowEndUtc');
    _validateUtc(baselineCloseAtUtc, 'baselineCloseAtUtc');
    _validateUtc(reactionCloseAtUtc, 'reactionCloseAtUtc');
    _validateUtc(calculatedAtUtc, 'calculatedAtUtc');
    if (!windowEndUtc.isAfter(windowStartUtc) ||
        baselineCloseAtUtc.isAfter(windowStartUtc) ||
        !reactionCloseAtUtc.isAfter(baselineCloseAtUtc) ||
        reactionCloseAtUtc.isAfter(windowEndUtc) ||
        calculatedAtUtc.isBefore(windowEndUtc)) {
      throw const FormatException('Market reaction time window is invalid.');
    }
    if (!_isPositiveFinite(startPrice) ||
        !_isPositiveFinite(endPrice) ||
        closedCandleCount < 2 ||
        !observedReturnPercent.isFinite) {
      throw const FormatException('Market reaction price data is invalid.');
    }
  }
}

class ResearchJournalEntry {
  ResearchJournalEntry({
    required this.entryId,
    required this.kind,
    required this.createdAtUtc,
    required this.title,
    this.body = '',
    this.instrumentId,
    this.marketSourceId,
    this.strategyCode,
    this.modelVersionId,
    this.referenceKind,
    this.referenceId,
    Map<String, Object?> details = const {},
  }) : details = Map.unmodifiable(details);

  final String entryId;
  final ResearchJournalEntryKind kind;
  final DateTime createdAtUtc;
  final String title;
  final String body;
  final String? instrumentId;
  final String? marketSourceId;
  final String? strategyCode;
  final String? modelVersionId;
  final ResearchReferenceKind? referenceKind;
  final String? referenceId;
  final Map<String, Object?> details;

  String get detailsJson => jsonEncode(details);

  void validate() {
    if (entryId.trim().isEmpty ||
        title.trim().isEmpty ||
        title.length > 500) {
      throw const FormatException('Research journal entry is invalid.');
    }
    _validateUtc(createdAtUtc, 'createdAtUtc');
    if ((instrumentId == null) != (marketSourceId == null)) {
      throw const FormatException(
        'Journal instrument and market source must be supplied together.',
      );
    }
    if ((referenceKind == null) != (referenceId == null)) {
      throw const FormatException(
        'Journal reference kind and reference id must be supplied together.',
      );
    }
    if (instrumentId != null &&
        (instrumentId!.trim().isEmpty || marketSourceId!.trim().isEmpty)) {
      throw const FormatException('Journal market identity cannot be empty.');
    }
    if (detailsJson.length > 64 * 1024) {
      throw const FormatException('Research journal details exceed the limit.');
    }
  }

  factory ResearchJournalEntry.fromDatabase(Map<String, Object?> row) {
    final decoded = jsonDecode(row['details_json']! as String);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Stored research journal details are invalid.');
    }
    return ResearchJournalEntry(
      entryId: row['entry_id']! as String,
      kind: ResearchJournalEntryKind.values.byName(
        row['entry_kind']! as String,
      ),
      createdAtUtc: _dateFromMs(row['created_at_ms'])!,
      title: row['title']! as String,
      body: row['body']! as String,
      instrumentId: row['instrument_id'] as String?,
      marketSourceId: row['market_source_id'] as String?,
      strategyCode: row['strategy_code'] as String?,
      modelVersionId: row['model_version_id'] as String?,
      referenceKind: row['reference_kind'] == null
          ? null
          : ResearchReferenceKind.values.byName(
              row['reference_kind']! as String,
            ),
      referenceId: row['reference_id'] as String?,
      details: decoded,
    );
  }
}

class ResearchModelVersionRecord {
  const ResearchModelVersionRecord({
    required this.modelVersionId,
    required this.strategyCode,
    required this.versionLabel,
    required this.role,
    required this.createdAtUtc,
    this.parentVersionId,
    this.parameterDigest,
    this.datasetDigest,
    this.description = '',
  });

  final String modelVersionId;
  final String strategyCode;
  final String versionLabel;
  final ResearchModelRole role;
  final DateTime createdAtUtc;
  final String? parentVersionId;
  final String? parameterDigest;
  final String? datasetDigest;
  final String description;

  factory ResearchModelVersionRecord.fromDatabase(
    Map<String, Object?> row,
  ) {
    return ResearchModelVersionRecord(
      modelVersionId: row['model_version_id']! as String,
      strategyCode: row['strategy_code']! as String,
      versionLabel: row['version_label']! as String,
      role: ResearchModelRole.values.byName(row['role']! as String),
      createdAtUtc: _dateFromMs(row['created_at_ms'])!,
      parentVersionId: row['parent_version_id'] as String?,
      parameterDigest: row['parameter_digest'] as String?,
      datasetDigest: row['dataset_digest'] as String?,
      description: row['description']! as String,
    );
  }

  void validate() {
    if (modelVersionId.trim().isEmpty ||
        strategyCode.trim().isEmpty ||
        versionLabel.trim().isEmpty) {
      throw const FormatException('Research model version identity is invalid.');
    }
    _validateUtc(createdAtUtc, 'createdAtUtc');
    if (parentVersionId == modelVersionId) {
      throw const FormatException('A model version cannot parent itself.');
    }
  }
}

class ResearchEvaluationRecord {
  const ResearchEvaluationRecord({
    required this.evaluationId,
    required this.modelVersionId,
    required this.evaluatedAtUtc,
    required this.validationFoldCount,
    required this.closedTradeCount,
    required this.netReturnPercent,
    required this.maximumDrawdownPercent,
    required this.untouchedTestStartUtc,
    required this.untouchedTestEndUtc,
    required this.untouchedTestClosedTradeCount,
    this.profitFactor,
    this.winRate,
    this.winRateConfidenceLower,
    this.expectancyConfidenceLower,
    this.benchmarkOutperformancePercentagePoints,
    this.untouchedTestNetReturnPercent,
    this.reportDigest,
  });

  final String evaluationId;
  final String modelVersionId;
  final DateTime evaluatedAtUtc;
  final int validationFoldCount;
  final int closedTradeCount;
  final double netReturnPercent;
  final double maximumDrawdownPercent;
  final double? profitFactor;
  final double? winRate;
  final double? winRateConfidenceLower;
  final double? expectancyConfidenceLower;
  final double? benchmarkOutperformancePercentagePoints;
  final DateTime untouchedTestStartUtc;
  final DateTime untouchedTestEndUtc;
  final int untouchedTestClosedTradeCount;
  final double? untouchedTestNetReturnPercent;
  final String? reportDigest;

  factory ResearchEvaluationRecord.fromDatabase(
    Map<String, Object?> row,
  ) {
    return ResearchEvaluationRecord(
      evaluationId: row['evaluation_id']! as String,
      modelVersionId: row['model_version_id']! as String,
      evaluatedAtUtc: _dateFromMs(row['evaluated_at_ms'])!,
      validationFoldCount: (row['validation_fold_count']! as num).toInt(),
      closedTradeCount: (row['closed_trade_count']! as num).toInt(),
      netReturnPercent: (row['net_return_percent']! as num).toDouble(),
      maximumDrawdownPercent:
          (row['maximum_drawdown_percent']! as num).toDouble(),
      profitFactor: (row['profit_factor'] as num?)?.toDouble(),
      winRate: (row['win_rate'] as num?)?.toDouble(),
      winRateConfidenceLower:
          (row['win_rate_confidence_lower'] as num?)?.toDouble(),
      expectancyConfidenceLower:
          (row['expectancy_confidence_lower'] as num?)?.toDouble(),
      benchmarkOutperformancePercentagePoints:
          (row['benchmark_outperformance_pp'] as num?)?.toDouble(),
      untouchedTestStartUtc: _dateFromMs(row['untouched_test_start_ms'])!,
      untouchedTestEndUtc: _dateFromMs(row['untouched_test_end_ms'])!,
      untouchedTestClosedTradeCount:
          (row['untouched_test_closed_trade_count']! as num).toInt(),
      untouchedTestNetReturnPercent:
          (row['untouched_test_net_return_percent'] as num?)?.toDouble(),
      reportDigest: row['report_digest'] as String?,
    );
  }

  void validate() {
    if (evaluationId.trim().isEmpty || modelVersionId.trim().isEmpty) {
      throw const FormatException('Research evaluation identity is invalid.');
    }
    _validateUtc(evaluatedAtUtc, 'evaluatedAtUtc');
    _validateUtc(untouchedTestStartUtc, 'untouchedTestStartUtc');
    _validateUtc(untouchedTestEndUtc, 'untouchedTestEndUtc');
    if (!untouchedTestEndUtc.isAfter(untouchedTestStartUtc) ||
        validationFoldCount < 1 ||
        closedTradeCount < 0 ||
        untouchedTestClosedTradeCount < 0 ||
        !_isFinite(netReturnPercent) ||
        !_isFinite(maximumDrawdownPercent) ||
        maximumDrawdownPercent < 0) {
      throw const FormatException('Research evaluation metrics are invalid.');
    }
    if (profitFactor != null &&
        (!_isFinite(profitFactor!) || profitFactor! < 0)) {
      throw const FormatException('Research profit factor is invalid.');
    }
    if (winRate != null &&
        (!_isFinite(winRate!) || winRate! < 0 || winRate! > 1)) {
      throw const FormatException('Research win rate is invalid.');
    }
    if (winRateConfidenceLower != null &&
        (!_isFinite(winRateConfidenceLower!) ||
            winRateConfidenceLower! < 0 ||
            winRateConfidenceLower! > 1)) {
      throw const FormatException('Research win-rate confidence bound is invalid.');
    }
    if (expectancyConfidenceLower != null &&
        !_isFinite(expectancyConfidenceLower!)) {
      throw const FormatException('Research expectancy confidence bound is invalid.');
    }
  }
}

class ModelDriftObservation {
  const ModelDriftObservation({
    required this.observationId,
    required this.modelVersionId,
    required this.observedAtUtc,
    required this.referenceWindowStartUtc,
    required this.referenceWindowEndUtc,
    required this.recentWindowStartUtc,
    required this.recentWindowEndUtc,
    required this.referenceTradeCount,
    required this.recentTradeCount,
    required this.referenceExpectancyQuote,
    required this.recentExpectancyQuote,
    required this.status,
    required this.reason,
    this.expectancyDeclinePercent,
  });

  final String observationId;
  final String modelVersionId;
  final DateTime observedAtUtc;
  final DateTime referenceWindowStartUtc;
  final DateTime referenceWindowEndUtc;
  final DateTime recentWindowStartUtc;
  final DateTime recentWindowEndUtc;
  final int referenceTradeCount;
  final int recentTradeCount;
  final double referenceExpectancyQuote;
  final double recentExpectancyQuote;
  final double? expectancyDeclinePercent;
  final ModelDriftStatus status;
  final String reason;

  factory ModelDriftObservation.fromDatabase(
    Map<String, Object?> row,
  ) {
    return ModelDriftObservation(
      observationId: row['observation_id']! as String,
      modelVersionId: row['model_version_id']! as String,
      observedAtUtc: _dateFromMs(row['observed_at_ms'])!,
      referenceWindowStartUtc:
          _dateFromMs(row['reference_window_start_ms'])!,
      referenceWindowEndUtc:
          _dateFromMs(row['reference_window_end_ms'])!,
      recentWindowStartUtc: _dateFromMs(row['recent_window_start_ms'])!,
      recentWindowEndUtc: _dateFromMs(row['recent_window_end_ms'])!,
      referenceTradeCount:
          (row['reference_trade_count']! as num).toInt(),
      recentTradeCount: (row['recent_trade_count']! as num).toInt(),
      referenceExpectancyQuote:
          (row['reference_expectancy_quote']! as num).toDouble(),
      recentExpectancyQuote:
          (row['recent_expectancy_quote']! as num).toDouble(),
      expectancyDeclinePercent:
          (row['expectancy_decline_percent'] as num?)?.toDouble(),
      status: ModelDriftStatus.values.byName(row['status']! as String),
      reason: row['reason']! as String,
    );
  }

  void validate() {
    if (observationId.trim().isEmpty || modelVersionId.trim().isEmpty) {
      throw const FormatException('Model drift observation identity is invalid.');
    }
    for (final entry in {
      'observedAtUtc': observedAtUtc,
      'referenceWindowStartUtc': referenceWindowStartUtc,
      'referenceWindowEndUtc': referenceWindowEndUtc,
      'recentWindowStartUtc': recentWindowStartUtc,
      'recentWindowEndUtc': recentWindowEndUtc,
    }.entries) {
      _validateUtc(entry.value, entry.key);
    }
    if (!referenceWindowEndUtc.isAfter(referenceWindowStartUtc) ||
        !recentWindowEndUtc.isAfter(recentWindowStartUtc) ||
        recentWindowStartUtc.isBefore(referenceWindowEndUtc) ||
        referenceTradeCount < 0 ||
        recentTradeCount < 0 ||
        !_isFinite(referenceExpectancyQuote) ||
        !_isFinite(recentExpectancyQuote) ||
        (expectancyDeclinePercent != null &&
            !_isFinite(expectancyDeclinePercent!))) {
      throw const FormatException('Model drift observation metrics are invalid.');
    }
  }
}

class CandidateReviewPolicy {
  const CandidateReviewPolicy({
    required this.minimumValidationFolds,
    required this.minimumClosedTrades,
    required this.minimumUntouchedTrades,
    required this.maximumDrawdownPercent,
    required this.minimumProfitFactor,
    required this.minimumWinRateConfidenceLower,
    required this.minimumBenchmarkOutperformancePercentagePoints,
  });

  final int minimumValidationFolds;
  final int minimumClosedTrades;
  final int minimumUntouchedTrades;
  final double maximumDrawdownPercent;
  final double minimumProfitFactor;
  final double minimumWinRateConfidenceLower;
  final double minimumBenchmarkOutperformancePercentagePoints;

  void validate() {
    if (minimumValidationFolds < 1 ||
        minimumClosedTrades < 1 ||
        minimumUntouchedTrades < 1 ||
        !_isFinite(maximumDrawdownPercent) ||
        maximumDrawdownPercent <= 0 ||
        !_isFinite(minimumProfitFactor) ||
        minimumProfitFactor <= 0 ||
        !_isFinite(minimumWinRateConfidenceLower) ||
        minimumWinRateConfidenceLower < 0 ||
        minimumWinRateConfidenceLower > 1 ||
        !_isFinite(minimumBenchmarkOutperformancePercentagePoints)) {
      throw ArgumentError('Candidate review policy thresholds are invalid.');
    }
  }

  CandidateReviewDecision evaluate(ResearchEvaluationRecord evaluation) {
    validate();
    evaluation.validate();
    final failures = <String>[];
    if (evaluation.validationFoldCount < minimumValidationFolds) {
      failures.add('عدد نوافذ التحقق أقل من الحد المطلوب.');
    }
    if (evaluation.closedTradeCount < minimumClosedTrades) {
      failures.add('عدد الصفقات المغلقة في التحقق غير كافٍ.');
    }
    if (evaluation.untouchedTestClosedTradeCount < minimumUntouchedTrades) {
      failures.add('عينة الاختبار المستقل غير كافية.');
    }
    if (evaluation.maximumDrawdownPercent > maximumDrawdownPercent) {
      failures.add('السحب الأقصى تجاوز الحد المسموح.');
    }
    final profitFactor = evaluation.profitFactor;
    if (profitFactor == null || profitFactor < minimumProfitFactor) {
      failures.add('معامل الربحية بعد التكاليف لم يجتز الحد المطلوب.');
    }
    final confidence = evaluation.winRateConfidenceLower;
    if (confidence == null ||
        confidence < minimumWinRateConfidenceLower) {
      failures.add('الحد الأدنى لفاصل ثقة معدل الفوز غير كافٍ.');
    }
    final benchmark = evaluation.benchmarkOutperformancePercentagePoints;
    if (benchmark == null ||
        benchmark < minimumBenchmarkOutperformancePercentagePoints) {
      failures.add('التفوق على المؤشر المرجعي غير مثبت.');
    }
    if (evaluation.untouchedTestNetReturnPercent == null ||
        evaluation.untouchedTestNetReturnPercent! <= 0) {
      failures.add('نتيجة الاختبار المستقل ليست موجبة بعد التكاليف.');
    }

    return CandidateReviewDecision(
      status: failures.isEmpty
          ? CandidateReviewStatus.readyForHumanReview
          : CandidateReviewStatus.notEligible,
      reasons: failures.isEmpty
          ? const ['اجتازت العينة الشروط الكمية الأولية؛ يلزم اعتماد بشري مستقل.']
          : failures,
    );
  }
}

class CandidateReviewDecision {
  CandidateReviewDecision({
    required this.status,
    required Iterable<String> reasons,
  }) : reasons = List.unmodifiable(reasons);

  final CandidateReviewStatus status;
  final List<String> reasons;

  /// Quantitative eligibility never activates or replaces the champion.
  bool get canAutomaticallyPromote => false;
}

class ModelDriftMonitor {
  const ModelDriftMonitor({
    required this.minimumTradesPerWindow,
    required this.reviewDeclinePercent,
    required this.criticalDeclinePercent,
  });

  final int minimumTradesPerWindow;
  final double reviewDeclinePercent;
  final double criticalDeclinePercent;

  ModelDriftObservation evaluate({
    required String observationId,
    required String modelVersionId,
    required DateTime observedAtUtc,
    required DateTime referenceWindowStartUtc,
    required DateTime referenceWindowEndUtc,
    required DateTime recentWindowStartUtc,
    required DateTime recentWindowEndUtc,
    required int referenceTradeCount,
    required int recentTradeCount,
    required double referenceExpectancyQuote,
    required double recentExpectancyQuote,
  }) {
    if (minimumTradesPerWindow < 1 ||
        !_isPositiveFinite(reviewDeclinePercent) ||
        !_isFinite(criticalDeclinePercent) ||
        criticalDeclinePercent <= reviewDeclinePercent) {
      throw ArgumentError('Model drift policy thresholds are invalid.');
    }

    final belowSampleFloor = referenceTradeCount < minimumTradesPerWindow ||
        recentTradeCount < minimumTradesPerWindow;
    final baselineNotPositive = referenceExpectancyQuote <= 0;
    final decline = referenceExpectancyQuote > 0
        ? (referenceExpectancyQuote - recentExpectancyQuote) /
            referenceExpectancyQuote *
            100
        : null;

    final status = belowSampleFloor
        ? ModelDriftStatus.insufficientData
        : baselineNotPositive
            ? ModelDriftStatus.underReview
            : decline! >= criticalDeclinePercent
                ? ModelDriftStatus.critical
                : decline >= reviewDeclinePercent
                    ? ModelDriftStatus.underReview
                    : ModelDriftStatus.normal;

    final reason = switch (status) {
      ModelDriftStatus.insufficientData =>
        'عدد الصفقات في إحدى النافذتين أقل من الحد المطلوب؛ لا يصدر حكم تدهور.',
      ModelDriftStatus.underReview when baselineNotPositive =>
        'متوسط التوقع المرجعي ليس موجباً؛ يلزم فحص أداء النموذج.',
      ModelDriftStatus.underReview =>
        'انخفض التوقع بعد التكاليف بما يستدعي مراجعة النموذج.',
      ModelDriftStatus.critical =>
        'هبوط حاد في التوقع بعد التكاليف؛ يلزم وضع النموذج قيد المراجعة.',
      ModelDriftStatus.normal =>
        'لم يتجاوز التراجع المرصود حدود المراجعة المحددة.',
    };

    final result = ModelDriftObservation(
      observationId: observationId,
      modelVersionId: modelVersionId,
      observedAtUtc: observedAtUtc,
      referenceWindowStartUtc: referenceWindowStartUtc,
      referenceWindowEndUtc: referenceWindowEndUtc,
      recentWindowStartUtc: recentWindowStartUtc,
      recentWindowEndUtc: recentWindowEndUtc,
      referenceTradeCount: referenceTradeCount,
      recentTradeCount: recentTradeCount,
      referenceExpectancyQuote: referenceExpectancyQuote,
      recentExpectancyQuote: recentExpectancyQuote,
      expectancyDeclinePercent: decline,
      status: status,
      reason: reason,
    );
    result.validate();
    return result;
  }

  /// Drift monitoring never changes the active model.
  bool get canChangeChampionAutomatically => false;
}

void _validateUtc(DateTime value, String field) {
  if (!value.isUtc) {
    throw FormatException('$field must be UTC.');
  }
}

void _validateHttpUrl(String value, String field) {
  final uri = Uri.tryParse(value);
  if (uri == null ||
      (uri.scheme != 'https' && uri.scheme != 'http') ||
      uri.host.isEmpty) {
    throw FormatException('$field must be an absolute HTTP(S) URL.');
  }
}

void _validateJsonObject(String value, String field) {
  final decoded = jsonDecode(value);
  if (decoded is! Map<String, dynamic>) {
    throw FormatException('$field must be a JSON object.');
  }
}

DateTime? _dateFromMs(Object? value) {
  if (value == null) return null;
  if (value is! num) {
    throw const FormatException('Stored research date must be numeric.');
  }
  return DateTime.fromMillisecondsSinceEpoch(value.toInt(), isUtc: true);
}

bool _isFinite(double value) => value.isFinite;

bool _isPositiveFinite(double value) => value.isFinite && value > 0;
