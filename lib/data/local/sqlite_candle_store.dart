import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' as sqflite;

import '../../domain/market/candle.dart';
import '../../domain/market/candle_storage_snapshot.dart';
import '../../domain/market/market_interval.dart';
import '../../domain/market/market_quote.dart';
import '../../domain/market/market_catalog.dart';
import '../../domain/market/local_backup_import_report.dart';
import '../../domain/market/strategy_assessment.dart';
import '../../domain/market/strategy_candidate_record.dart';
import '../../domain/market/strategy_lifecycle_evaluator.dart';

class SqliteCandleStore {
  static const _maximumBackupRecordCharacters = 64 * 1024;

  SqliteCandleStore._(this._database, this._supportsConditionalUpsert);

  final sqflite.Database _database;
  final bool _supportsConditionalUpsert;

  /// SQLite schema version configured by the database migrations.
  Future<int> get schemaVersion async {
    final rows = await _database.rawQuery('PRAGMA user_version');
    if (rows.isEmpty || rows.single.isEmpty) {
      throw const FormatException('SQLite did not return its schema version.');
    }
    final value = rows.single.values.single;
    if (value is! num) {
      throw const FormatException('SQLite returned an invalid schema version.');
    }
    return value.toInt();
  }

  /// Opens the app database.
  ///
  /// [factory] and [databasePath] are injectable so the exact SQLite schema
  /// and persistence behavior can be tested without an Android device.
  static Future<SqliteCandleStore> open({
    sqflite.DatabaseFactory? factory,
    String? databasePath,
  }) async {
    final selectedFactory = factory ?? sqflite.databaseFactory;
    final resolvedPath = databasePath ??
        p.join(await sqflite.getDatabasesPath(), 'orbit_ai.db');

    final database = await selectedFactory.openDatabase(
      resolvedPath,
      options: sqflite.OpenDatabaseOptions(
        version: 7,
        onCreate: (db, version) async {
          await _createCandleSchema(db);
          await _createSyncStateSchema(db);
          await _createStrategyCandidateSchema(db);
          await _createMarketQuoteSchema(db);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) await _createSyncStateSchema(db);
          if (oldVersion < 3) await _migrateInstrumentMetadata(db);
          if (oldVersion < 4) await _migrateSourceAwareIdentity(db);
          if (oldVersion < 5) {
            await _createStrategyCandidateSchema(db);
          } else if (oldVersion < 6) {
            await _migrateStrategyCandidateSchemaV6(db);
          }
          if (oldVersion < 7) await _createMarketQuoteSchema(db);
        },
      ),
    );

    var supportsConditionalUpsert = false;
    try {
      final rows = await database.rawQuery(
        'SELECT sqlite_version() AS version',
      );
      final version = rows.first['version'];
      if (version is String) {
        supportsConditionalUpsert = _sqliteSupportsConditionalUpsert(version);
      }
    } catch (_) {
      // Older or restricted SQLite builds retain the compatible two-step path.
    }

