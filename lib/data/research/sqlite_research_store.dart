import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' as sqflite;

import '../../domain/research/research_models.dart';

/// Separate durable store for news, economic events, reactions, the journal
/// and model governance. It deliberately does not modify the candle database.
class ResearchBackupImportReport {
  const ResearchBackupImportReport({
    required this.importedRecords,
    required this.unchangedRecords,
    required this.tableCounts,
  });

  final int importedRecords;
  final int unchangedRecords;
  final Map<String, int> tableCounts;
}

class SqliteResearchStore {
  SqliteResearchStore._(this._database);

  final sqflite.Database _database;

  static Future<SqliteResearchStore> open({
    sqflite.DatabaseFactory? factory,
    String? databasePath,
  }) async {
    final selectedFactory = factory ?? sqflite.databaseFactory;
    final resolvedPath =
        databasePath ?? p.join(await sqflite.getDatabasesPath(), 'orbit_research.db');
    final database = await selectedFactory.openDatabase(
      resolvedPath,
      options: sqflite.OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await _createSchema(db);
        },
      ),
    );
    return SqliteResearchStore._(database);
  }

  Future<int> get schemaVersion async {
    final rows = await _database.rawQuery('PRAGMA user_version');
    if (rows.isEmpty) {
      throw const FormatException('Research database version is unavailable.');
    }
    return (rows.single.values.single as num).toInt();
  }

  static Future<void> _createSchema(sqflite.DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE research_news_articles (
        article_id TEXT NOT NULL PRIMARY KEY,
        source_id TEXT NOT NULL,
        title TEXT NOT NULL,
        url TEXT NOT NULL,
        publisher_domain TEXT NOT NULL,
        published_at_ms INTEGER,
        provider_observed_at_ms INTEGER,
        first_received_at_ms INTEGER NOT NULL,
        last_received_at_ms INTEGER NOT NULL,
        language TEXT,
        source_country TEXT,
        metadata_json TEXT NOT NULL,
        UNIQUE(source_id, url)
      )
    ''');
    await db.execute('''
      CREATE INDEX idx_research_news_received
      ON research_news_articles(last_received_at_ms DESC)
    ''');
    await db.execute('''
      CREATE TABLE economic_calendar_events (
        event_id TEXT NOT NULL PRIMARY KEY,
        source_id TEXT NOT NULL,
        country TEXT NOT NULL,
        category TEXT NOT NULL,
        event_name TEXT NOT NULL,
        scheduled_at_ms INTEGER NOT NULL,
        time_precision_code INTEGER NOT NULL,
        importance INTEGER,
        currency TEXT,
        actual TEXT,
        previous TEXT,
        forecast TEXT,
        provider_forecast TEXT,
        revised TEXT,
        unit TEXT,
        reference_period TEXT,
        source_name TEXT,
        source_url TEXT,
        event_url TEXT,
        provider_last_update_ms INTEGER,
        first_received_at_ms INTEGER NOT NULL,
        last_received_at_ms INTEGER NOT NULL,
        metadata_json TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE INDEX idx_economic_calendar_scheduled
      ON economic_calendar_events(scheduled_at_ms ASC, importance DESC)
    ''');
    await db.execute('''
      CREATE TABLE economic_calendar_revisions (
        revision_id TEXT NOT NULL PRIMARY KEY,
        event_id TEXT NOT NULL,
        source_id TEXT NOT NULL,
        provider_last_update_ms INTEGER,
        captured_at_ms INTEGER NOT NULL,
        actual TEXT,
        previous TEXT,
        forecast TEXT,
        revised TEXT,
        importance INTEGER,
        scheduled_at_ms INTEGER NOT NULL,
        revision_digest TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE INDEX idx_calendar_revisions_event
      ON economic_calendar_revisions(event_id, captured_at_ms ASC)
    ''');
    await db.execute('''
      CREATE TABLE market_event_reactions (
        reaction_id TEXT NOT NULL PRIMARY KEY,
        reference_kind TEXT NOT NULL,
        reference_id TEXT NOT NULL,
        instrument_id TEXT NOT NULL,
        market_source_id TEXT NOT NULL,
        interval_code TEXT NOT NULL,
        window_start_ms INTEGER NOT NULL,
        window_end_ms INTEGER NOT NULL,
        event_clock_basis TEXT NOT NULL,
        baseline_close_ms INTEGER NOT NULL,
        reaction_close_ms INTEGER NOT NULL,
        start_price REAL NOT NULL,
        end_price REAL NOT NULL,
        observed_return_percent REAL NOT NULL,
        calculated_at_ms INTEGER NOT NULL,
        closed_candle_count INTEGER NOT NULL,
        dataset_digest TEXT NOT NULL,
        UNIQUE(
          reference_kind, reference_id, instrument_id, market_source_id,
          interval_code, window_start_ms, window_end_ms, event_clock_basis,
          dataset_digest
        )
      )
    ''');
    await db.execute('''
      CREATE INDEX idx_market_event_reactions_reference
      ON market_event_reactions(reference_kind, reference_id, calculated_at_ms DESC)
    ''');
    await db.execute('''
      CREATE TABLE research_journal_entries (
        entry_id TEXT NOT NULL PRIMARY KEY,
        entry_kind TEXT NOT NULL,
        created_at_ms INTEGER NOT NULL,
        title TEXT NOT NULL,
        body TEXT NOT NULL,
        instrument_id TEXT,
        market_source_id TEXT,
        strategy_code TEXT,
        model_version_id TEXT,
        reference_kind TEXT,
        reference_id TEXT,
        details_json TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE INDEX idx_research_journal_created
      ON research_journal_entries(created_at_ms DESC)
    ''');
    await db.execute('''
      CREATE INDEX idx_research_journal_market
      ON research_journal_entries(instrument_id, created_at_ms DESC)
    ''');
    await db.execute('''
      CREATE TABLE research_model_versions (
        model_version_id TEXT NOT NULL PRIMARY KEY,
        strategy_code TEXT NOT NULL,
        version_label TEXT NOT NULL,
        role TEXT NOT NULL,
        created_at_ms INTEGER NOT NULL,
        parent_version_id TEXT,
        parameter_digest TEXT,
        dataset_digest TEXT,
        description TEXT NOT NULL,
        last_reviewed_at_ms INTEGER,
        reviewer_id TEXT,
        reviewer_note TEXT
      )
    ''');
    await db.execute('''
      CREATE INDEX idx_research_models_strategy
      ON research_model_versions(strategy_code, created_at_ms DESC)
    ''');
    await db.execute('''
      CREATE TABLE research_model_evaluations (
        evaluation_id TEXT NOT NULL PRIMARY KEY,
        model_version_id TEXT NOT NULL,
        evaluated_at_ms INTEGER NOT NULL,
        validation_fold_count INTEGER NOT NULL,
        closed_trade_count INTEGER NOT NULL,
        net_return_percent REAL NOT NULL,
        maximum_drawdown_percent REAL NOT NULL,
        profit_factor REAL,
        win_rate REAL,
        win_rate_confidence_lower REAL,
        expectancy_confidence_lower REAL,
        benchmark_outperformance_pp REAL,
        untouched_test_start_ms INTEGER NOT NULL,
        untouched_test_end_ms INTEGER NOT NULL,
        untouched_test_closed_trade_count INTEGER NOT NULL,
        untouched_test_net_return_percent REAL,
        report_digest TEXT
      )
    ''');
    await db.execute('''
      CREATE INDEX idx_research_evaluations_model
      ON research_model_evaluations(model_version_id, evaluated_at_ms DESC)
    ''');
    await db.execute('''
      CREATE TABLE research_model_drift_observations (
        observation_id TEXT NOT NULL PRIMARY KEY,
        model_version_id TEXT NOT NULL,
        observed_at_ms INTEGER NOT NULL,
        reference_window_start_ms INTEGER NOT NULL,
        reference_window_end_ms INTEGER NOT NULL,
        recent_window_start_ms INTEGER NOT NULL,
        recent_window_end_ms INTEGER NOT NULL,
        reference_trade_count INTEGER NOT NULL,
        recent_trade_count INTEGER NOT NULL,
        reference_expectancy_quote REAL NOT NULL,
        recent_expectancy_quote REAL NOT NULL,
        expectancy_decline_percent REAL,
        status TEXT NOT NULL,
        reason TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE INDEX idx_model_drift_version
      ON research_model_drift_observations(model_version_id, observed_at_ms DESC)
    ''');
    await db.execute('''
      CREATE TABLE research_model_review_audit (
        review_id INTEGER PRIMARY KEY AUTOINCREMENT,
        model_version_id TEXT NOT NULL,
        reviewed_at_ms INTEGER NOT NULL,
        reviewer_id TEXT NOT NULL,
        previous_role TEXT NOT NULL,
        new_role TEXT NOT NULL,
        reviewer_note TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE INDEX idx_model_review_audit_version
      ON research_model_review_audit(model_version_id, reviewed_at_ms ASC)
    ''');
  }

  Future<bool> saveNewsArticle(NewsArticleRecord article) async {
    article.validate();
    return _database.transaction((transaction) async {
      final rows = await transaction.query(
        'research_news_articles',
        where: 'article_id = ? OR (source_id = ? AND url = ?)',
        whereArgs: [article.articleId, article.sourceId, article.url],
        limit: 2,
      );
      if (rows.length > 1) {
        throw StateError('News URL and article id point to different records.');
      }
      final receivedAt = article.receivedAtUtc.millisecondsSinceEpoch;
      if (rows.isEmpty) {
        await transaction.insert('research_news_articles', {
          'article_id': article.articleId,
          'source_id': article.sourceId,
          'title': article.title,
          'url': article.url,
          'publisher_domain': article.publisherDomain,
          'published_at_ms': article.publishedAtUtc?.millisecondsSinceEpoch,
          'provider_observed_at_ms':
              article.providerObservedAtUtc?.millisecondsSinceEpoch,
          'first_received_at_ms': receivedAt,
          'last_received_at_ms': receivedAt,
          'language': article.language,
          'source_country': article.sourceCountry,
          'metadata_json': article.metadataJson,
        });
        return true;
      }

      final existing = rows.single;
      if (existing['article_id'] != article.articleId ||
          existing['source_id'] != article.sourceId) {
        throw StateError(
          'News article identity conflicts with an existing URL.',
        );
      }
      final lastReceived = existing['last_received_at_ms']! as int;
      await transaction.update(
        'research_news_articles',
        {
          'title': article.title,
          'publisher_domain': article.publisherDomain,
          'published_at_ms': article.publishedAtUtc?.millisecondsSinceEpoch ??
              existing['published_at_ms'],
          'provider_observed_at_ms':
              article.providerObservedAtUtc?.millisecondsSinceEpoch ??
                  existing['provider_observed_at_ms'],
          'last_received_at_ms':
              receivedAt > lastReceived ? receivedAt : lastReceived,
          'language': article.language ?? existing['language'],
          'source_country': article.sourceCountry ?? existing['source_country'],
          'metadata_json': article.metadataJson,
        },
        where: 'article_id = ?',
        whereArgs: [article.articleId],
      );
      return false;
    });
  }

  Future<bool> saveEconomicCalendarEvent(
    EconomicCalendarEventRecord event,
  ) async {
    event.validate();
    return _database.transaction((transaction) async {
      final rows = await transaction.query(
        'economic_calendar_events',
        where: 'event_id = ?',
        whereArgs: [event.eventId],
        limit: 1,
      );
      final receivedAt = event.receivedAtUtc.millisecondsSinceEpoch;
      if (rows.isEmpty) {
        final values = _calendarDatabaseValues(event)
          ..addAll({
            'first_received_at_ms': receivedAt,
            'last_received_at_ms': receivedAt,
          });
        await transaction.insert('economic_calendar_events', values);
        await _recordCalendarRevision(transaction, event);
        return true;
      }

      final existing = rows.single;
      if (existing['source_id'] != event.sourceId) {
        throw StateError(
          'Calendar event id is already assigned to another data source.',
        );
      }
      final changed = _calendarEventChanged(existing, event);
      final lastReceived = existing['last_received_at_ms']! as int;
      final values = _calendarDatabaseValues(event)
        ..addAll({
          'last_received_at_ms':
              receivedAt > lastReceived ? receivedAt : lastReceived,
        });
      await transaction.update(
        'economic_calendar_events',
        values,
        where: 'event_id = ?',
        whereArgs: [event.eventId],
      );
      if (changed) {
        await _recordCalendarRevision(transaction, event);
      }
      return false;
    });
  }

  Future<void> _recordCalendarRevision(
    sqflite.DatabaseExecutor transaction,
    EconomicCalendarEventRecord event,
  ) async {
    final providerUpdate =
        event.providerLastUpdateAtUtc?.millisecondsSinceEpoch;
    final received = event.receivedAtUtc.millisecondsSinceEpoch;
    // Hash every persisted provider field so source/category/precision
    // corrections are recorded as revisions too, not only value changes.
    final signature = jsonEncode(_calendarDatabaseValues(event));
    final digest = sha256.convert(utf8.encode(signature)).toString();
    final revisionId = sha256
        .convert(
          utf8.encode(
            event.sourceId + '|' + event.eventId + '|' +
                providerUpdate.toString() + '|' + digest,
          ),
        )
        .toString();
    await transaction.insert(
      'economic_calendar_revisions',
      {
        'revision_id': revisionId,
        'event_id': event.eventId,
        'source_id': event.sourceId,
        'provider_last_update_ms': providerUpdate,
        'captured_at_ms': received,
        'actual': event.actual,
        'previous': event.previous,
        'forecast': event.forecast,
        'revised': event.revised,
        'importance': event.importance,
        'scheduled_at_ms': event.scheduledAtUtc.millisecondsSinceEpoch,
        'revision_digest': digest,
      },
      conflictAlgorithm: sqflite.ConflictAlgorithm.ignore,
    );
  }

  bool _calendarEventChanged(
    Map<String, Object?> existing,
    EconomicCalendarEventRecord event,
  ) {
    return _calendarDatabaseValues(event).entries.any(
      (entry) => existing[entry.key] != entry.value,
    );
  }

  Map<String, Object?> _calendarDatabaseValues(
    EconomicCalendarEventRecord event,
  ) {
    return {
      'event_id': event.eventId,
      'source_id': event.sourceId,
      'country': event.country,
      'category': event.category,
      'event_name': event.eventName,
      'scheduled_at_ms': event.scheduledAtUtc.millisecondsSinceEpoch,
      'time_precision_code': event.timePrecisionCode,
      'importance': event.importance,
      'currency': event.currency,
      'actual': event.actual,
      'previous': event.previous,
      'forecast': event.forecast,
      'provider_forecast': event.providerForecast,
      'revised': event.revised,
      'unit': event.unit,
      'reference_period': event.referencePeriod,
      'source_name': event.sourceName,
      'source_url': event.sourceUrl,
      'event_url': event.eventUrl,
      'provider_last_update_ms':
          event.providerLastUpdateAtUtc?.millisecondsSinceEpoch,
      'metadata_json': event.metadataJson,
    };
  }

  Future<bool> saveMarketReaction(MarketReactionRecord reaction) async {
    reaction.validate();
    final values = <String, Object?>{
      'reaction_id': reaction.reactionId,
      'reference_kind': reaction.referenceKind.name,
      'reference_id': reaction.referenceId,
      'instrument_id': reaction.instrumentId,
      'market_source_id': reaction.marketSourceId,
      'interval_code': reaction.interval.exchangeCode,
      'window_start_ms': reaction.windowStartUtc.millisecondsSinceEpoch,
      'window_end_ms': reaction.windowEndUtc.millisecondsSinceEpoch,
      'event_clock_basis': reaction.eventClockBasis.name,
      'baseline_close_ms': reaction.baselineCloseAtUtc.millisecondsSinceEpoch,
      'reaction_close_ms': reaction.reactionCloseAtUtc.millisecondsSinceEpoch,
      'start_price': reaction.startPrice,
      'end_price': reaction.endPrice,
      'observed_return_percent': reaction.observedReturnPercent,
      'calculated_at_ms': reaction.calculatedAtUtc.millisecondsSinceEpoch,
      'closed_candle_count': reaction.closedCandleCount,
      'dataset_digest': reaction.datasetDigest,
    };
    return _database.transaction((transaction) async {
      final rows = await transaction.query(
        'market_event_reactions',
        where: '''
          reaction_id = ? OR (
            reference_kind = ? AND reference_id = ? AND instrument_id = ?
            AND market_source_id = ? AND interval_code = ?
            AND window_start_ms = ? AND window_end_ms = ?
            AND event_clock_basis = ? AND dataset_digest = ?
          )
        ''',
        whereArgs: [
          reaction.reactionId,
          reaction.referenceKind.name,
          reaction.referenceId,
          reaction.instrumentId,
          reaction.marketSourceId,
          reaction.interval.exchangeCode,
          reaction.windowStartUtc.millisecondsSinceEpoch,
          reaction.windowEndUtc.millisecondsSinceEpoch,
          reaction.eventClockBasis.name,
          reaction.datasetDigest,
        ],
        limit: 2,
      );
      if (rows.length > 1) {
        throw StateError('Market reaction identity resolves to multiple rows.');
      }
      if (rows.isNotEmpty) {
        final existing = rows.single;
        final identical = values.entries.every(
          (entry) => existing[entry.key] == entry.value,
        );
        if (!identical) {
          throw StateError(
            'Market reaction identity is already bound to different results.',
          );
        }
        return false;
      }
      await transaction.insert('market_event_reactions', values);
      return true;
    });
  }

  Future<bool> saveJournalEntry(ResearchJournalEntry entry) async {
    entry.validate();
    return _database.transaction((transaction) async {
      final rows = await transaction.query(
        'research_journal_entries',
        where: 'entry_id = ?',
        whereArgs: [entry.entryId],
        limit: 1,
      );
      if (rows.isNotEmpty) {
        final row = rows.single;
        final identical = row['entry_kind'] == entry.kind.name &&
            row['created_at_ms'] ==
                entry.createdAtUtc.millisecondsSinceEpoch &&
            row['title'] == entry.title &&
            row['body'] == entry.body &&
            row['instrument_id'] == entry.instrumentId &&
            row['market_source_id'] == entry.marketSourceId &&
            row['strategy_code'] == entry.strategyCode &&
            row['model_version_id'] == entry.modelVersionId &&
            row['reference_kind'] == entry.referenceKind?.name &&
            row['reference_id'] == entry.referenceId &&
            row['details_json'] == entry.detailsJson;
        if (!identical) {
          throw StateError(
            'Journal entry id is already used by another record.',
          );
        }
        return false;
      }
      await transaction.insert('research_journal_entries', {
        'entry_id': entry.entryId,
        'entry_kind': entry.kind.name,
        'created_at_ms': entry.createdAtUtc.millisecondsSinceEpoch,
        'title': entry.title,
        'body': entry.body,
        'instrument_id': entry.instrumentId,
        'market_source_id': entry.marketSourceId,
        'strategy_code': entry.strategyCode,
        'model_version_id': entry.modelVersionId,
        'reference_kind': entry.referenceKind?.name,
        'reference_id': entry.referenceId,
        'details_json': entry.detailsJson,
      });
      return true;
    });
  }

  Future<bool> saveModelVersion(ResearchModelVersionRecord model) async {
    model.validate();
    if (model.role == ResearchModelRole.champion) {
      throw StateError(
        'A Champion must be appointed through an explicit human review audit.',
      );
    }
    return _database.transaction((transaction) async {
      final existing = await transaction.query(
        'research_model_versions',
        where: 'model_version_id = ?',
        whereArgs: [model.modelVersionId],
        limit: 1,
      );
      if (existing.isNotEmpty) {
        final row = existing.single;
        final identityMatches = row['strategy_code'] == model.strategyCode &&
            row['version_label'] == model.versionLabel &&
            row['created_at_ms'] == model.createdAtUtc.millisecondsSinceEpoch &&
            row['parameter_digest'] == model.parameterDigest &&
            row['dataset_digest'] == model.datasetDigest;
        if (!identityMatches) {
          throw StateError(
            'Model version id is already bound to different version metadata.',
          );
        }
        return false;
      }
      await transaction.insert('research_model_versions', {
        'model_version_id': model.modelVersionId,
        'strategy_code': model.strategyCode,
        'version_label': model.versionLabel,
        'role': model.role.name,
        'created_at_ms': model.createdAtUtc.millisecondsSinceEpoch,
        'parent_version_id': model.parentVersionId,
        'parameter_digest': model.parameterDigest,
        'dataset_digest': model.datasetDigest,
        'description': model.description,
      });
      return true;
    });
  }

  /// Changes a model role only when an explicit human review is recorded.
  Future<void> recordHumanModelReview({
    required String modelVersionId,
    required ResearchModelRole newRole,
    required String reviewerId,
    required String reviewerNote,
    required bool explicitHumanApproval,
    required DateTime reviewedAtUtc,
  }) async {
    if (!explicitHumanApproval) {
      throw StateError('Model role changes require explicit human approval.');
    }
    if (reviewerId.trim().isEmpty || reviewerNote.trim().isEmpty) {
      throw ArgumentError('Reviewer identity and note are required.');
    }
    if (!reviewedAtUtc.isUtc) {
      throw ArgumentError.value(reviewedAtUtc, 'reviewedAtUtc');
    }
    await _database.transaction((transaction) async {
      final rows = await transaction.query(
        'research_model_versions',
        where: 'model_version_id = ?',
        whereArgs: [modelVersionId],
        limit: 1,
      );
      if (rows.isEmpty) throw StateError('Unknown model version.');
      final previousRole = ResearchModelRole.values.byName(
        rows.single['role']! as String,
      );
      if (newRole == previousRole) return;

      if (newRole == ResearchModelRole.champion) {
        final strategyCode = rows.single['strategy_code']! as String;
        final currentChampions = await transaction.query(
          'research_model_versions',
          where: 'strategy_code = ? AND role = ? AND model_version_id != ?',
          whereArgs: [
            strategyCode,
            ResearchModelRole.champion.name,
            modelVersionId,
          ],
        );
        for (final champion in currentChampions) {
          const note = 'استُبدل باعتماد بشري موثق للنموذج الجديد.';
          await transaction.update(
            'research_model_versions',
            {
              'role': ResearchModelRole.retired.name,
              'last_reviewed_at_ms': reviewedAtUtc.millisecondsSinceEpoch,
              'reviewer_id': reviewerId,
              'reviewer_note': note,
            },
            where: 'model_version_id = ?',
            whereArgs: [champion['model_version_id']],
          );
          await transaction.insert('research_model_review_audit', {
            'model_version_id': champion['model_version_id'],
            'reviewed_at_ms': reviewedAtUtc.millisecondsSinceEpoch,
            'reviewer_id': reviewerId,
            'previous_role': ResearchModelRole.champion.name,
            'new_role': ResearchModelRole.retired.name,
            'reviewer_note': note,
          });
        }
      }

      await transaction.update(
        'research_model_versions',
        {
          'role': newRole.name,
          'last_reviewed_at_ms': reviewedAtUtc.millisecondsSinceEpoch,
          'reviewer_id': reviewerId,
          'reviewer_note': reviewerNote,
        },
        where: 'model_version_id = ?',
        whereArgs: [modelVersionId],
      );
      await transaction.insert('research_model_review_audit', {
        'model_version_id': modelVersionId,
        'reviewed_at_ms': reviewedAtUtc.millisecondsSinceEpoch,
        'reviewer_id': reviewerId,
        'previous_role': previousRole.name,
        'new_role': newRole.name,
        'reviewer_note': reviewerNote,
      });
    });
  }

  Future<void> saveEvaluation(ResearchEvaluationRecord evaluation) async {
    evaluation.validate();
    final model = await _database.query(
      'research_model_versions',
      columns: ['model_version_id'],
      where: 'model_version_id = ?',
      whereArgs: [evaluation.modelVersionId],
      limit: 1,
    );
    if (model.isEmpty) {
      throw StateError('Evaluation refers to an unknown model.');
    }
    await _database.insert(
      'research_model_evaluations',
      {
        'evaluation_id': evaluation.evaluationId,
        'model_version_id': evaluation.modelVersionId,
        'evaluated_at_ms': evaluation.evaluatedAtUtc.millisecondsSinceEpoch,
        'validation_fold_count': evaluation.validationFoldCount,
        'closed_trade_count': evaluation.closedTradeCount,
        'net_return_percent': evaluation.netReturnPercent,
        'maximum_drawdown_percent': evaluation.maximumDrawdownPercent,
        'profit_factor': evaluation.profitFactor,
        'win_rate': evaluation.winRate,
        'win_rate_confidence_lower': evaluation.winRateConfidenceLower,
        'expectancy_confidence_lower': evaluation.expectancyConfidenceLower,
        'benchmark_outperformance_pp':
            evaluation.benchmarkOutperformancePercentagePoints,
        'untouched_test_start_ms':
            evaluation.untouchedTestStartUtc.millisecondsSinceEpoch,
        'untouched_test_end_ms':
            evaluation.untouchedTestEndUtc.millisecondsSinceEpoch,
        'untouched_test_closed_trade_count':
            evaluation.untouchedTestClosedTradeCount,
        'untouched_test_net_return_percent':
            evaluation.untouchedTestNetReturnPercent,
        'report_digest': evaluation.reportDigest,
      },
    );
  }

  Future<void> saveDriftObservation(ModelDriftObservation observation) async {
    observation.validate();
    final model = await _database.query(
      'research_model_versions',
      columns: ['model_version_id'],
      where: 'model_version_id = ?',
      whereArgs: [observation.modelVersionId],
      limit: 1,
    );
    if (model.isEmpty) {
      throw StateError('Drift record refers to an unknown model.');
    }
    await _database.insert(
      'research_model_drift_observations',
      {
        'observation_id': observation.observationId,
        'model_version_id': observation.modelVersionId,
        'observed_at_ms': observation.observedAtUtc.millisecondsSinceEpoch,
        'reference_window_start_ms':
            observation.referenceWindowStartUtc.millisecondsSinceEpoch,
        'reference_window_end_ms':
            observation.referenceWindowEndUtc.millisecondsSinceEpoch,
        'recent_window_start_ms':
            observation.recentWindowStartUtc.millisecondsSinceEpoch,
        'recent_window_end_ms':
            observation.recentWindowEndUtc.millisecondsSinceEpoch,
        'reference_trade_count': observation.referenceTradeCount,
        'recent_trade_count': observation.recentTradeCount,
        'reference_expectancy_quote': observation.referenceExpectancyQuote,
        'recent_expectancy_quote': observation.recentExpectancyQuote,
        'expectancy_decline_percent': observation.expectancyDeclinePercent,
        'status': observation.status.name,
        'reason': observation.reason,
      },
    );
  }

  Future<List<NewsArticleRecord>> loadLatestNewsArticles({
    int limit = 100,
  }) async {
    _validateLimit(limit);
    final rows = await _database.query(
      'research_news_articles',
      orderBy: 'last_received_at_ms DESC',
      limit: limit,
    );
    return List.unmodifiable(rows.map(NewsArticleRecord.fromDatabase));
  }

  Future<List<EconomicCalendarEventRecord>> loadCalendarEvents({
    required DateTime startUtc,
    required DateTime endUtc,
    int limit = 500,
  }) async {
    _validateLimit(limit);
    if (!startUtc.isUtc || !endUtc.isUtc || !endUtc.isAfter(startUtc)) {
      throw ArgumentError('Calendar query range must be a valid UTC interval.');
    }
    final rows = await _database.query(
      'economic_calendar_events',
      where: 'scheduled_at_ms >= ? AND scheduled_at_ms < ?',
      whereArgs: [
        startUtc.millisecondsSinceEpoch,
        endUtc.millisecondsSinceEpoch,
      ],
      orderBy: 'scheduled_at_ms ASC, importance DESC',
      limit: limit,
    );
    return List.unmodifiable(
      rows.map(EconomicCalendarEventRecord.fromDatabase),
    );
  }

  Future<List<ResearchJournalEntry>> loadJournalEntries({
    ResearchJournalEntryKind? kind,
    String? instrumentId,
    int limit = 100,
  }) async {
    _validateLimit(limit);
    final clauses = <String>[];
    final args = <Object?>[];
    if (kind != null) {
      clauses.add('entry_kind = ?');
      args.add(kind.name);
    }
    if (instrumentId != null) {
      clauses.add('instrument_id = ?');
      args.add(instrumentId);
    }
    final rows = await _database.query(
      'research_journal_entries',
      where: clauses.isEmpty ? null : clauses.join(' AND '),
      whereArgs: clauses.isEmpty ? null : args,
      orderBy: 'created_at_ms DESC',
      limit: limit,
    );
    return List.unmodifiable(rows.map(ResearchJournalEntry.fromDatabase));
  }

  Future<List<ResearchModelVersionRecord>> loadModelVersions({
    String? strategyCode,
    int limit = 100,
  }) async {
    _validateLimit(limit);
    final rows = await _database.query(
      'research_model_versions',
      where: strategyCode == null ? null : 'strategy_code = ?',
      whereArgs: strategyCode == null ? null : [strategyCode],
      orderBy: 'created_at_ms DESC',
      limit: limit,
    );
    return List.unmodifiable(rows.map(ResearchModelVersionRecord.fromDatabase));
  }

  Future<List<ResearchEvaluationRecord>> loadLatestEvaluations({
    String? modelVersionId,
    int limit = 100,
  }) async {
    _validateLimit(limit);
    final rows = await _database.query(
      'research_model_evaluations',
      where: modelVersionId == null ? null : 'model_version_id = ?',
      whereArgs: modelVersionId == null ? null : [modelVersionId],
      orderBy: 'evaluated_at_ms DESC',
      limit: limit,
    );
    return List.unmodifiable(rows.map(ResearchEvaluationRecord.fromDatabase));
  }

  Future<List<ModelDriftObservation>> loadLatestDriftObservations({
    String? modelVersionId,
    int limit = 100,
  }) async {
    _validateLimit(limit);
    final rows = await _database.query(
      'research_model_drift_observations',
      where: modelVersionId == null ? null : 'model_version_id = ?',
      whereArgs: modelVersionId == null ? null : [modelVersionId],
      orderBy: 'observed_at_ms DESC',
      limit: limit,
    );
    return List.unmodifiable(rows.map(ModelDriftObservation.fromDatabase));
  }

  Future<int> countNewsArticles() async => _countRows('research_news_articles');

  Future<int> countCalendarEvents() async =>
      _countRows('economic_calendar_events');

  Future<int> countJournalEntries() async =>
      _countRows('research_journal_entries');

  Future<int> countResearchEvaluations() async =>
      _countRows('research_model_evaluations');

  Future<int> countDriftObservations() async =>
      _countRows('research_model_drift_observations');

  Future<int> _countRows(String table) async {
    const allowed = {
      'research_news_articles',
      'economic_calendar_events',
      'research_journal_entries',
      'research_model_evaluations',
      'research_model_drift_observations',
    };
    if (!allowed.contains(table)) throw ArgumentError.value(table, 'table');
    final rows = await _database.rawQuery(
      'SELECT COUNT(*) AS count FROM $table',
    );
    return (rows.single['count']! as num).toInt();
  }

  Future<int> countCalendarRevisions(String eventId) async {
    final rows = await _database.rawQuery(
      'SELECT COUNT(*) AS count FROM economic_calendar_revisions WHERE event_id = ?',
      [eventId],
    );
    return (rows.single['count']! as num).toInt();
  }

  Future<int> countMarketReactions() async {
    final rows = await _database.rawQuery(
      'SELECT COUNT(*) AS count FROM market_event_reactions',
    );
    return (rows.single['count']! as num).toInt();
  }

  Future<int> countHumanReviewAudits(String modelVersionId) async {
    final rows = await _database.rawQuery(
      'SELECT COUNT(*) AS count FROM research_model_review_audit WHERE model_version_id = ?',
      [modelVersionId],
    );
    return (rows.single['count']! as num).toInt();
  }

  static const _backupFormat = 'ORBIT_RESEARCH_BACKUP';
  static const _backupVersion = 1;
  static const _maximumBackupCharacters = 32 * 1024 * 1024;

  static const List<String> _backupTables = [
    'research_news_articles',
    'economic_calendar_events',
    'economic_calendar_revisions',
    'market_event_reactions',
    'research_model_versions',
    'research_journal_entries',
    'research_model_evaluations',
    'research_model_drift_observations',
    'research_model_review_audit',
  ];

  static const Map<String, String> _backupPrimaryKeys = {
    'research_news_articles': 'article_id',
    'economic_calendar_events': 'event_id',
    'economic_calendar_revisions': 'revision_id',
    'market_event_reactions': 'reaction_id',
    'research_model_versions': 'model_version_id',
    'research_journal_entries': 'entry_id',
    'research_model_evaluations': 'evaluation_id',
    'research_model_drift_observations': 'observation_id',
    'research_model_review_audit': 'review_id',
  };

  /// Exports all research records without touching the market candle archive.
  ///
  /// The deterministic payload order and SHA-256 digest make corruption and
  /// incompatible formats detectable before any import transaction begins.
  Future<String> exportBackupJson({DateTime? exportedAtUtc}) async {
    final exportedAt = exportedAtUtc ?? DateTime.now().toUtc();
    if (!exportedAt.isUtc) {
      throw ArgumentError.value(exportedAt, 'exportedAtUtc', 'Must be UTC.');
    }
    final version = await schemaVersion;
    if (version != 1) {
      throw StateError('Unsupported research database version: $version.');
    }

    final tableData = <String, Object?>{};
    for (final table in _backupTables) {
      final rows = await _database.query(table);
      tableData[table] = rows
          .map((row) => Map<String, Object?>.from(row))
          .toList(growable: false);
    }

    final payload = <String, Object?>{
      'format': _backupFormat,
      'backupVersion': _backupVersion,
      'schemaVersion': version,
      'exportedAtUtc': exportedAt.toIso8601String(),
      'tables': tableData,
    };
    final digest = sha256.convert(utf8.encode(jsonEncode(payload))).toString();
    final backup = <String, Object?>{
      ...payload,
      'sha256': digest,
    };
    final encoded = jsonEncode(backup);
    if (encoded.length > _maximumBackupCharacters) {
      throw StateError('Research backup exceeds the configured size limit.');
    }
    return encoded;
  }

  /// Merges a verified backup into the current research store.
  ///
  /// Existing identical rows are left untouched. Conflicting primary-key
  /// records abort the entire transaction rather than silently overwrite
  /// local user records or model governance decisions.
  Future<ResearchBackupImportReport> importBackupJson(String encoded) async {
    if (encoded.isEmpty || encoded.length > _maximumBackupCharacters) {
      throw FormatException('Research backup is empty or exceeds size limits.');
    }
    final decoded = jsonDecode(encoded);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Research backup must be a JSON object.');
    }
    if (decoded['format'] != _backupFormat ||
        decoded['backupVersion'] != _backupVersion ||
        decoded['schemaVersion'] != 1) {
      throw const FormatException('Unsupported research backup format/version.');
    }
    final recordedDigest = decoded['sha256'];
    if (recordedDigest is! String ||
        !RegExp(r'^[0-9a-f]{64}$').hasMatch(recordedDigest)) {
      throw const FormatException('Research backup SHA-256 is missing or invalid.');
    }
    final payload = Map<String, dynamic>.from(decoded)..remove('sha256');
    final computedDigest =
        sha256.convert(utf8.encode(jsonEncode(payload))).toString();
    if (computedDigest != recordedDigest) {
      throw const FormatException('Research backup integrity check failed.');
    }

    final exportedAt = DateTime.tryParse(decoded['exportedAtUtc'] as String? ?? '');
    if (exportedAt == null || !exportedAt.isUtc) {
      throw const FormatException('Research backup export timestamp is invalid.');
    }
    final rawTables = decoded['tables'];
    if (rawTables is! Map<String, dynamic>) {
      throw const FormatException('Research backup tables are invalid.');
    }
    if (rawTables.length != _backupTables.length ||
        _backupTables.any((table) => !rawTables.containsKey(table))) {
      throw const FormatException('Research backup table set does not match schema v1.');
    }

    final validatedTables = <String, List<Map<String, Object?>>>{};
    for (final table in _backupTables) {
      final rawRows = rawTables[table];
      if (rawRows is! List) {
        throw FormatException('Backup table $table must contain a list.');
      }
      final rows = <Map<String, Object?>>[];
      for (final rawRow in rawRows) {
        if (rawRow is! Map) {
          throw FormatException('Backup row in $table is invalid.');
        }
        final row = <String, Object?>{};
        for (final entry in rawRow.entries) {
          if (entry.key is! String ||
              !(entry.value == null ||
                  entry.value is String ||
                  entry.value is num ||
                  entry.value is bool)) {
            throw FormatException('Backup field in $table has an invalid type.');
          }
          row[entry.key as String] = entry.value;
        }
        final key = _backupPrimaryKeys[table]!;
        if (!row.containsKey(key) || row[key] == null) {
          throw FormatException('Backup row in $table has no primary key.');
        }
        rows.add(row);
      }
      validatedTables[table] = List.unmodifiable(rows);
    }

    var imported = 0;
    var unchanged = 0;
    final tableCounts = <String, int>{};

    await _database.transaction((transaction) async {
      for (final table in _backupTables) {
        final key = _backupPrimaryKeys[table]!;
        var tableImported = 0;
        for (final row in validatedTables[table]!) {
          final existingRows = await transaction.query(
            table,
            where: '$key = ?',
            whereArgs: [row[key]],
            limit: 1,
          );
          if (existingRows.isNotEmpty) {
            final existing = existingRows.single;
            final identical = row.entries.every(
              (entry) => existing.containsKey(entry.key) &&
                  existing[entry.key] == entry.value,
            );
            if (identical) {
              unchanged++;
              continue;
            }

            // AUTOINCREMENT audit rows may have overlapping local ids after
            // two devices recorded independent human reviews. Preserve the
            // audit content with a new local id rather than dropping it.
            if (table == 'research_model_review_audit') {
              final auditRow = Map<String, Object?>.from(row)
                ..remove('review_id');
              await transaction.insert(table, auditRow);
              imported++;
              tableImported++;
              continue;
            }

            throw StateError(
              'Research backup conflicts with an existing $table primary key.',
            );
          }

          await transaction.insert(table, row);
          imported++;
          tableImported++;
        }
        tableCounts[table] = tableImported;
      }

      final invalidChampions = await transaction.rawQuery('''
        SELECT model.model_version_id
        FROM research_model_versions AS model
        WHERE model.role = ?
          AND NOT EXISTS (
            SELECT 1 FROM research_model_review_audit AS audit
            WHERE audit.model_version_id = model.model_version_id
              AND audit.new_role = ?
          )
      ''', ['champion', 'champion']);
      if (invalidChampions.isNotEmpty) {
        throw StateError(
          'Research backup contains a Champion without a human review audit.',
        );
      }
    });

    return ResearchBackupImportReport(
      importedRecords: imported,
      unchangedRecords: unchanged,
      tableCounts: Map.unmodifiable(tableCounts),
    );
  }

  static void _validateLimit(int limit) {
    if (limit < 1 || limit > 1000) {
      throw ArgumentError.value(
        limit,
        'limit',
        'Must be between 1 and 1000.',
      );
    }
  }

  Future<void> close() => _database.close();
}
).hasMatch(recordedDigest)) {
      throw const FormatException('Research backup SHA-256 is missing or invalid.');
    }
    final payload = Map<String, dynamic>.from(decoded)..remove('sha256');
    final computedDigest =
        sha256.convert(utf8.encode(jsonEncode(payload))).toString();
    if (computedDigest != recordedDigest) {
      throw const FormatException('Research backup integrity check failed.');
    }

    final exportedAt = DateTime.tryParse(decoded['exportedAtUtc'] as String? ?? '');
    if (exportedAt == null || !exportedAt.isUtc) {
      throw const FormatException('Research backup export timestamp is invalid.');
    }
    final rawTables = decoded['tables'];
    if (rawTables is! Map<String, dynamic>) {
      throw const FormatException('Research backup tables are invalid.');
    }
    if (rawTables.length != _backupTables.length ||
        _backupTables.any((table) => !rawTables.containsKey(table))) {
      throw const FormatException('Research backup table set does not match schema v1.');
    }

    final validatedTables = <String, List<Map<String, Object?>>>{};
    for (final table in _backupTables) {
      final rawRows = rawTables[table];
      if (rawRows is! List) {
        throw FormatException('Backup table $table must contain a list.');
      }
      final rows = <Map<String, Object?>>[];
      for (final rawRow in rawRows) {
        if (rawRow is! Map) {
          throw FormatException('Backup row in $table is invalid.');
        }
        final row = <String, Object?>{};
        for (final entry in rawRow.entries) {
          if (entry.key is! String ||
              !(entry.value == null ||
                  entry.value is String ||
                  entry.value is num ||
                  entry.value is bool)) {
            throw FormatException('Backup field in $table has an invalid type.');
          }
          row[entry.key as String] = entry.value;
        }
        final key = _backupPrimaryKeys[table]!;
        if (!row.containsKey(key) || row[key] == null) {
          throw FormatException('Backup row in $table has no primary key.');
        }
        rows.add(row);
      }
      validatedTables[table] = List.unmodifiable(rows);
    }

    var imported = 0;
    var unchanged = 0;
    final tableCounts = <String, int>{};

    await _database.transaction((transaction) async {
      for (final table in _backupTables) {
        final key = _backupPrimaryKeys[table]!;
        var tableImported = 0;
        for (final row in validatedTables[table]!) {
          final existingRows = await transaction.query(
            table,
            where: '$key = ?',
            whereArgs: [row[key]],
            limit: 1,
          );
          if (existingRows.isNotEmpty) {
            final existing = existingRows.single;
            final identical = row.entries.every(
              (entry) => existing.containsKey(entry.key) &&
                  existing[entry.key] == entry.value,
            );
            if (identical) {
              unchanged++;
              continue;
            }

            // AUTOINCREMENT audit rows may have overlapping local ids after
            // two devices recorded independent human reviews. Preserve the
            // audit content with a new local id rather than dropping it.
            if (table == 'research_model_review_audit') {
              final auditRow = Map<String, Object?>.from(row)
                ..remove('review_id');
              await transaction.insert(table, auditRow);
              imported++;
              tableImported++;
              continue;
            }

            throw StateError(
              'Research backup conflicts with an existing $table primary key.',
            );
          }

          await transaction.insert(table, row);
          imported++;
          tableImported++;
        }
        tableCounts[table] = tableImported;
      }

      final invalidChampions = await transaction.rawQuery('''
        SELECT model.model_version_id
        FROM research_model_versions AS model
        WHERE model.role = ?
          AND NOT EXISTS (
            SELECT 1 FROM research_model_review_audit AS audit
            WHERE audit.model_version_id = model.model_version_id
              AND audit.new_role = ?
          )
      ''', ['champion', 'champion']);
      if (invalidChampions.isNotEmpty) {
        throw StateError(
          'Research backup contains a Champion without a human review audit.',
        );
      }
    });

    return ResearchBackupImportReport(
      importedRecords: imported,
      unchangedRecords: unchanged,
      tableCounts: Map.unmodifiable(tableCounts),
    );
  }

  static void _validateLimit(int limit) {
    if (limit < 1 || limit > 1000) {
      throw ArgumentError.value(
        limit,
        'limit',
        'Must be between 1 and 1000.',
      );
    }
  }

  Future<void> close() => _database.close();
}
