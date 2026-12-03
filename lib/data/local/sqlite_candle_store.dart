import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' as sqflite;

import '../../domain/market/candle.dart';
import '../../domain/market/candle_storage_snapshot.dart';
import '../../domain/market/market_interval.dart';
import '../../domain/market/local_backup_import_report.dart';

class SqliteCandleStore {
  SqliteCandleStore._(this._database);

  final sqflite.Database _database;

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
        version: 3,
        onCreate: (db, version) async {
          await _createCandleSchema(db);
          await _createSyncStateSchema(db);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) await _createSyncStateSchema(db);
          if (oldVersion < 3) await _migrateInstrumentMetadata(db);
        },
      ),
    );

    return SqliteCandleStore._(database);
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
        PRIMARY KEY (symbol, interval_code, open_time_ms)
      )
    ''');
    await db.execute('''
      CREATE INDEX idx_market_candles_recent
      ON market_candles(symbol, interval_code, open_time_ms DESC)
    ''');
    await db.execute('''
      CREATE INDEX idx_market_candles_instrument_recent
      ON market_candles(instrument_id, interval_code, open_time_ms DESC)
    ''');
  }

  static Future<void> _migrateInstrumentMetadata(
    sqflite.DatabaseExecutor db,
  ) async {
    await db.execute('ALTER TABLE market_candles ADD COLUMN instrument_id TEXT NOT NULL DEFAULT ""');
    await db.execute('ALTER TABLE market_candles ADD COLUMN transport TEXT NOT NULL DEFAULT "rest"');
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
    await db.execute('''
      CREATE INDEX idx_market_candles_instrument_recent
      ON market_candles(instrument_id, interval_code, open_time_ms DESC)
    ''');
  }

  static Future<void> _createSyncStateSchema(
    sqflite.DatabaseExecutor db,
  ) async {
    await db.execute('''
      CREATE TABLE market_sync_state (
        symbol TEXT NOT NULL,
        interval_code TEXT NOT NULL,
        resume_open_time_ms INTEGER NOT NULL,
        updated_at_ms INTEGER NOT NULL,
        PRIMARY KEY (symbol, interval_code)
      )
    ''');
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
    final interval = values.first.interval;
    var previousOpenTimeMs = 0;
    for (final candle in values) {
      candle.validate();
      if (candle.symbol != symbol || candle.interval != interval) {
        throw ArgumentError(
          'A historical page must contain one symbol and one interval.',
        );
      }
      if (candle.openTimeMs < previousOpenTimeMs) {
        throw ArgumentError('Historical candles must be in ascending order.');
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
        where: 'symbol = ? AND interval_code = ?',
        whereArgs: [symbol, interval.exchangeCode],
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
  }) async {
    final rows = await _database.query(
      'market_sync_state',
      columns: ['interval_code', 'resume_open_time_ms'],
      where: 'symbol = ?',
      whereArgs: [symbol],
    );

    final cursors = <MarketInterval, int>{};
    for (final row in rows) {
      cursors[MarketInterval.fromExchangeCode(
        row['interval_code']! as String,
      )] = row['resume_open_time_ms']! as int;
    }

    for (final interval in MarketInterval.values) {
      if (cursors.containsKey(interval)) continue;

      // A v1 database has no reliable record of how far its REST history
      // reconciliation completed. Replay from its earliest stored candle so
      // any gaps inside the retained legacy window are checked again.
      final earliest = await _database.query(
        'market_candles',
        columns: ['open_time_ms'],
        where: 'symbol = ? AND interval_code = ?',
        whereArgs: [symbol, interval.exchangeCode],
        orderBy: 'open_time_ms ASC',
        limit: 1,
      );
      if (earliest.isEmpty) continue;

      final cursor = earliest.first['open_time_ms']! as int;
      cursors[interval] = cursor;
      await _database.insert(
        'market_sync_state',
        {
          'symbol': symbol,
          'interval_code': interval.exchangeCode,
          'resume_open_time_ms': cursor,
          'updated_at_ms': DateTime.now().toUtc().millisecondsSinceEpoch,
        },
        conflictAlgorithm: sqflite.ConflictAlgorithm.ignore,
      );
    }

    return Map<MarketInterval, int>.unmodifiable(cursors);
  }

  Future<void> _upsertAllInTransaction(
    sqflite.DatabaseExecutor transaction,
    List<Candle> values,
  ) async {
    for (final candle in values) {
      final candleMap = candle.toDatabaseMap();
      final key = [
        candle.symbol,
        candle.interval.exchangeCode,
        candle.openTimeMs,
      ];

      // Avoid a SELECT for every candle. INSERT OR IGNORE creates a missing
      // row; the conditional UPDATE then accepts only an equal/newer event.
      // This syntax works with the older SQLite versions on Android API 21.
      await transaction.insert(
        'market_candles',
        candleMap,
        conflictAlgorithm: sqflite.ConflictAlgorithm.ignore,
      );
      await transaction.update(
        'market_candles',
        candleMap,
        where: '''
          symbol = ? AND interval_code = ? AND open_time_ms = ?
          AND event_time_ms <= ?
        ''',
        whereArgs: [...key, candle.eventTimeMs],
      );
    }
  }

  Future<List<Candle>> latestCandles({
    required String symbol,
    required MarketInterval interval,
    int limit = 1,
  }) async {
    if (limit < 1 || limit > 1000) {
      throw ArgumentError.value(limit, 'limit', 'Must be between 1 and 1000.');
    }

    final rows = await _database.query(
      'market_candles',
      where: 'symbol = ? AND interval_code = ?',
      whereArgs: [symbol, interval.exchangeCode],
      orderBy: 'open_time_ms DESC',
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

    final clauses = <String>[
      'symbol = ?',
      'interval_code = ?',
    ];
    final args = <Object?>[
      symbol,
      interval.exchangeCode,
    ];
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
  }) async {
    final pageSizeRows = await _database.rawQuery('PRAGMA page_size');
    final pageCountRows = await _database.rawQuery('PRAGMA page_count');
    final reusableRows = await _database.rawQuery('PRAGMA freelist_count');
    final counts = await _database.rawQuery(
      '''
        SELECT interval_code, COUNT(*) AS candle_count
        FROM market_candles
        WHERE symbol = ?
        GROUP BY interval_code
      ''',
      [symbol],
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

    return CandleStorageSnapshot(
      databaseFileBytes: databaseFileBytes,
      databasePageSizeBytes: pageSize,
      databasePageCount: pageCount,
      reusablePageCount: reusablePages,
      totalCandleCount: totalCandles,
      candleCountsByInterval: Map<MarketInterval, int>.unmodifiable(
        countsByInterval,
      ),
    );
  }

  int _readPragmaInt(List<Map<String, Object?>> rows) {
    if (rows.isEmpty || rows.single.isEmpty) return 0;
    return (rows.single.values.single as num).toInt();
  }

  /// Exports candles and REST resume cursors into a checksummed JSONL file.
  ///
  /// Records are streamed in bounded pages so the complete archive is never
  /// materialized in memory. A read transaction keeps the export consistent.
  Future<File> exportBackup({
    required String symbol,
    required Directory directory,
    int pageSize = 500,
  }) async {
    if (symbol.isEmpty) {
      throw ArgumentError.value(symbol, 'symbol', 'Cannot be empty.');
    }
    if (pageSize < 1 || pageSize > 1000) {
      throw ArgumentError.value(pageSize, 'pageSize', 'Must be between 1 and 1000.');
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

    void writeHashedRecord(Map<String, Object?> record) {
      final line = jsonEncode(record);
      output.writeln(line);
      digestInput.add(utf8.encode('$line\n'));
    }

    try {
      await _database.transaction((transaction) async {
        writeHashedRecord({
          'record': 'header',
          'format_version': 1,
          'symbol': symbol,
          'exported_at_utc': DateTime.now().toUtc().toIso8601String(),
        });

        for (final interval in MarketInterval.values) {
          var afterOpenTimeMs = 0;
          while (true) {
            final rows = await transaction.query(
              'market_candles',
              where: '''
                symbol = ? AND interval_code = ? AND open_time_ms > ?
              ''',
              whereArgs: [
                symbol,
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
          where: 'symbol = ?',
          whereArgs: [symbol],
          orderBy: 'interval_code ASC',
        );
        for (final cursor in cursors) {
          writeHashedRecord({
            'record': 'cursor',
            'symbol': cursor['symbol'],
            'interval_code': cursor['interval_code'],
            'resume_open_time_ms': cursor['resume_open_time_ms'],
          });
        }
      });

      digestInput.close();
      digestClosed = true;
      output.writeln(
        jsonEncode({
          'record': 'footer',
          'candle_count': candleCount,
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
      await output.close();
      if (await file.exists()) {
        await file.delete();
      }
      rethrow;
    }
  }

  /// Validates a backup completely before applying any database changes.
  ///
  /// The second pass merges candles and cursors in a single SQLite transaction.
  /// Existing newer candle revisions and newer resume cursors are preserved.
  Future<LocalBackupImportReport> importBackup(
    File backupFile, {
    String? expectedSymbol,
  }) async {
    final verified = await _verifyBackup(
      backupFile,
      expectedSymbol: expectedSymbol,
    );

    await _database.transaction((transaction) async {
      final pendingCandles = <Candle>[];

      await for (final line in backupFile
          .openRead()
          .transform(utf8.decoder)
          .transform(const LineSplitter())) {
        final decoded = jsonDecode(line);
        if (decoded is! Map<String, dynamic> ||
            decoded['record'] != 'candle') {
          continue;
        }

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
      }

      if (pendingCandles.isNotEmpty) {
        await _upsertAllInTransaction(transaction, pendingCandles);
      }

      for (final entry in verified.resumeCursors.entries) {
        final interval = entry.key;
        final backupCursor = entry.value;
        final existing = await transaction.query(
          'market_sync_state',
          columns: ['resume_open_time_ms'],
          where: 'symbol = ? AND interval_code = ?',
          whereArgs: [verified.symbol, interval.exchangeCode],
          limit: 1,
        );

        if (existing.isEmpty) {
          await transaction.insert('market_sync_state', {
            'symbol': verified.symbol,
            'interval_code': interval.exchangeCode,
            'resume_open_time_ms': backupCursor,
            'updated_at_ms': DateTime.now().toUtc().millisecondsSinceEpoch,
          });
          continue;
        }

        final currentCursor =
            existing.first['resume_open_time_ms']! as int;
        if (backupCursor > currentCursor) {
          await transaction.update(
            'market_sync_state',
            {
              'resume_open_time_ms': backupCursor,
              'updated_at_ms': DateTime.now().toUtc().millisecondsSinceEpoch,
            },
            where: 'symbol = ? AND interval_code = ?',
            whereArgs: [verified.symbol, interval.exchangeCode],
          );
        }
      }
    });

    return LocalBackupImportReport(
      symbol: verified.symbol,
      candleRecords: verified.candleCount,
      cursorRecords: verified.resumeCursors.length,
    );
  }

  Future<_VerifiedLocalBackup> _verifyBackup(
    File backupFile, {
    String? expectedSymbol,
  }) async {
    if (!await backupFile.exists()) {
      throw const FormatException('Backup file does not exist.');
    }

    final digestOutput = _DigestAccumulator();
    final digestInput = sha256.startChunkedConversion(digestOutput);
    var digestClosed = false;
    var lineNumber = 0;
    var candleCount = 0;
    var headerSeen = false;
    Map<String, dynamic>? footer;
    String? backupSymbol;
    final resumeCursors = <MarketInterval, int>{};

    try {
      await for (final line in backupFile
          .openRead()
          .transform(utf8.decoder)
          .transform(const LineSplitter())) {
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
          if (recordType != 'header' ||
              decoded['format_version'] != 1 ||
              decoded['symbol'] is! String ||
              (decoded['symbol'] as String).isEmpty) {
            throw const FormatException('Unsupported ORBIT AI backup header.');
          }
          backupSymbol = decoded['symbol'] as String;
          if (expectedSymbol != null && backupSymbol != expectedSymbol) {
            throw FormatException(
              'Backup symbol $backupSymbol does not match $expectedSymbol.',
            );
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
            candleCount++;
            break;
          case 'cursor':
            if (decoded['symbol'] != backupSymbol ||
                decoded['interval_code'] is! String ||
                decoded['resume_open_time_ms'] is! num) {
              throw FormatException('Invalid cursor record at line $lineNumber.');
            }
            final interval = MarketInterval.fromExchangeCode(
              decoded['interval_code'] as String,
            );
            final cursor =
                (decoded['resume_open_time_ms'] as num).toInt();
            if (cursor <= 0 || resumeCursors.containsKey(interval)) {
              throw FormatException('Invalid or duplicate cursor at line $lineNumber.');
            }
            resumeCursors[interval] = cursor;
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

      return _VerifiedLocalBackup(
        symbol: backupSymbol!,
        candleCount: candleCount,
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

  Future<void> close() => _database.close();
}


class _VerifiedLocalBackup {
  const _VerifiedLocalBackup({
    required this.symbol,
    required this.candleCount,
    required this.resumeCursors,
  });

  final String symbol;
  final int candleCount;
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