    return SqliteCandleStore._(database, supportsConditionalUpsert);
  }

  static bool _sqliteSupportsConditionalUpsert(String version) {
    final parts = version.split('.');
    if (parts.length < 3) return false;
    final major = int.tryParse(parts[0]);
    final minor = int.tryParse(parts[1]);
    final patch = int.tryParse(parts[2]);
    if (major == null || minor == null || patch == null) return false;
    if (major != 3) return major > 3;
    if (minor != 24) return minor > 24;
    return patch >= 0;
  }

  static Future<void> _createCandleSchema(
    sqflite.DatabaseExecutor db,
  ) async {
    await db.execute('''
      CREATE TABLE market_candles (
        symbol TEXT NOT NULL,
        instrument_id TEXT NOT NULL,
        transport TEXT NOT NULL,
        interval_code TEXT NOT NULL,
        open_time_ms INTEGER NOT NULL,
        close_time_ms INTEGER NOT NULL,
        open REAL NOT NULL,
        high REAL NOT NULL,
        low REAL NOT NULL,
        close REAL NOT NULL,
        volume REAL NOT NULL,
        is_closed INTEGER NOT NULL,
        event_time_ms INTEGER NOT NULL,
        received_at_ms INTEGER NOT NULL,
        processed_at_ms INTEGER NOT NULL,
        source_clock_offset_ms INTEGER NOT NULL DEFAULT 0,
        source_id TEXT NOT NULL,
        PRIMARY KEY (instrument_id, source_id, interval_code, open_time_ms)
      )
    ''');
    await db.execute('''
      CREATE INDEX idx_market_candles_recent
      ON market_candles(symbol, interval_code, open_time_ms DESC)
    ''');
    await db.execute('''
      CREATE INDEX idx_market_candles_instrument_recent
      ON market_candles(instrument_id, source_id, interval_code, open_time_ms DESC)
    ''');
  }

  static Future<void> _migrateInstrumentMetadata(
    sqflite.DatabaseExecutor db,
  ) async {
    await db.execute("ALTER TABLE market_candles ADD COLUMN instrument_id TEXT NOT NULL DEFAULT ''");
    await db.execute("ALTER TABLE market_candles ADD COLUMN transport TEXT NOT NULL DEFAULT 'rest'");
    await db.execute("""
      UPDATE market_candles
      SET instrument_id = CASE
        WHEN symbol = 'BTCUSDT' THEN 'crypto.spot.binance.BTC.USDT'
        ELSE 'legacy.' || lower(symbol)
      END
      WHERE instrument_id = ''
    """);
    await db.execute("""
      UPDATE market_candles
      SET transport = CASE WHEN source_id LIKE '%_ws'
        THEN 'websocket' ELSE 'rest' END
    """);
    await db.execute("""
      UPDATE market_candles
      SET source_id = CASE
        WHEN source_id LIKE '%_ws' THEN substr(source_id, 1, length(source_id) - 3)
        WHEN source_id LIKE '%_rest' THEN substr(source_id, 1, length(source_id) - 5)
        ELSE source_id
      END
    """);
    await db.execute("""
      UPDATE market_candles
      SET source_id = 'binance_spot_public'
      WHERE source_id IN ('binance_public', 'binance_spot')
    """);
    await db.execute('''
      CREATE INDEX idx_market_candles_instrument_recent
      ON market_candles(instrument_id, interval_code, open_time_ms DESC)
    ''');
  }

  /// Rebuilds v3 tables around canonical instrument/source identity.
  ///
  /// Every candle is copied. If an old cursor covered exactly one identity,
  /// it is preserved. When several identities share the old symbol/interval,
  /// each restarts from its own earliest retained candle to avoid skipping
  /// data whose source-specific history cannot be proven complete.
  static Future<void> _migrateSourceAwareIdentity(
    sqflite.DatabaseExecutor db,
  ) async {
    await db.execute('DROP INDEX IF EXISTS idx_market_candles_recent');
    await db.execute('DROP INDEX IF EXISTS idx_market_candles_instrument_recent');
    await db.execute('ALTER TABLE market_candles RENAME TO market_candles_v3');
    await _createCandleSchema(db);
    await db.execute('''
      INSERT INTO market_candles (
        symbol, instrument_id, transport, interval_code, open_time_ms,
        close_time_ms, open, high, low, close, volume, is_closed,
        event_time_ms, received_at_ms, processed_at_ms,
        source_clock_offset_ms, source_id
      )
      SELECT
        symbol, instrument_id, transport, interval_code, open_time_ms,
        close_time_ms, open, high, low, close, volume, is_closed,
        event_time_ms, received_at_ms, processed_at_ms,
        source_clock_offset_ms, source_id
      FROM market_candles_v3
    ''');
    await db.execute("""
      UPDATE market_candles
      SET source_id = 'binance_spot_public'
      WHERE source_id IN ('binance_public', 'binance_spot')
    """);
    await db.execute('DROP TABLE market_candles_v3');

    await db.execute(
      'ALTER TABLE market_sync_state RENAME TO market_sync_state_v3',
    );
    await _createSyncStateSchema(db);
    await db.execute('''
      INSERT OR IGNORE INTO market_sync_state (
        symbol, instrument_id, source_id, interval_code,
        resume_open_time_ms, updated_at_ms
      )
      SELECT
        legacy.symbol,
        candles.instrument_id,
        candles.source_id,
        legacy.interval_code,
        CASE
          WHEN (
            SELECT COUNT(*)
            FROM (
              SELECT DISTINCT instrument_id, source_id
              FROM market_candles
              WHERE symbol = legacy.symbol
                AND interval_code = legacy.interval_code
            )
          ) = 1
          THEN legacy.resume_open_time_ms
          ELSE COALESCE(
            (
              SELECT MIN(scoped.open_time_ms)
              FROM market_candles AS scoped
              WHERE scoped.symbol = legacy.symbol
                AND scoped.interval_code = legacy.interval_code
                AND scoped.instrument_id = candles.instrument_id
                AND scoped.source_id = candles.source_id
            ),
            legacy.resume_open_time_ms
          )
        END,
        legacy.updated_at_ms
      FROM market_sync_state_v3 AS legacy
      INNER JOIN (
        SELECT DISTINCT symbol, instrument_id, source_id, interval_code
        FROM market_candles
      ) AS candles
        ON candles.symbol = legacy.symbol
       AND candles.interval_code = legacy.interval_code
    ''');
    await db.execute('''
      INSERT OR IGNORE INTO market_sync_state (
        symbol, instrument_id, source_id, interval_code,
        resume_open_time_ms, updated_at_ms
      )
      SELECT
        legacy.symbol,
        CASE
          WHEN legacy.symbol = 'BTCUSDT'
            THEN 'crypto.spot.binance.BTC.USDT'
          ELSE 'legacy.' || lower(legacy.symbol)
        END,
        'legacy.unknown',
        legacy.interval_code,
        legacy.resume_open_time_ms,
        legacy.updated_at_ms
      FROM market_sync_state_v3 AS legacy
      WHERE NOT EXISTS (
        SELECT 1
        FROM market_sync_state AS current
        WHERE current.symbol = legacy.symbol
          AND current.interval_code = legacy.interval_code
      )
    ''');
    await db.execute('DROP TABLE market_sync_state_v3');
  }

  static Future<void> _createSyncStateSchema(
    sqflite.DatabaseExecutor db,
  ) async {
    await db.execute('''
      CREATE TABLE market_sync_state (
        symbol TEXT NOT NULL,
        instrument_id TEXT NOT NULL,
        source_id TEXT NOT NULL,
        interval_code TEXT NOT NULL,
        resume_open_time_ms INTEGER NOT NULL,
        updated_at_ms INTEGER NOT NULL,
        PRIMARY KEY (instrument_id, source_id, interval_code)
      )
    ''');
  }

  static Future<void> _createStrategyCandidateSchema(
    sqflite.DatabaseExecutor db,
  ) async {
    await db.execute('''
      CREATE TABLE strategy_candidates (
        candidate_id TEXT NOT NULL PRIMARY KEY,
        symbol TEXT NOT NULL,
        instrument_id TEXT NOT NULL,
        source_id TEXT NOT NULL,
        strategy_code TEXT NOT NULL,
        interval_code TEXT NOT NULL,
        direction TEXT NOT NULL,
        candidate_status TEXT NOT NULL,
        created_at_ms INTEGER NOT NULL,
        valid_until_ms INTEGER NOT NULL,
        updated_at_ms INTEGER NOT NULL,
        last_evaluated_at_ms INTEGER,
        latest_closed_candle_at_ms INTEGER,
        entry_reached_at_ms INTEGER,
        outcome_status TEXT,
        reference_entry_price REAL NOT NULL,
        entry_zone_lower_bound REAL NOT NULL,
        entry_zone_upper_bound REAL NOT NULL,
        stop_loss REAL NOT NULL,
        risk_distance REAL NOT NULL,
        risk_distance_atr REAL NOT NULL,
        targets_json TEXT NOT NULL,
        evidence_json TEXT NOT NULL,
        reason TEXT NOT NULL,
        latest_price REAL,
        reached_target_multiple_r REAL,
        reached_target_price REAL
      )
    ''');
    await db.execute('''
      CREATE INDEX idx_strategy_candidates_scope
      ON strategy_candidates(
        instrument_id, source_id, interval_code, candidate_status, updated_at_ms DESC
      )
    ''');
    await db.execute('''
      CREATE TABLE strategy_candidate_events (
        event_id INTEGER PRIMARY KEY AUTOINCREMENT,
        candidate_id TEXT NOT NULL,
        event_type TEXT NOT NULL,
        from_status TEXT,
        to_status TEXT NOT NULL,
        evaluated_at_ms INTEGER NOT NULL,
        latest_price REAL,
        latest_closed_candle_at_ms INTEGER,
        reason TEXT NOT NULL,
        reached_target_multiple_r REAL,
        reached_target_price REAL
      )
    ''');
    await db.execute('''
      CREATE INDEX idx_strategy_candidate_events_candidate
      ON strategy_candidate_events(candidate_id, event_id ASC)
    ''');
  }

  static Future<void> _migrateStrategyCandidateSchemaV6(
    sqflite.DatabaseExecutor db,
  ) async {
    await db.execute(
      'ALTER TABLE strategy_candidates ADD COLUMN entry_reached_at_ms INTEGER',
    );
    await db.execute(
      'ALTER TABLE strategy_candidates ADD COLUMN outcome_status TEXT',
    );
    await db.execute(
      'ALTER TABLE strategy_candidates '
      'ADD COLUMN entry_zone_lower_bound REAL NOT NULL DEFAULT 0',
    );
    await db.execute(
      'ALTER TABLE strategy_candidates '
      'ADD COLUMN entry_zone_upper_bound REAL NOT NULL DEFAULT 0',
    );
    await db.execute('''
      UPDATE strategy_candidates
      SET entry_zone_lower_bound = reference_entry_price,
          entry_zone_upper_bound = reference_entry_price
      WHERE entry_zone_lower_bound = 0 OR entry_zone_upper_bound = 0
    ''');
  }

  static Future<void> _createMarketQuoteSchema(
    sqflite.DatabaseExecutor db,
  ) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS market_latest_quotes (
        instrument_id TEXT NOT NULL,
        source_id TEXT NOT NULL,
        symbol TEXT NOT NULL,
        bid REAL NOT NULL,
        ask REAL NOT NULL,
        as_of_ms INTEGER NOT NULL,
        received_at_ms INTEGER NOT NULL,
        is_live INTEGER NOT NULL DEFAULT 0,
        PRIMARY KEY (instrument_id, source_id)
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_market_latest_quotes_symbol
      ON market_latest_quotes(symbol, as_of_ms DESC)
    ''');
  }

  Future<Map<String, String>?> _resolveIdentity({
    required String symbol,
    String? instrumentId,
    String? sourceId,
  }) async {
    if ((instrumentId == null) != (sourceId == null)) {
      throw ArgumentError(
        'instrumentId and sourceId must be provided together.',
      );
    }
    if (instrumentId != null) {
      if (instrumentId.isEmpty || sourceId!.isEmpty) {
        throw ArgumentError(
          'Instrument and source identifiers cannot be empty.',
        );
      }
      return {
        'instrument_id': instrumentId,
        'source_id': sourceId,
      };
    }

    final identities = await _database.rawQuery(
      '''
        SELECT instrument_id, source_id
        FROM (
          SELECT instrument_id, source_id
          FROM market_candles
          WHERE symbol = ?
          UNION
          SELECT instrument_id, source_id
          FROM market_sync_state
          WHERE symbol = ?
        )
        LIMIT 2
      ''',
      [symbol, symbol],
    );
    if (identities.length > 1) {
      throw StateError(
        'This symbol has multiple instrument/source datasets. '
        'Specify instrumentId and sourceId to avoid mixing market data.',
      );
    }
    if (identities.isEmpty) return null;
    return {
      'instrument_id': identities.single['instrument_id']! as String,
      'source_id': identities.single['source_id']! as String,
    };
  }

  static void _appendIdentityFilter(
    List<String> clauses,
    List<Object?> args, {
    String? instrumentId,
    String? sourceId,
  }) {
    if ((instrumentId == null) != (sourceId == null)) {
      throw ArgumentError(
        'instrumentId and sourceId must be provided together.',
      );
    }
    if (instrumentId != null) {
      if (instrumentId.isEmpty || sourceId!.isEmpty) {
        throw ArgumentError(
          'Instrument and source identifiers cannot be empty.',
        );
      }
      clauses.add('instrument_id = ?');
      args.add(instrumentId);
      clauses.add('source_id = ?');
      args.add(sourceId);
    }
  }

  /// Stores the newest Bid/Ask snapshot for an instrument/source pair.
  ///
  /// The table is intentionally bounded to one row per instrument and source.
  /// Stale observations cannot overwrite a newer source timestamp.
  Future<bool> saveLatestQuote({
    required MarketInstrument instrument,
    required MarketQuote quote,
  }) async {
    instrument.validate();
    quote.validateAgainst(instrument);
    return _database.transaction((transaction) async {
      final existing = await transaction.query(
        'market_latest_quotes',
        where: 'instrument_id = ? AND source_id = ?',
        whereArgs: [instrument.id, quote.sourceId],
        limit: 1,
      );
      if (existing.isNotEmpty) {
        final row = existing.single;
        final existingAsOf = (row['as_of_ms']! as num).toInt();
        final existingReceived = (row['received_at_ms']! as num).toInt();
        if (existingAsOf > quote.asOfUtc.millisecondsSinceEpoch ||
            (existingAsOf == quote.asOfUtc.millisecondsSinceEpoch &&
                existingReceived >= quote.receivedAtUtc.millisecondsSinceEpoch)) {
          return false;
        }
      }
      await transaction.insert(
        'market_latest_quotes',
        {
          'instrument_id': instrument.id,
          'source_id': quote.sourceId,
          'symbol': instrument.symbol,
          'bid': quote.bid,
          'ask': quote.ask,
          'as_of_ms': quote.asOfUtc.millisecondsSinceEpoch,
          'received_at_ms': quote.receivedAtUtc.millisecondsSinceEpoch,
          'is_live': quote.isLive ? 1 : 0,
        },
        conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
      );
      return true;
    });
  }

  /// Loads the latest quote snapshot for a specific instrument/provider pair.
  Future<MarketQuote?> latestQuote({
    required MarketInstrument instrument,
    required String sourceId,
  }) async {
    instrument.validate();
    if (sourceId.trim().isEmpty) {
      throw ArgumentError.value(sourceId, 'sourceId', 'Cannot be empty.');
    }
    final rows = await _database.query(
      'market_latest_quotes',
      where: 'instrument_id = ? AND source_id = ?',
      whereArgs: [instrument.id, sourceId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final quote = MarketQuote.fromDatabase(rows.single);
    quote.validateAgainst(instrument);
    return quote;
  }

  Future<int> countLatestQuotes() async {
    final rows = await _database.rawQuery(
      'SELECT COUNT(*) AS count FROM market_latest_quotes',
    );
    return (rows.single['count']! as num).toInt();
  }

  Future<void> upsert(Candle candle) => upsertAll([candle]);

  /// Persists a regular batch without advancing the historical REST cursor.
  /// This method is used for WebSocket updates.
  Future<void> upsertAll(Iterable<Candle> candles) async {
    final values = candles.toList(growable: false);
    if (values.isEmpty) return;

    for (final candle in values) {
      candle.validate();
    }

    await _database.transaction((transaction) async {
      await _upsertAllInTransaction(transaction, values);
    });
  }

  /// Persists one REST page and its resume cursor atomically.
  ///
  /// The cursor advances only when the entire page has been committed. A
  /// failed write therefore cannot make the next run skip unpersisted data.
  Future<void> upsertHistoricalPage(
    Iterable<Candle> candles, {
    required int nextOpenTimeMs,
  }) async {
    final values = candles.toList(growable: false);
    if (values.isEmpty) {
      throw ArgumentError.value(candles, 'candles', 'Page cannot be empty.');
    }
    if (nextOpenTimeMs <= 0) {
      throw ArgumentError.value(
        nextOpenTimeMs,
        'nextOpenTimeMs',
        'Must be a positive timestamp.',
      );
    }

    final symbol = values.first.symbol;
    final instrumentId = values.first.instrumentId;
    final sourceId = values.first.sourceId;
    final interval = values.first.interval;
    var previousOpenTimeMs = 0;
    for (final candle in values) {
      candle.validate();
      if (candle.symbol != symbol ||
          candle.instrumentId != instrumentId ||
          candle.sourceId != sourceId ||
          candle.interval != interval) {
        throw ArgumentError(
          'A historical page must contain one symbol, instrument, source and interval.',
        );
      }
      if (previousOpenTimeMs > 0 &&
          candle.openTimeMs <= previousOpenTimeMs) {
        throw ArgumentError(
          'Historical candles must be strictly ascending with no duplicates.',
        );
      }
      previousOpenTimeMs = candle.openTimeMs;
    }
    if (nextOpenTimeMs < previousOpenTimeMs) {
      throw ArgumentError(
        'The resume cursor cannot precede the final candle in its page.',
      );
    }

    await _database.transaction((transaction) async {
      await _upsertAllInTransaction(transaction, values);

      final existing = await transaction.query(
        'market_sync_state',
        columns: ['resume_open_time_ms'],
        where: '''
          symbol = ? AND instrument_id = ? AND source_id = ?
          AND interval_code = ?
        ''',
        whereArgs: [
          symbol,
          instrumentId,
          sourceId,
          interval.exchangeCode,
        ],
        limit: 1,
      );
      final storedCursor = existing.isEmpty
          ? null
          : existing.first['resume_open_time_ms']! as int;

      // Never move a cursor backwards, even if an older page is replayed.
      if (storedCursor == null || nextOpenTimeMs >= storedCursor) {
        await transaction.insert(
          'market_sync_state',
          {
            'symbol': symbol,
            'instrument_id': instrumentId,
            'source_id': sourceId,
            'interval_code': interval.exchangeCode,
            'resume_open_time_ms': nextOpenTimeMs,
            'updated_at_ms': DateTime.now().toUtc().millisecondsSinceEpoch,
          },
          conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
        );
      }
    });
  }

  /// Returns persisted cursors for all intervals present in the database.
  ///
  /// For a pre-v2 database with historical candles but no cursor row, the
  /// cursor is initialized from that interval's earliest retained candle.
  Future<Map<MarketInterval, int>> loadResumeCursors({
    required String symbol,
    String? instrumentId,
    String? sourceId,
  }) async {
    if (symbol.isEmpty) {
      throw ArgumentError.value(symbol, 'symbol', 'Cannot be empty.');
    }
    final identity = await _resolveIdentity(
      symbol: symbol,
      instrumentId: instrumentId,
      sourceId: sourceId,
    );
    final clauses = <String>['symbol = ?'];
    final args = <Object?>[symbol];
    _appendIdentityFilter(
      clauses,
      args,
      instrumentId: identity?['instrument_id'],
      sourceId: identity?['source_id'],
    );
    final rows = await _database.query(
      'market_sync_state',
      columns: ['interval_code', 'resume_open_time_ms'],
      where: clauses.join(' AND '),
      whereArgs: args,
    );

    final cursors = <MarketInterval, int>{};
    for (final row in rows) {
      cursors[MarketInterval.fromExchangeCode(
        row['interval_code']! as String,
      )] = row['resume_open_time_ms']! as int;
    }

    for (final interval in MarketInterval.values) {
      if (cursors.containsKey(interval)) continue;

      final earliestClauses = <String>[
        'symbol = ?',
        'interval_code = ?',
      ];
      final earliestArgs = <Object?>[symbol, interval.exchangeCode];
      _appendIdentityFilter(
        earliestClauses,
        earliestArgs,
        instrumentId: instrumentId,
        sourceId: sourceId,
      );
      final earliest = await _database.query(
        'market_candles',
        columns: ['open_time_ms', 'instrument_id', 'source_id'],
        where: earliestClauses.join(' AND '),
        whereArgs: earliestArgs,
        orderBy: 'open_time_ms ASC',
        limit: 1,
      );
      if (earliest.isEmpty) continue;

      final row = earliest.first;
      final cursor = row['open_time_ms']! as int;
      final rowInstrumentId = row['instrument_id']! as String;
      final rowSourceId = row['source_id']! as String;
      cursors[interval] = cursor;
      await _database.insert(
        'market_sync_state',
        {
          'symbol': symbol,
          'instrument_id': rowInstrumentId,
          'source_id': rowSourceId,
          'interval_code': interval.exchangeCode,
          'resume_open_time_ms': cursor,
          'updated_at_ms': DateTime.now().toUtc().millisecondsSinceEpoch,
        },
        conflictAlgorithm: sqflite.ConflictAlgorithm.ignore,
      );
    }

    return Map<MarketInterval, int>.unmodifiable(cursors);
  }

  /// Creates an immutable research candidate record.
  ///
  /// Repeated calls with the same candidate ID and identity are idempotent:
  /// the original creation time, expiry and price plan are never reset.
  Future<bool> saveStrategyCandidate({
    required String candidateId,
    required String symbol,
    required String instrumentId,
    required String sourceId,
    required StrategyAssessment assessment,
    required DateTime createdAt,
    required DateTime validUntil,
  }) async {
    if (candidateId.trim().isEmpty ||
        candidateId.length > 128 ||
        symbol.trim().isEmpty ||
        instrumentId.trim().isEmpty ||
        sourceId.trim().isEmpty) {
      throw ArgumentError('Candidate and market identity fields are required.');
    }
    if (!assessment.isCandidate ||
        assessment.status != StrategyAssessmentStatus.monitoring ||
        assessment.pricePlan == null) {
      throw ArgumentError('Only a valid monitoring candidate can be saved.');
    }
    if (!validUntil.isAfter(createdAt)) {
      throw ArgumentError('Candidate validity must end after creation.');
    }

    final plan = assessment.pricePlan!;
    final createdAtMs = createdAt.toUtc().millisecondsSinceEpoch;
    final validUntilMs = validUntil.toUtc().millisecondsSinceEpoch;
    final entryZoneLower = plan.effectiveEntryZoneLowerBound;
    final entryZoneUpper = plan.effectiveEntryZoneUpperBound;
    final expectedRiskDistance =
        (plan.referenceEntryPrice - plan.stopLoss).abs();
    final riskTolerance = plan.referenceEntryPrice * 1e-8;
    var previousTargetR = 0.0;
    var previousTargetPrice = plan.referenceEntryPrice;
    var targetsValid = true;
    for (final target in plan.targets) {
      final movesInProfitDirection =
          assessment.direction == StrategyDirection.long
              ? target.price > previousTargetPrice
              : target.price < previousTargetPrice;
      if (!_isPositiveFinite(target.multipleR) ||
          !_isPositiveFinite(target.price) ||
          target.multipleR <= previousTargetR ||
          !movesInProfitDirection) {
        targetsValid = false;
        break;
      }
      previousTargetR = target.multipleR;
      previousTargetPrice = target.price;
    }
    final stopOutsideEntryZone =
        assessment.direction == StrategyDirection.long
            ? plan.stopLoss < entryZoneLower
            : assessment.direction == StrategyDirection.short
                ? plan.stopLoss > entryZoneUpper
                : false;
    if (createdAtMs <= 0 ||
        validUntilMs <= createdAtMs ||
        !plan.referenceEntryPrice.isFinite ||
        plan.referenceEntryPrice <= 0 ||
        !entryZoneLower.isFinite ||
        entryZoneLower <= 0 ||
        !entryZoneUpper.isFinite ||
        entryZoneUpper < entryZoneLower ||
        plan.referenceEntryPrice < entryZoneLower ||
        plan.referenceEntryPrice > entryZoneUpper ||
        !plan.stopLoss.isFinite ||
        plan.stopLoss <= 0 ||
        !plan.riskDistance.isFinite ||
        plan.riskDistance <= 0 ||
        !plan.riskDistanceAtr.isFinite ||
        plan.riskDistanceAtr <= 0 ||
        !stopOutsideEntryZone ||
        (expectedRiskDistance - plan.riskDistance).abs() > riskTolerance ||
        !targetsValid ||
        plan.targets.isEmpty) {
      throw ArgumentError('Candidate price plan or timestamps are invalid.');
    }

    return _database.transaction((transaction) async {
      final existing = await transaction.query(
        'strategy_candidates',
        where: 'candidate_id = ?',
        whereArgs: [candidateId],
        limit: 1,
      );
      if (existing.isNotEmpty) {
        final row = existing.single;
        final sameIdentity = row['symbol'] == symbol &&
            row['instrument_id'] == instrumentId &&
            row['source_id'] == sourceId &&
            row['strategy_code'] == assessment.strategy.name &&
            row['interval_code'] == assessment.interval.exchangeCode &&
            row['direction'] == assessment.direction.name;
        if (!sameIdentity) {
          throw StateError(
            'Candidate ID is already bound to a different market or strategy identity.',
          );
        }
        return false;
      }

      await transaction.insert('strategy_candidates', {
        'candidate_id': candidateId,
        'symbol': symbol,
        'instrument_id': instrumentId,
        'source_id': sourceId,
        'strategy_code': assessment.strategy.name,
        'interval_code': assessment.interval.exchangeCode,
        'direction': assessment.direction.name,
        'candidate_status': StrategyLifecycleStatus.monitoring.name,
        'created_at_ms': createdAtMs,
        'valid_until_ms': validUntilMs,
        'updated_at_ms': createdAtMs,
        'last_evaluated_at_ms': null,
        'latest_closed_candle_at_ms': null,
        'entry_reached_at_ms': null,
        'outcome_status': null,
        'reference_entry_price': plan.referenceEntryPrice,
        'entry_zone_lower_bound': plan.effectiveEntryZoneLowerBound,
        'entry_zone_upper_bound': plan.effectiveEntryZoneUpperBound,
        'stop_loss': plan.stopLoss,
        'risk_distance': plan.riskDistance,
        'risk_distance_atr': plan.riskDistanceAtr,
        'targets_json': jsonEncode([
          for (final target in plan.targets)
            {'multiple_r': target.multipleR, 'price': target.price},
        ]),
        'evidence_json': jsonEncode(assessment.evidence),
        'reason': assessment.reason,
        'latest_price': null,
        'reached_target_multiple_r': null,
        'reached_target_price': null,
      });

      await transaction.insert('strategy_candidate_events', {
        'candidate_id': candidateId,
        'event_type': StrategyCandidateEventType.created.name,
        'from_status': null,
        'to_status': StrategyLifecycleStatus.monitoring.name,
        'evaluated_at_ms': createdAtMs,
        'latest_price': plan.referenceEntryPrice,
        'latest_closed_candle_at_ms': null,
        'reason': 'تم إنشاء مرشح بحثي وحفظ خطة السعر الأصلية.',
        'reached_target_multiple_r': null,
        'reached_target_price': null,
      });
      return true;
    });
  }

  /// Applies one closed-candle lifecycle evaluation in chronological order.
  /// Entry and every newly reached TP level receive their own immutable event.
  Future<bool> applyStrategyCandidateLifecycle({
    required String candidateId,
    required StrategyLifecycleResult result,
  }) async {
    if (candidateId.trim().isEmpty) {
      throw ArgumentError.value(candidateId, 'candidateId');
    }
    if (result.status == StrategyLifecycleStatus.notCandidate ||
        result.status == StrategyLifecycleStatus.invalidInput ||
        result.status == StrategyLifecycleStatus.evaluated ||
        !_isPositiveFinite(result.latestPrice) ||
        !_isPositiveFinite(result.latestCandleHigh) ||
        !_isPositiveFinite(result.latestCandleLow) ||
        result.latestCandleHigh < result.latestCandleLow ||
        result.latestCandleHigh < result.latestPrice ||
        result.latestCandleLow > result.latestPrice ||
        result.latestClosedCandleAt.isAfter(result.evaluatedAt)) {
      throw ArgumentError('Only a valid closed-candle lifecycle result can be saved.');
    }

    return _database.transaction((transaction) async {
      final rows = await transaction.query(
        'strategy_candidates',
        where: 'candidate_id = ?',
        whereArgs: [candidateId],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw StateError('Strategy candidate does not exist.');
      }
      final row = rows.single;
      final evaluatedAtMs = result.evaluatedAt.toUtc().millisecondsSinceEpoch;
      final createdAtMs = row['created_at_ms']! as int;
      final lastEvaluatedAtMs = row['last_evaluated_at_ms'] as int?;
      final storedClosedCandleAtMs =
          row['latest_closed_candle_at_ms'] as int?;
      final latestClosedCandleAtMs =
          result.latestClosedCandleAt.toUtc().millisecondsSinceEpoch;
      if (evaluatedAtMs < createdAtMs ||
          (lastEvaluatedAtMs != null && evaluatedAtMs < lastEvaluatedAtMs) ||
          (storedClosedCandleAtMs != null &&
              latestClosedCandleAtMs < storedClosedCandleAtMs)) {
        return false;
      }

      final currentStatus = StrategyLifecycleStatus.values.byName(
        row['candidate_status']! as String,
      );
      if (currentStatus == StrategyLifecycleStatus.stopped ||
          currentStatus == StrategyLifecycleStatus.invalidated ||
          currentStatus == StrategyLifecycleStatus.expired ||
          currentStatus == StrategyLifecycleStatus.evaluated) {
        return false;
      }

      final oldEntryAtMs = row['entry_reached_at_ms'] as int?;
      final proposedEntryAtMs =
          result.entryReachedAt?.toUtc().millisecondsSinceEpoch;
      if (oldEntryAtMs != null &&
          proposedEntryAtMs != null &&
          proposedEntryAtMs < oldEntryAtMs) {
        return false;
      }
      final effectiveEntryAtMs = oldEntryAtMs ?? proposedEntryAtMs;
      if (effectiveEntryAtMs != null &&
          (effectiveEntryAtMs < createdAtMs ||
              effectiveEntryAtMs > latestClosedCandleAtMs)) {
        throw ArgumentError('Entry-reached timestamp is outside candidate history.');
      }

      final oldMultiple =
          (row['reached_target_multiple_r'] as num?)?.toDouble();
      final oldTargetPrice =
          (row['reached_target_price'] as num?)?.toDouble();
      final storedTargetsJson = jsonDecode(row['targets_json']! as String);
      if (storedTargetsJson is! List) {
        throw StateError('Stored candidate targets are corrupt.');
      }
      bool isStoredTarget(StrategyPriceTarget target) {
        return storedTargetsJson.any((item) {
          if (item is! Map) return false;
          final raw = Map<String, dynamic>.from(item);
          final multipleR = raw['multiple_r'];
          final price = raw['price'];
          return multipleR is num &&
              price is num &&
              multipleR.toDouble() == target.multipleR &&
              price.toDouble() == target.price;
        });
      }
      if (result.reachedTargets.any((target) => !isStoredTarget(target))) {
        throw ArgumentError('A reached target does not match the candidate price plan.');
      }
      final reachedMultiples =
          result.reachedTargets.map((target) => target.multipleR).toSet();
      if (reachedMultiples.length != result.reachedTargets.length) {
        throw ArgumentError('A lifecycle result cannot report the same target more than once.');
      }

      final newlyReachedTargets = result.reachedTargets
          .where(
            (target) =>
                (oldMultiple == null || target.multipleR > oldMultiple) &&
                _isPositiveFinite(target.multipleR) &&
                _isPositiveFinite(target.price),
          )
          .toList(growable: false)
        ..sort((left, right) => left.multipleR.compareTo(right.multipleR));

      if (result.status == StrategyLifecycleStatus.targetReached &&
          newlyReachedTargets.isEmpty &&
          oldMultiple == null) {
        throw ArgumentError('A first target result must include a newly reached target.');
      }
      if (result.status == StrategyLifecycleStatus.invalidated &&
          effectiveEntryAtMs != null) {
        throw ArgumentError('An idea invalidated after entry must be recorded as stopped.');
      }
      if (result.status == StrategyLifecycleStatus.entryReached &&
          effectiveEntryAtMs == null) {
        throw ArgumentError('An entry-reached result must include its candle time.');
      }
      if ((result.status == StrategyLifecycleStatus.stopped ||
              result.status == StrategyLifecycleStatus.targetReached) &&
          effectiveEntryAtMs == null) {
        throw ArgumentError('Stop/target outcomes require a previously reached entry.');
      }

      final newHighestTarget = newlyReachedTargets.isEmpty
          ? null
          : newlyReachedTargets.last;
      final candidateStatus = result.status;
      await transaction.update(
        'strategy_candidates',
        {
          'candidate_status': candidateStatus.name,
          'updated_at_ms': evaluatedAtMs,
          'last_evaluated_at_ms': evaluatedAtMs,
          'latest_price': result.latestPrice,
          'latest_closed_candle_at_ms': latestClosedCandleAtMs,
          'entry_reached_at_ms': effectiveEntryAtMs,
          'reason': result.reason,
          'reached_target_multiple_r':
              newHighestTarget?.multipleR ?? oldMultiple,
          'reached_target_price': newHighestTarget?.price ?? oldTargetPrice,
        },
        where: 'candidate_id = ?',
        whereArgs: [candidateId],
      );

      var eventStatus = currentStatus;
      final entryWasJustReached =
          oldEntryAtMs == null && effectiveEntryAtMs != null;
      if (entryWasJustReached) {
        await transaction.insert('strategy_candidate_events', {
          'candidate_id': candidateId,
          'event_type': StrategyCandidateEventType.entryReached.name,
          'from_status': currentStatus.name,
          'to_status': StrategyLifecycleStatus.entryReached.name,
          'evaluated_at_ms': effectiveEntryAtMs,
          'latest_price': result.latestPrice,
          'latest_closed_candle_at_ms': latestClosedCandleAtMs,
          'reason': 'تم تسجيل أول وصول مؤكد إلى منطقة الدخول.',
          'reached_target_multiple_r': null,
          'reached_target_price': null,
        });
        eventStatus = StrategyLifecycleStatus.entryReached;
      }

      for (final target in newlyReachedTargets) {
        await transaction.insert('strategy_candidate_events', {
          'candidate_id': candidateId,
          'event_type': StrategyCandidateEventType.targetProgress.name,
          'from_status': eventStatus.name,
          'to_status': StrategyLifecycleStatus.targetReached.name,
          'evaluated_at_ms': evaluatedAtMs,
          'latest_price': result.latestPrice,
          'latest_closed_candle_at_ms': latestClosedCandleAtMs,
          'reason': 'تم بلوغ الهدف ${target.multipleR}R.',
          'reached_target_multiple_r': target.multipleR,
          'reached_target_price': target.price,
        });
        eventStatus = StrategyLifecycleStatus.targetReached;
      }

      final hasSpecificProgressEvent =
          (candidateStatus == StrategyLifecycleStatus.entryReached &&
              entryWasJustReached) ||
          (candidateStatus == StrategyLifecycleStatus.targetReached &&
              newlyReachedTargets.isNotEmpty);
      if (candidateStatus != currentStatus && !hasSpecificProgressEvent) {
        await transaction.insert('strategy_candidate_events', {
          'candidate_id': candidateId,
          'event_type': StrategyCandidateEventType.lifecycleTransition.name,
          'from_status': currentStatus.name,
          'to_status': candidateStatus.name,
          'evaluated_at_ms': evaluatedAtMs,
          'latest_price': result.latestPrice,
          'latest_closed_candle_at_ms': latestClosedCandleAtMs,
          'reason': result.reason,
          'reached_target_multiple_r': null,
          'reached_target_price': null,
        });
      }
      return true;
    });
  }

  /// Closes a stopped, expired or invalidated outcome after all available
  /// lifecycle events have been recorded. The original outcome remains stored.
  Future<bool> finalizeStrategyCandidateEvaluation({
    required String candidateId,
    required DateTime evaluatedAt,
    required String reason,
  }) async {
    if (candidateId.trim().isEmpty || reason.trim().isEmpty) {
      throw ArgumentError('Candidate ID and evaluation reason are required.');
    }
    return _database.transaction((transaction) async {
      final rows = await transaction.query(
        'strategy_candidates',
        where: 'candidate_id = ?',
        whereArgs: [candidateId],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw StateError('Strategy candidate does not exist.');
      }
      final row = rows.single;
      final currentStatus = StrategyLifecycleStatus.values.byName(
        row['candidate_status']! as String,
      );
      var canFinalize = currentStatus == StrategyLifecycleStatus.stopped ||
          currentStatus == StrategyLifecycleStatus.expired ||
          currentStatus == StrategyLifecycleStatus.invalidated;
      if (currentStatus == StrategyLifecycleStatus.targetReached) {
        final rawTargets = jsonDecode(row['targets_json']! as String);
        final reachedMultiple =
            (row['reached_target_multiple_r'] as num?)?.toDouble();
        if (rawTargets is List &&
            rawTargets.isNotEmpty &&
            reachedMultiple != null) {
          final plannedMultiples = rawTargets
              .whereType<Map>()
              .map((item) => item['multiple_r'])
              .whereType<num>()
              .map((value) => value.toDouble())
              .toList(growable: false);
          canFinalize = plannedMultiples.isNotEmpty &&
              plannedMultiples.every((multiple) => multiple <= reachedMultiple);
        }
      }
      if (!canFinalize) return false;

      final evaluatedAtMs = evaluatedAt.toUtc().millisecondsSinceEpoch;
      final createdAtMs = row['created_at_ms']! as int;
      final lastEvaluatedAtMs = row['last_evaluated_at_ms'] as int?;
      if (evaluatedAtMs < createdAtMs ||
          (lastEvaluatedAtMs != null && evaluatedAtMs < lastEvaluatedAtMs)) {
        return false;
      }

      await transaction.update(
        'strategy_candidates',
        {
          'candidate_status': StrategyLifecycleStatus.evaluated.name,
          'outcome_status': currentStatus.name,
          'updated_at_ms': evaluatedAtMs,
          'last_evaluated_at_ms': evaluatedAtMs,
          'reason': reason,
        },
        where: 'candidate_id = ?',
        whereArgs: [candidateId],
      );
      await transaction.insert('strategy_candidate_events', {
        'candidate_id': candidateId,
        'event_type': StrategyCandidateEventType.evaluationCompleted.name,
        'from_status': currentStatus.name,
        'to_status': StrategyLifecycleStatus.evaluated.name,
        'evaluated_at_ms': evaluatedAtMs,
        'latest_price': row['latest_price'],
        'latest_closed_candle_at_ms': row['latest_closed_candle_at_ms'],
        'reason': reason,
        'reached_target_multiple_r': row['reached_target_multiple_r'],
        'reached_target_price': row['reached_target_price'],
      });
      return true;
    });
  }

  bool _isPositiveFinite(double value) => value.isFinite && value > 0;

  /// Returns candidates whose lifecycle can still change for this market scope.
  Future<List<StrategyCandidateRecord>> loadActiveStrategyCandidates({
    required String instrumentId,
    required String sourceId,
    required MarketInterval interval,
    int limit = 500,
  }) async {
    if (instrumentId.trim().isEmpty || sourceId.trim().isEmpty) {
      throw ArgumentError('Candidate market identity fields are required.');
    }
    if (limit < 1 || limit > 5000) {
      throw ArgumentError.value(limit, 'limit', 'Must be between 1 and 5000.');
    }

    final activeStatuses = [
      StrategyLifecycleStatus.monitoring.name,
      StrategyLifecycleStatus.entryReached.name,
      StrategyLifecycleStatus.targetReached.name,
      StrategyLifecycleStatus.dataStale.name,
    ];
    final placeholders = List.filled(activeStatuses.length, '?').join(', ');
    final rows = await _database.query(
      'strategy_candidates',
      where: 'instrument_id = ? AND source_id = ? AND interval_code = ? '
          'AND candidate_status IN ($placeholders)',
      whereArgs: [
        instrumentId,
        sourceId,
        interval.exchangeCode,
        ...activeStatuses,
      ],
      orderBy: 'created_at_ms ASC',
      limit: limit,
    );
    return rows
        .map(
          (row) => StrategyCandidateRecord.fromDatabaseMap(
            Map<String, Object?>.from(row),
          ),
        )
        .toList(growable: false);
  }

  Future<StrategyCandidateRecord?> loadStrategyCandidate(
    String candidateId,
  ) async {
    final rows = await _database.query(
      'strategy_candidates',
      where: 'candidate_id = ?',
      whereArgs: [candidateId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return StrategyCandidateRecord.fromDatabaseMap(
      Map<String, Object?>.from(rows.single),
    );
  }

  Future<List<StrategyCandidateLifecycleEvent>> loadStrategyCandidateEvents(
    String candidateId, {
    int limit = 500,
  }) async {
    if (limit < 1 || limit > 5000) {
      throw ArgumentError.value(limit, 'limit', 'Must be between 1 and 5000.');
    }
    final rows = await _database.query(
      'strategy_candidate_events',
      where: 'candidate_id = ?',
      whereArgs: [candidateId],
      orderBy: 'evaluated_at_ms ASC, event_id ASC',
      limit: limit,
    );
    return rows
        .map(
          (row) => StrategyCandidateLifecycleEvent.fromDatabaseMap(
            Map<String, Object?>.from(row),
          ),
        )
        .toList(growable: false);
  }

  Future<void> _upsertAllInTransaction(
    sqflite.DatabaseExecutor transaction,
    List<Candle> values,
  ) async {
    const conditionalUpsertSql = '''
      INSERT INTO market_candles (
        symbol, instrument_id, transport, interval_code, open_time_ms,
        close_time_ms, open, high, low, close, volume, is_closed,
        event_time_ms, received_at_ms, processed_at_ms,
        source_clock_offset_ms, source_id
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(instrument_id, source_id, interval_code, open_time_ms)
      DO UPDATE SET
        symbol = excluded.symbol,
        transport = excluded.transport,
        close_time_ms = excluded.close_time_ms,
        open = excluded.open,
        high = excluded.high,
        low = excluded.low,
        close = excluded.close,
        volume = excluded.volume,
        is_closed = excluded.is_closed,
        event_time_ms = excluded.event_time_ms,
        received_at_ms = excluded.received_at_ms,
        processed_at_ms = excluded.processed_at_ms,
        source_clock_offset_ms = excluded.source_clock_offset_ms
      WHERE excluded.event_time_ms >= market_candles.event_time_ms
    ''';

    for (final candle in values) {
      if (_supportsConditionalUpsert) {
        await transaction.rawInsert(
          conditionalUpsertSql,
          [
            candle.symbol,
            candle.instrumentId,
            candle.transport.databaseValue,
            candle.interval.exchangeCode,
            candle.openTimeMs,
            candle.closeTimeMs,
            candle.open,
            candle.high,
            candle.low,
            candle.close,
            candle.volume,
            candle.isClosed ? 1 : 0,
            candle.eventTimeMs,
            candle.receivedAtMs,
            candle.processedAtMs,
            candle.sourceClockOffsetMs,
            candle.sourceId,
          ],
        );
        continue;
      }

      // SQLite versions before 3.24.0 use the compatible insert/update path.
      // REST and WebSocket remain one source identity; older events cannot
      // overwrite a row with a later event timestamp.
      final candleMap = candle.toDatabaseMap();
      final key = [
        candle.instrumentId,
        candle.sourceId,
        candle.interval.exchangeCode,
        candle.openTimeMs,
      ];
      await transaction.insert(
        'market_candles',
        candleMap,
        conflictAlgorithm: sqflite.ConflictAlgorithm.ignore,
      );
      await transaction.update(
        'market_candles',
        candleMap,
        where: '''
          instrument_id = ? AND source_id = ? AND interval_code = ?
          AND open_time_ms = ? AND event_time_ms <= ?
        ''',
        whereArgs: [...key, candle.eventTimeMs],
      );
    }
  }

  Future<List<Candle>> latestCandles({
    required String symbol,
    required MarketInterval interval,
    String? instrumentId,
    String? sourceId,
    int limit = 1,
  }) async {
    if (limit < 1 || limit > 1000) {
      throw ArgumentError.value(limit, 'limit', 'Must be between 1 and 1000.');
    }

    final identity = await _resolveIdentity(
      symbol: symbol,
      instrumentId: instrumentId,
      sourceId: sourceId,
    );
    final clauses = <String>['symbol = ?', 'interval_code = ?'];
    final args = <Object?>[symbol, interval.exchangeCode];
    _appendIdentityFilter(
      clauses,
      args,
      instrumentId: identity?['instrument_id'],
      sourceId: identity?['source_id'],
    );
    final rows = await _database.query(
      'market_candles',
      where: clauses.join(' AND '),
      whereArgs: args,
      orderBy: 'open_time_ms DESC',
      limit: limit,
    );
    return rows.map(Candle.fromDatabaseMap).toList(growable: false);
  }


  /// Reads the earliest stored candles for a specific instrument/source.
  ///
  /// This is used to extend a local historical archive backwards without
  /// altering the live forward-resume cursor.
  Future<List<Candle>> oldestCandles({
    required String symbol,
    required MarketInterval interval,
    String? instrumentId,
    String? sourceId,
    int limit = 1,
  }) async {
    if (limit < 1 || limit > 1000) {
      throw ArgumentError.value(limit, 'limit', 'Must be between 1 and 1000.');
    }

    final identity = await _resolveIdentity(
      symbol: symbol,
      instrumentId: instrumentId,
      sourceId: sourceId,
    );
    final clauses = <String>['symbol = ?', 'interval_code = ?'];
    final args = <Object?>[symbol, interval.exchangeCode];
    _appendIdentityFilter(
      clauses,
      args,
      instrumentId: identity?['instrument_id'],
      sourceId: identity?['source_id'],
    );
    final rows = await _database.query(
      'market_candles',
      where: clauses.join(' AND '),
      whereArgs: args,
      orderBy: 'open_time_ms ASC',
      limit: limit,
    );
    return rows.map(Candle.fromDatabaseMap).toList(growable: false);
  }


  /// Reads a bounded, time-ordered history window for charting and replay.
  ///
  /// Both bounds are inclusive. The result is limited to protect mobile memory.
  Future<List<Candle>> candlesBetween({
    required String symbol,
    required MarketInterval interval,
    String? instrumentId,
    String? sourceId,
    int? fromOpenTimeMs,
    int? toOpenTimeMs,
    int limit = 1000,
    bool ascending = true,
  }) async {
    if (limit < 1 || limit > 1000) {
      throw ArgumentError.value(limit, 'limit', 'Must be between 1 and 1000.');
    }
    if (fromOpenTimeMs != null && fromOpenTimeMs <= 0) {
      throw ArgumentError.value(fromOpenTimeMs, 'fromOpenTimeMs');
    }
    if (toOpenTimeMs != null && toOpenTimeMs <= 0) {
      throw ArgumentError.value(toOpenTimeMs, 'toOpenTimeMs');
    }
    if (fromOpenTimeMs != null &&
        toOpenTimeMs != null &&
        fromOpenTimeMs > toOpenTimeMs) {
      throw ArgumentError('fromOpenTimeMs cannot be after toOpenTimeMs.');
    }

    final identity = await _resolveIdentity(
      symbol: symbol,
      instrumentId: instrumentId,
      sourceId: sourceId,
    );
    final clauses = <String>['symbol = ?', 'interval_code = ?'];
    final args = <Object?>[symbol, interval.exchangeCode];
    _appendIdentityFilter(
      clauses,
      args,
      instrumentId: identity?['instrument_id'],
      sourceId: identity?['source_id'],
    );
    if (fromOpenTimeMs != null) {
      clauses.add('open_time_ms >= ?');
      args.add(fromOpenTimeMs);
    }
    if (toOpenTimeMs != null) {
      clauses.add('open_time_ms <= ?');
      args.add(toOpenTimeMs);
    }

    final rows = await _database.query(
      'market_candles',
      where: clauses.join(' AND '),
      whereArgs: args,
      orderBy: 'open_time_ms ${ascending ? 'ASC' : 'DESC'}',
      limit: limit,
    );
    return rows.map(Candle.fromDatabaseMap).toList(growable: false);
  }

  /// Measures SQLite storage usage without imposing a fixed archive size.
  Future<CandleStorageSnapshot> storageSnapshot({
    required String symbol,
    String? instrumentId,
    String? sourceId,
  }) async {
    final pageSizeRows = await _database.rawQuery('PRAGMA page_size');
    final pageCountRows = await _database.rawQuery('PRAGMA page_count');
    final reusableRows = await _database.rawQuery('PRAGMA freelist_count');
    final identity = await _resolveIdentity(
      symbol: symbol,
      instrumentId: instrumentId,
      sourceId: sourceId,
    );
    final clauses = <String>['symbol = ?'];
    final args = <Object?>[symbol];
    _appendIdentityFilter(
      clauses,
      args,
      instrumentId: identity?['instrument_id'],
      sourceId: identity?['source_id'],
    );
    final counts = await _database.rawQuery(
      '''
        SELECT interval_code, COUNT(*) AS candle_count
        FROM market_candles
        WHERE ${clauses.join(' AND ')}
        GROUP BY interval_code
      ''',
      args,
    );

    final pageSize = _readPragmaInt(pageSizeRows);
    final pageCount = _readPragmaInt(pageCountRows);
    final reusablePages = _readPragmaInt(reusableRows);
    final countsByInterval = <MarketInterval, int>{};
    var totalCandles = 0;

    for (final row in counts) {
      final interval = MarketInterval.fromExchangeCode(
        row['interval_code']! as String,
      );
      final count = (row['candle_count']! as num).toInt();
      countsByInterval[interval] = count;
      totalCandles += count;
    }

    final databaseFile = File(_database.path);
    final databaseFileBytes = await databaseFile.exists()
        ? await databaseFile.length()
        : pageSize * pageCount;
    final databaseWalFileBytes =
        await _existingFileBytes(File('${_database.path}-wal'));
    final databaseShmFileBytes =
        await _existingFileBytes(File('${_database.path}-shm'));
    final databaseJournalFileBytes =
        await _existingFileBytes(File('${_database.path}-journal'));

    return CandleStorageSnapshot(
      databaseFileBytes: databaseFileBytes,
      databaseWalFileBytes: databaseWalFileBytes,
      databaseShmFileBytes: databaseShmFileBytes,
      databaseJournalFileBytes: databaseJournalFileBytes,
      databasePageSizeBytes: pageSize,
      databasePageCount: pageCount,
      reusablePageCount: reusablePages,
      totalCandleCount: totalCandles,
      candleCountsByInterval: Map<MarketInterval, int>.unmodifiable(
        countsByInterval,
      ),
    );
  }

  Future<int> _existingFileBytes(File file) async {
    if (!await file.exists()) return 0;
    return file.length();
  }

  int _readPragmaInt(List<Map<String, Object?>> rows) {
    if (rows.isEmpty || rows.single.isEmpty) return 0;
    return (rows.single.values.single as num).toInt();
  }

  /// Exports one instrument/source archive and its resume cursors.
  ///
  /// Records are streamed in bounded pages and protected by a SHA-256 footer.
  Future<File> exportBackup({
    required String symbol,
    required String instrumentId,
    required String sourceId,
    required Directory directory,
    int pageSize = 500,
    int? maxBytes,
  }) async {
    if (symbol.isEmpty || instrumentId.isEmpty || sourceId.isEmpty) {
      throw ArgumentError('Symbol, instrumentId and sourceId cannot be empty.');
    }
    if (pageSize < 1 || pageSize > 1000) {
      throw ArgumentError.value(
        pageSize,
        'pageSize',
        'Must be between 1 and 1000.',
      );
    }
    if (maxBytes != null && maxBytes <= 0) {
      throw ArgumentError.value(
        maxBytes,
        'maxBytes',
        'Must be greater than zero when provided.',
      );
    }

    await directory.create(recursive: true);
    final safeSymbol = symbol.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final timestamp = DateTime.now().toUtc().millisecondsSinceEpoch;
    final file = File(
      p.join(directory.path, 'orbit_ai_${safeSymbol}_$timestamp.orbitbackup'),
    );
    final output = file.openWrite();
    final digestOutput = _DigestAccumulator();
    final digestInput = sha256.startChunkedConversion(digestOutput);
    var digestClosed = false;
    var candleCount = 0;
    var candidateCount = 0;
    var candidateEventCount = 0;
    var writtenBytes = 0;

    void writeLine(String line) {
      final encodedLine = utf8.encode('$line\n');
      if (maxBytes != null &&
          encodedLine.length > maxBytes - writtenBytes) {
        throw StateError(
          'Backup archive exceeded the safe temporary storage limit.',
        );
      }
      writtenBytes += encodedLine.length;
      output.add(encodedLine);
    }

    void writeHashedRecord(Map<String, Object?> record) {
      final line = jsonEncode(record);
      writeLine(line);
      digestInput.add(utf8.encode('$line\n'));
    }

    try {
      await _database.transaction((transaction) async {
        writeHashedRecord({
          'record': 'header',
          'format_version': 3,
          'symbol': symbol,
          'instrument_id': instrumentId,
          'source_id': sourceId,
          'exported_at_utc': DateTime.now().toUtc().toIso8601String(),
        });

        for (final interval in MarketInterval.values) {
          var afterOpenTimeMs = 0;
          while (true) {
            final rows = await transaction.query(
              'market_candles',
              where: '''
                symbol = ? AND instrument_id = ? AND source_id = ?
                AND interval_code = ? AND open_time_ms > ?
              ''',
              whereArgs: [
                symbol,
                instrumentId,
                sourceId,
                interval.exchangeCode,
                afterOpenTimeMs,
              ],
              orderBy: 'open_time_ms ASC',
              limit: pageSize,
            );
            if (rows.isEmpty) break;

            for (final row in rows) {
              final candle = Candle.fromDatabaseMap(
                Map<String, Object?>.from(row),
              );
              candle.validate();
              writeHashedRecord({
                'record': 'candle',
                'data': candle.toDatabaseMap(),
              });
              candleCount++;
              afterOpenTimeMs = candle.openTimeMs;
            }
            if (rows.length < pageSize) break;
          }
        }

        final cursors = await transaction.query(
          'market_sync_state',
          where: 'symbol = ? AND instrument_id = ? AND source_id = ?',
          whereArgs: [symbol, instrumentId, sourceId],
          orderBy: 'interval_code ASC',
        );
        for (final cursor in cursors) {
          writeHashedRecord({
            'record': 'cursor',
            'symbol': cursor['symbol'],
            'instrument_id': cursor['instrument_id'],
            'source_id': cursor['source_id'],
            'interval_code': cursor['interval_code'],
            'resume_open_time_ms': cursor['resume_open_time_ms'],
          });
        }

        var afterCreatedAtMs = 0;
        var afterCandidateId = '';
        while (true) {
          final candidates = await transaction.query(
            'strategy_candidates',
            where: '''
              symbol = ? AND instrument_id = ? AND source_id = ?
              AND (
                created_at_ms > ? OR
                (created_at_ms = ? AND candidate_id > ?)
              )
            ''',
            whereArgs: [
              symbol,
              instrumentId,
              sourceId,
              afterCreatedAtMs,
              afterCreatedAtMs,
              afterCandidateId,
            ],
            orderBy: 'created_at_ms ASC, candidate_id ASC',
            limit: pageSize,
          );
          if (candidates.isEmpty) break;

          for (final row in candidates) {
            final candidate = StrategyCandidateRecord.fromDatabaseMap(
              Map<String, Object?>.from(row),
            );
            if (candidate.symbol != symbol ||
                candidate.instrumentId != instrumentId ||
                candidate.sourceId != sourceId) {
              throw StateError(
                'A strategy candidate escaped the requested backup scope.',
              );
            }
            writeHashedRecord({
              'record': 'candidate',
              'data': Map<String, Object?>.from(row),
            });
            candidateCount++;

            final events = await transaction.query(
              'strategy_candidate_events',
              where: 'candidate_id = ?',
              whereArgs: [candidate.candidateId],
              orderBy: 'evaluated_at_ms ASC, event_id ASC',
            );
            for (final event in events) {
              final parsedEvent =
                  StrategyCandidateLifecycleEvent.fromDatabaseMap(
                Map<String, Object?>.from(event),
              );
              if (parsedEvent.candidateId != candidate.candidateId) {
                throw StateError(
                  'A strategy lifecycle event has an invalid candidate identity.',
                );
              }
              writeHashedRecord({
                'record': 'candidate_event',
                'data': Map<String, Object?>.from(event),
              });
              candidateEventCount++;
            }
            afterCreatedAtMs = candidate.createdAt.millisecondsSinceEpoch;
            afterCandidateId = candidate.candidateId;
          }
          if (candidates.length < pageSize) break;
        }
      });

      digestInput.close();
      digestClosed = true;
      writeLine(
        jsonEncode({
          'record': 'footer',
          'candle_count': candleCount,
          'candidate_count': candidateCount,
          'candidate_event_count': candidateEventCount,
          'sha256': digestOutput.value.toString(),
        }),
      );
      await output.flush();
      await output.close();
      return file;
    } catch (_) {
      if (!digestClosed) {
        try {
          digestInput.close();
        } catch (_) {
          // Preserve the original export error.
        }
      }
      try {
        await output.close();
      } catch (_) {
        // Preserve the original export error if flushing also fails.
      }
      try {
        if (await file.exists()) {
          await file.delete();
        }
      } catch (_) {
        // Cleanup is best-effort; do not mask the original export error.
      }
      rethrow;
    }
  }

  /// Validates a backup completely before applying any database changes.
  ///
  /// The second pass merges candles, candidates, lifecycle events and cursors
  /// atomically without replacing a more recent local candidate state.
  Future<LocalBackupImportReport> importBackup(
    File backupFile, {
    String? expectedSymbol,
    String? expectedInstrumentId,
    String? expectedSourceId,
  }) async {
    if ((expectedInstrumentId == null) != (expectedSourceId == null)) {
      throw ArgumentError(
        'expectedInstrumentId and expectedSourceId must be provided together.',
      );
    }
    final verified = await _verifyBackup(
      backupFile,
      expectedSymbol: expectedSymbol,
      expectedInstrumentId: expectedInstrumentId,
      expectedSourceId: expectedSourceId,
    );

    var importedCandidateCount = 0;
    var importedCandidateEventCount = 0;
    await _database.transaction((transaction) async {
      final pendingCandles = <Candle>[];

      await for (final line in _readBackupLines(backupFile)) {
        final decoded = jsonDecode(line);
        if (decoded is! Map<String, dynamic>) continue;
        final recordType = decoded['record'];

        if (recordType == 'candle') {
          final rawData = decoded['data'];
          if (rawData is! Map) {
            throw const FormatException('Invalid candle record in backup.');
          }
          final candle = Candle.fromDatabaseMap(
            Map<String, Object?>.from(rawData),
          );
          pendingCandles.add(candle);

          if (pendingCandles.length >= 500) {
            await _upsertAllInTransaction(transaction, pendingCandles);
            pendingCandles.clear();
          }
          continue;
        }

        if (recordType == 'candidate') {
          final rawData = decoded['data'];
          if (rawData is! Map) {
            throw const FormatException('Invalid candidate record in backup.');
          }
          final imported = await _mergeBackupCandidate(
            transaction,
            Map<String, Object?>.from(rawData),
            verified,
          );
          if (imported) importedCandidateCount++;
          continue;
        }

        if (recordType == 'candidate_event') {
          final rawData = decoded['data'];
          if (rawData is! Map) {
            throw const FormatException(
              'Invalid candidate event record in backup.',
            );
          }
          final imported = await _mergeBackupCandidateEvent(
            transaction,
            Map<String, Object?>.from(rawData),
            verified,
          );
          if (imported) importedCandidateEventCount++;
        }
      }

      if (pendingCandles.isNotEmpty) {
        await _upsertAllInTransaction(transaction, pendingCandles);
      }

      if (verified.resumeCursors.isNotEmpty &&
          (verified.instrumentId == null || verified.sourceId == null)) {
        throw const FormatException(
          'Backup resume cursors have no verifiable instrument/source identity.',
        );
      }
      for (final entry in verified.resumeCursors.entries) {
        final interval = entry.key;
        final backupCursor = entry.value;
        final existing = await transaction.query(
          'market_sync_state',
          columns: ['resume_open_time_ms'],
          where: '''
            symbol = ? AND instrument_id = ? AND source_id = ?
            AND interval_code = ?
          ''',
          whereArgs: [
            verified.symbol,
            verified.instrumentId,
            verified.sourceId,
            interval.exchangeCode,
          ],
          limit: 1,
        );

        if (existing.isEmpty) {
          await transaction.insert('market_sync_state', {
            'symbol': verified.symbol,
            'instrument_id': verified.instrumentId,
            'source_id': verified.sourceId,
            'interval_code': interval.exchangeCode,
            'resume_open_time_ms': backupCursor,
            'updated_at_ms': DateTime.now().toUtc().millisecondsSinceEpoch,
          });
          continue;
        }

        final currentCursor = existing.first['resume_open_time_ms']! as int;
        if (backupCursor > currentCursor) {
          await transaction.update(
            'market_sync_state',
            {
              'resume_open_time_ms': backupCursor,
              'updated_at_ms': DateTime.now().toUtc().millisecondsSinceEpoch,
            },
            where: '''
              symbol = ? AND instrument_id = ? AND source_id = ?
              AND interval_code = ?
            ''',
            whereArgs: [
              verified.symbol,
              verified.instrumentId,
              verified.sourceId,
              interval.exchangeCode,
            ],
          );
        }
      }
    });

    return LocalBackupImportReport(
      symbol: verified.symbol,
      candleRecords: verified.candleCount,
      cursorRecords: verified.resumeCursors.length,
      candidateRecords: importedCandidateCount,
      candidateEventRecords: importedCandidateEventCount,
    );
  }

  Future<bool> _mergeBackupCandidate(
    sqflite.DatabaseExecutor transaction,
    Map<String, Object?> data,
    _VerifiedLocalBackup verified,
  ) async {
    final candidate = StrategyCandidateRecord.fromDatabaseMap(data);
    if (verified.formatVersion < 3 ||
        candidate.symbol != verified.symbol ||
        candidate.instrumentId != verified.instrumentId ||
        candidate.sourceId != verified.sourceId) {
      throw const FormatException(
        'Backup candidate identity does not match its header.',
      );
    }

    const immutableFields = [
      'candidate_id',
      'symbol',
      'instrument_id',
      'source_id',
      'strategy_code',
      'interval_code',
      'direction',
      'created_at_ms',
      'valid_until_ms',
      'reference_entry_price',
      'entry_zone_lower_bound',
      'entry_zone_upper_bound',
      'stop_loss',
      'risk_distance',
      'risk_distance_atr',
      'targets_json',
      'evidence_json',
    ];
    final existing = await transaction.query(
      'strategy_candidates',
      where: 'candidate_id = ?',
      whereArgs: [candidate.candidateId],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      final row = existing.single;
      for (final field in immutableFields) {
        if (row[field] != data[field]) {
          throw FormatException(
            'Candidate ${candidate.candidateId} conflicts with an existing immutable definition.',
          );
        }
      }
      // Preserve the current local status, evaluation time and outcome.
      return false;
    }

    await transaction.insert('strategy_candidates', data);
    return true;
  }

  Future<bool> _mergeBackupCandidateEvent(
    sqflite.DatabaseExecutor transaction,
    Map<String, Object?> data,
    _VerifiedLocalBackup verified,
  ) async {
    final event = StrategyCandidateLifecycleEvent.fromDatabaseMap(data);
    if (verified.formatVersion < 3 ||
        !verified.candidateIds.contains(event.candidateId)) {
      throw const FormatException(
        'Backup lifecycle event has no candidate record in this archive.',
      );
    }

    final candidateRows = await transaction.query(
      'strategy_candidates',
      where: 'candidate_id = ?',
      whereArgs: [event.candidateId],
      limit: 1,
    );
    if (candidateRows.isEmpty) {
      throw StateError(
        'Candidate ${event.candidateId} must be restored before its events.',
      );
    }

    final fromStatusCondition = event.fromStatus == null
        ? 'from_status IS NULL'
        : 'from_status = ?';
    final eventIdentityArgs = <Object?>[
      event.candidateId,
      event.type.name,
      event.evaluatedAt.toUtc().millisecondsSinceEpoch,
      event.toStatus.name,
      if (event.fromStatus != null) event.fromStatus!.name,
      event.reason,
    ];
    final existingEvents = await transaction.query(
      'strategy_candidate_events',
      where: '''
        candidate_id = ? AND event_type = ? AND evaluated_at_ms = ?
        AND to_status = ? AND $fromStatusCondition AND reason = ?
      ''',
      whereArgs: eventIdentityArgs,
    );
    for (final existing in existingEvents) {
      if (existing['latest_price'] == data['latest_price'] &&
          existing['latest_closed_candle_at_ms'] ==
              data['latest_closed_candle_at_ms'] &&
          existing['reached_target_multiple_r'] ==
              data['reached_target_multiple_r'] &&
          existing['reached_target_price'] == data['reached_target_price']) {
        return false;
      }
    }

    await transaction.insert('strategy_candidate_events', {
      'candidate_id': event.candidateId,
      'event_type': event.type.name,
      'from_status': event.fromStatus?.name,
      'to_status': event.toStatus.name,
      'evaluated_at_ms': event.evaluatedAt.toUtc().millisecondsSinceEpoch,
      'latest_price': data['latest_price'],
      'latest_closed_candle_at_ms': data['latest_closed_candle_at_ms'],
      'reason': event.reason,
      'reached_target_multiple_r': data['reached_target_multiple_r'],
      'reached_target_price': data['reached_target_price'],
    });
    return true;
  }

  Future<_VerifiedLocalBackup> _verifyBackup(
    File backupFile, {
    String? expectedSymbol,
    String? expectedInstrumentId,
    String? expectedSourceId,
  }) async {
    if (!await backupFile.exists()) {
      throw const FormatException('Backup file does not exist.');
    }

    final digestOutput = _DigestAccumulator();
    final digestInput = sha256.startChunkedConversion(digestOutput);
    var digestClosed = false;
    var lineNumber = 0;
    var candleCount = 0;
    var candidateCount = 0;
    var candidateEventCount = 0;
    var formatVersion = 0;
    var headerSeen = false;
    Map<String, dynamic>? footer;
    String? backupSymbol;
    String? backupInstrumentId = expectedInstrumentId;
    String? backupSourceId = expectedSourceId;
    final resumeCursors = <MarketInterval, int>{};
    final candidateIds = <String>{};
    final candidateCreatedAtMs = <String, int>{};
    final candidateEventIds = <String>{};

    try {
      await for (final line in _readBackupLines(backupFile)) {
        lineNumber++;
        if (line.trim().isEmpty) {
          throw FormatException('Empty backup record at line $lineNumber.');
        }

        final decoded = jsonDecode(line);
        if (decoded is! Map<String, dynamic>) {
          throw FormatException('Invalid backup record at line $lineNumber.');
        }

        final recordType = decoded['record'];
        if (lineNumber == 1) {
          final rawVersion = decoded['format_version'];
          if (recordType != 'header' ||
              (rawVersion != 1 && rawVersion != 2 && rawVersion != 3) ||
              decoded['symbol'] is! String ||
              (decoded['symbol'] as String).isEmpty) {
            throw const FormatException('Unsupported ORBIT AI backup header.');
          }
          formatVersion = rawVersion as int;
          backupSymbol = decoded['symbol'] as String;
          if (expectedSymbol != null && backupSymbol != expectedSymbol) {
            throw FormatException(
              'Backup symbol $backupSymbol does not match $expectedSymbol.',
            );
          }

          if (formatVersion >= 2) {
            final rawInstrumentId = decoded['instrument_id'];
            final rawSourceId = decoded['source_id'];
            if (rawInstrumentId is! String ||
                rawInstrumentId.isEmpty ||
                rawSourceId is! String ||
                rawSourceId.isEmpty) {
              throw const FormatException(
                'Backup instrument/source identity is missing.',
              );
            }
            if (expectedInstrumentId != null &&
                rawInstrumentId != expectedInstrumentId) {
              throw FormatException(
                'Backup instrument $rawInstrumentId does not match $expectedInstrumentId.',
              );
            }
            final normalizedHeaderSourceId =
                Candle.normalizeSourceId(rawSourceId);
            if (expectedSourceId != null &&
                normalizedHeaderSourceId != expectedSourceId) {
              throw FormatException(
                'Backup source $normalizedHeaderSourceId does not match $expectedSourceId.',
              );
            }
            backupInstrumentId = rawInstrumentId;
            backupSourceId = normalizedHeaderSourceId;
          }
          headerSeen = true;
          digestInput.add(utf8.encode('$line\n'));
          continue;
        }

        if (!headerSeen) {
          throw const FormatException('Backup header is missing.');
        }

        if (recordType == 'footer') {
          if (footer != null) {
            throw const FormatException('Duplicate backup footer.');
          }
          footer = decoded;
          continue;
        }
        if (footer != null) {
          throw const FormatException('Records found after backup footer.');
        }

        digestInput.add(utf8.encode('$line\n'));

        switch (recordType) {
          case 'candle':
            final rawData = decoded['data'];
            if (rawData is! Map) {
              throw FormatException('Invalid candle record at line $lineNumber.');
            }
            final candle = Candle.fromDatabaseMap(
              Map<String, Object?>.from(rawData),
            );
            candle.validate();
            if (candle.symbol != backupSymbol) {
              throw const FormatException(
                'Backup contains more than one symbol.',
              );
            }
            if (backupInstrumentId == null || backupSourceId == null) {
              backupInstrumentId = candle.instrumentId;
              backupSourceId = candle.sourceId;
            }
            if (candle.instrumentId != backupInstrumentId ||
                candle.sourceId != backupSourceId) {
              throw const FormatException(
                'Backup contains more than one instrument or data source.',
              );
            }
            if (expectedInstrumentId != null &&
                candle.instrumentId != expectedInstrumentId) {
              throw const FormatException(
                'Backup candle instrument does not match the selected instrument.',
              );
            }
            if (expectedSourceId != null &&
                candle.sourceId != expectedSourceId) {
              throw const FormatException(
                'Backup candle source does not match the selected source.',
              );
            }
            candleCount++;
            break;
          case 'cursor':
            if (decoded['symbol'] != backupSymbol ||
                decoded['interval_code'] is! String ||
                decoded['resume_open_time_ms'] is! num) {
              throw FormatException('Invalid cursor record at line $lineNumber.');
            }
            if (formatVersion >= 2) {
              final cursorSourceId = decoded['source_id'];
              if (decoded['instrument_id'] != backupInstrumentId ||
                  cursorSourceId is! String ||
                  Candle.normalizeSourceId(cursorSourceId) != backupSourceId) {
                throw FormatException(
                  'Cursor identity mismatch at line $lineNumber.',
                );
              }
            }
            if (backupInstrumentId == null || backupSourceId == null) {
              throw FormatException(
                'Legacy cursor identity cannot be inferred at line $lineNumber.',
              );
            }
            final interval = MarketInterval.fromExchangeCode(
              decoded['interval_code'] as String,
            );
            final cursor = (decoded['resume_open_time_ms'] as num).toInt();
            if (cursor <= 0 || resumeCursors.containsKey(interval)) {
              throw FormatException(
                'Invalid or duplicate cursor at line $lineNumber.',
              );
            }
            resumeCursors[interval] = cursor;
            break;
          case 'candidate':
            if (formatVersion < 3) {
              throw FormatException(
                'Candidate records require backup format v3 at line $lineNumber.',
              );
            }
            final rawData = decoded['data'];
            if (rawData is! Map) {
              throw FormatException(
                'Invalid candidate record at line $lineNumber.',
              );
            }
            final candidate = StrategyCandidateRecord.fromDatabaseMap(
              Map<String, Object?>.from(rawData),
            );
            if (candidate.symbol != backupSymbol ||
                candidate.instrumentId != backupInstrumentId ||
                candidate.sourceId != backupSourceId ||
                candidateIds.contains(candidate.candidateId) ||
                candidate.createdAt.millisecondsSinceEpoch <= 0 ||
                !candidate.validUntil.isAfter(candidate.createdAt)) {
              throw FormatException(
                'Candidate identity, timestamps or uniqueness are invalid at line $lineNumber.',
              );
            }
            candidateIds.add(candidate.candidateId);
            candidateCreatedAtMs[candidate.candidateId] =
                candidate.createdAt.millisecondsSinceEpoch;
            candidateCount++;
            break;
          case 'candidate_event':
            if (formatVersion < 3) {
              throw FormatException(
                'Candidate events require backup format v3 at line $lineNumber.',
              );
            }
            final rawData = decoded['data'];
            if (rawData is! Map) {
              throw FormatException(
                'Invalid candidate event record at line $lineNumber.',
              );
            }
            final event = StrategyCandidateLifecycleEvent.fromDatabaseMap(
              Map<String, Object?>.from(rawData),
            );
            final createdAtMs = candidateCreatedAtMs[event.candidateId];
            final eventIdentity = '${event.candidateId}|${event.eventId}';
            if (createdAtMs == null ||
                event.eventId < 1 ||
                event.evaluatedAt.millisecondsSinceEpoch < createdAtMs ||
                !candidateEventIds.add(eventIdentity) ||
                (event.latestPrice != null &&
                    (!event.latestPrice!.isFinite || event.latestPrice! <= 0)) ||
                (event.latestClosedCandleAt != null &&
                    event.latestClosedCandleAt!.isAfter(event.evaluatedAt)) ||
                (event.reachedTarget != null &&
                    (!event.reachedTarget!.multipleR.isFinite ||
                        event.reachedTarget!.multipleR <= 0 ||
                        !event.reachedTarget!.price.isFinite ||
                        event.reachedTarget!.price <= 0))) {
              throw FormatException(
                'Candidate event identity or values are invalid at line $lineNumber.',
              );
            }
            candidateEventCount++;
            break;
          default:
            throw FormatException(
              'Unknown backup record type at line $lineNumber.',
            );
        }
      }

      digestInput.close();
      digestClosed = true;

      if (!headerSeen || footer == null) {
        throw const FormatException('Backup is incomplete.');
      }
      final footerCount = footer['candle_count'];
      final footerHash = footer['sha256'];
      if (footerCount is! num ||
          footerCount.toInt() != candleCount ||
          footerHash is! String ||
          footerHash != digestOutput.value.toString()) {
        throw const FormatException(
          'Backup count or SHA-256 checksum is invalid.',
        );
      }
      if (formatVersion == 3) {
        final footerCandidateCount = footer['candidate_count'];
        final footerCandidateEventCount = footer['candidate_event_count'];
        if (footerCandidateCount is! num ||
            footerCandidateCount.toInt() != candidateCount ||
            footerCandidateEventCount is! num ||
            footerCandidateEventCount.toInt() != candidateEventCount) {
          throw const FormatException(
            'Backup candidate record counts are invalid.',
          );
        }
      } else if (candidateCount != 0 || candidateEventCount != 0) {
        throw const FormatException(
          'Legacy backup unexpectedly contains candidate records.',
        );
      }

      return _VerifiedLocalBackup(
        symbol: backupSymbol!,
        instrumentId: backupInstrumentId,
        sourceId: backupSourceId,
        candleCount: candleCount,
        candidateCount: candidateCount,
        candidateEventCount: candidateEventCount,
        formatVersion: formatVersion,
        candidateIds: Set<String>.unmodifiable(candidateIds),
        resumeCursors: Map<MarketInterval, int>.unmodifiable(resumeCursors),
      );
    } catch (_) {
      if (!digestClosed) {
        try {
          digestInput.close();
        } catch (_) {
          // Preserve the original validation error.
        }
      }
      rethrow;
    }
  }

    /// Reads JSONL records without allowing one malformed line to consume
  /// unbounded memory. Valid candle/cursor records are far smaller than this
  /// compatibility ceiling.
  Stream<String> _readBackupLines(File backupFile) async* {
    var pending = StringBuffer();

    void appendSegment(String segment) {
      if (segment.length >
          _maximumBackupRecordCharacters - pending.length) {
        throw const FormatException(
          'Backup record exceeds the maximum supported length.',
        );
      }
      pending.write(segment);
    }

    await for (final chunk in backupFile.openRead().transform(utf8.decoder)) {
      var segmentStart = 0;
      for (var index = 0; index < chunk.length; index++) {
        if (chunk.codeUnitAt(index) != 0x0A) continue;

        if (segmentStart < index) {
          appendSegment(chunk.substring(segmentStart, index));
        }
        var line = pending.toString();
        if (line.endsWith('\r')) {
          line = line.substring(0, line.length - 1);
        }
        yield line;
        pending = StringBuffer();
        segmentStart = index + 1;
      }

      if (segmentStart < chunk.length) {
        appendSegment(chunk.substring(segmentStart));
      }
    }

    if (pending.isNotEmpty) {
      var finalLine = pending.toString();
      if (finalLine.endsWith('\r')) {
        finalLine = finalLine.substring(0, finalLine.length - 1);
      }
      yield finalLine;
    }
  }

  Future<void> close() => _database.close();
}


class _VerifiedLocalBackup {
  const _VerifiedLocalBackup({
    required this.symbol,
    required this.instrumentId,
    required this.sourceId,
    required this.candleCount,
    required this.candidateCount,
    required this.candidateEventCount,
    required this.formatVersion,
    required this.candidateIds,
    required this.resumeCursors,
  });

  final String symbol;
  final String? instrumentId;
  final String? sourceId;
  final int candleCount;
  final int candidateCount;
  final int candidateEventCount;
  final int formatVersion;
  final Set<String> candidateIds;
  final Map<MarketInterval, int> resumeCursors;
}


class _DigestAccumulator implements Sink<Digest> {
  Digest? _digest;

  Digest get value {
    final digest = _digest;
    if (digest == null) {
      throw StateError('SHA-256 digest was not emitted.');
    }
    return digest;
  }

  @override
  void add(Digest value) {
    if (_digest != null) {
      throw StateError('SHA-256 digest was emitted more than once.');
    }
    _digest = value;
  }

  @override
  void close() {}
}
