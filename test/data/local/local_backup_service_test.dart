import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/data/local/local_backup_service.dart';
import 'package:orbit_ai/data/local/sqlite_candle_store.dart';
import 'package:orbit_ai/data/local/storage_budget_guard.dart';
import 'package:orbit_ai/domain/market/candle.dart';
import 'package:orbit_ai/domain/market/device_storage_capacity.dart';
import 'package:orbit_ai/domain/market/market_interval.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(sqfliteFfiInit);

  const backupChannel = MethodChannel('com.orbitai.app/backup');
  const instrumentId = 'crypto.spot.binance.BTC.USDT';
  const sourceId = 'binance_spot_public';

  late Directory temporaryDirectory;
  late String sourceDatabasePath;
  late SqliteCandleStore sourceStore;
  late SqliteCandleStore targetStore;
  late File savedBackup;
  late File stagedBackup;

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'orbit_ai_backup_service_test_',
    );
    sourceDatabasePath = p.join(temporaryDirectory.path, 'source.db');
    sourceStore = await SqliteCandleStore.open(
      factory: databaseFactoryFfi,
      databasePath: sourceDatabasePath,
    );
    targetStore = await SqliteCandleStore.open(
      factory: databaseFactoryFfi,
      databasePath: p.join(temporaryDirectory.path, 'target.db'),
    );
    savedBackup = File(
      p.join(temporaryDirectory.path, 'saved_by_android.orbitbackup'),
    );
    stagedBackup = File(
      p.join(temporaryDirectory.path, 'staged_by_android.orbitbackup'),
    );
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(backupChannel, null);
    await sourceStore.close();
    await targetStore.close();
    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(recursive: true);
    }
  });

  StorageBudgetGuard storageGuard({
    int availableBytes = 8 * 1024 * 1024 * 1024,
  }) =>
      StorageBudgetGuard(
        capacityProvider: _FakeStorageCapacityProvider(
          availableBytes: availableBytes,
        ),
      );

  test('exports through Android file picker and restores through the channel',
      () async {
    const openTime = 1796258700000;
    final candle = Candle(
      symbol: 'BTCUSDT',
      instrumentId: instrumentId,
      transport: MarketDataTransport.rest,
      interval: MarketInterval.fifteenMinutes,
      openTimeMs: openTime,
      closeTimeMs: openTime + 899999,
      open: 42000,
      high: 42200,
      low: 41900,
      close: 42100,
      volume: 10,
      isClosed: true,
      eventTimeMs: openTime + 899999,
      receivedAtMs: openTime + 900001,
      processedAtMs: openTime + 900002,
      sourceClockOffsetMs: 0,
      sourceId: sourceId,
    );
    await sourceStore.upsertHistoricalPage(
      [candle],
      nextOpenTimeMs: openTime + 900000,
    );

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(backupChannel, (call) async {
      switch (call.method) {
        case 'saveBackup':
          final arguments = call.arguments as Map<Object?, Object?>;
          final sourcePath = arguments['path']! as String;
          final fileName = arguments['fileName']! as String;
          expect(fileName, contains('BTCUSDT'));
          await File(sourcePath).copy(savedBackup.path);
          return true;
        case 'openBackup':
          expect(await savedBackup.exists(), isTrue);
          return <String, Object?>{
            'uri': 'content://provider/saved-backup',
            // Some document providers do not expose OpenableColumns.SIZE.
            // Staging must still be bounded by the byte cap sent from Dart.
            'sizeBytes': null,
          };
        case 'stageBackup':
          final arguments = call.arguments as Map<Object?, Object?>;
          expect(arguments['uri'], 'content://provider/saved-backup');
          expect(
            arguments['maxBytes']! as int,
            greaterThan(await savedBackup.length()),
          );
          await savedBackup.copy(stagedBackup.path);
          return stagedBackup.path;
        default:
          throw MissingPluginException(
            'Unexpected backup action: ${call.method}',
          );
      }
    });

    final exportService = LocalBackupService(
      candleStore: sourceStore,
      storageBudgetGuard: storageGuard(),
    );
    final importService = LocalBackupService(
      candleStore: targetStore,
      storageBudgetGuard: storageGuard(),
    );

    final exportedName = await exportService.exportBackupToUser(
      symbol: 'BTCUSDT',
      instrumentId: instrumentId,
      sourceId: sourceId,
    );
    expect(exportedName, isNotNull);
    expect(await savedBackup.exists(), isTrue);

    final exportedRecords = await savedBackup.readAsLines();
    final header = jsonDecode(exportedRecords.first) as Map<String, dynamic>;
    expect(header['format_version'], 3);
    expect(header['instrument_id'], instrumentId);
    expect(header['source_id'], sourceId);

    final report = await importService.importBackupFromUser(
      expectedSymbol: 'BTCUSDT',
      expectedInstrumentId: instrumentId,
      expectedSourceId: sourceId,
    );

    expect(report, isNotNull);
    expect(report!.candleRecords, 1);
    expect(report.candidateRecords, 0);
    expect(report.candidateEventRecords, 0);
    expect(await savedBackup.exists(), isTrue);
    expect(await stagedBackup.exists(), isFalse);

    final restored = await targetStore.latestCandles(
      symbol: 'BTCUSDT',
      instrumentId: instrumentId,
      sourceId: sourceId,
      interval: MarketInterval.fifteenMinutes,
    );
    expect(restored, hasLength(1));
    expect(restored.single.close, candle.close);

    final cursors = await targetStore.loadResumeCursors(
      symbol: 'BTCUSDT',
      instrumentId: instrumentId,
      sourceId: sourceId,
    );
    expect(
      cursors[MarketInterval.fifteenMinutes],
      openTime + 900000,
    );
  });

  test(
    'blocks export when SQLite WAL sidecar makes the conservative estimate exceed budget',
    () async {
      final walFile = File('$sourceDatabasePath-wal');
      const walBytes = 8 * 1024 * 1024;
      await walFile.writeAsBytes(List<int>.filled(walBytes, 0));

      var saveCalls = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(backupChannel, (call) async {
        if (call.method == 'saveBackup') {
          saveCalls++;
          return true;
        }
        throw MissingPluginException('Unexpected backup action: ${call.method}');
      });

      final service = LocalBackupService(
        candleStore: sourceStore,
        storageBudgetGuard: storageGuard(
          availableBytes: 550 * 1024 * 1024,
        ),
      );

      await expectLater(
        service.exportBackupToUser(
          symbol: 'BTCUSDT',
          instrumentId: instrumentId,
          sourceId: sourceId,
        ),
        throwsStateError,
      );
      expect(saveCalls, 0);
    },
  );

  test(
    'rejects an oversized backup before asking Android to stage it',
    () async {
      var stageCalls = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(backupChannel, (call) async {
        switch (call.method) {
          case 'openBackup':
            return <String, Object?>{
              'uri': 'content://provider/oversized-backup',
              'sizeBytes': 30 * 1024 * 1024,
            };
          case 'stageBackup':
            stageCalls++;
            throw StateError(
              'stageBackup must not be called for an oversized file',
            );
          default:
            throw MissingPluginException(
              'Unexpected backup action: ${call.method}',
            );
        }
      });

      final service = LocalBackupService(
        candleStore: targetStore,
        storageBudgetGuard: storageGuard(
          availableBytes: 600 * 1024 * 1024,
        ),
      );

      await expectLater(
        service.importBackupFromUser(
          expectedSymbol: 'BTCUSDT',
          expectedInstrumentId: instrumentId,
          expectedSourceId: sourceId,
        ),
        throwsStateError,
      );
      expect(stageCalls, 0);
      expect(await stagedBackup.exists(), isFalse);
    },
  );
}

class _FakeStorageCapacityProvider implements DeviceStorageCapacityProvider {
  const _FakeStorageCapacityProvider({
    this.availableBytes = 8 * 1024 * 1024 * 1024,
  });

  final int availableBytes;

  @override
  Future<DeviceStorageCapacity> read() async => DeviceStorageCapacity(
        totalBytes: 32 * 1024 * 1024 * 1024,
        availableBytes: availableBytes,
        freeBytes: availableBytes,
      );
}
