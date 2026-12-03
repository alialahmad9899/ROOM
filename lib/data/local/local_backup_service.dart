import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../../domain/market/local_backup_import_report.dart';
import 'sqlite_candle_store.dart';
import 'storage_budget_guard.dart';

/// Uses Android's Storage Access Framework so no broad storage permission is
/// required to save a backup or select a backup file.
class LocalBackupService {
  const LocalBackupService({
    required this.candleStore,
    required this.storageBudgetGuard,
    this._channel = const MethodChannel('com.orbitai.app/backup'),
  });

  final SqliteCandleStore candleStore;
  final StorageBudgetGuard storageBudgetGuard;
  final MethodChannel _channel;

  Future<String?> exportBackupToUser({
    required String symbol,
    required String instrumentId,
    required String sourceId,
  }) async {
    final snapshot = await candleStore.storageSnapshot(
      symbol: symbol,
      instrumentId: instrumentId,
      sourceId: sourceId,
    );
    final budget = await storageBudgetGuard.readBudget(forceRefresh: true);
    final estimatedTemporaryBytes =
        (snapshot.databaseFileBytes * 4) + 8 * 1024 * 1024;
    if (budget.availableForArchiveBytes < estimatedTemporaryBytes) {
      throw StateError(
        'المساحة المتاحة لا تكفي لإنشاء نسخة احتياطية مؤقتة مع الحفاظ على هامش الأمان.',
      );
    }

    final temporaryDirectory =
        await Directory.systemTemp.createTemp('orbit_ai_backup_export_');
    try {
      final backupFile = await candleStore.exportBackup(
        symbol: symbol,
        instrumentId: instrumentId,
        sourceId: sourceId,
        directory: temporaryDirectory,
      );
      final saved = await _channel.invokeMethod<bool>(
        'saveBackup',
        {
          'path': backupFile.path,
          'fileName': p.basename(backupFile.path),
        },
      );
      if (saved != true) return null;
      return p.basename(backupFile.path);
    } finally {
      if (await temporaryDirectory.exists()) {
        await temporaryDirectory.delete(recursive: true);
      }
    }
  }

  Future<LocalBackupImportReport?> importBackupFromUser({
    String? expectedSymbol,
    String? expectedInstrumentId,
    String? expectedSourceId,
  }) async {
    final selectedPath = await _channel.invokeMethod<String>('openBackup');
    if (selectedPath == null || selectedPath.isEmpty) return null;

    final backupFile = File(selectedPath);
    try {
      if (!await backupFile.exists()) {
        throw const FormatException('لم يتم العثور على ملف النسخة الاحتياطية.');
      }

      final fileBytes = await backupFile.length();
      final budget = await storageBudgetGuard.readBudget(forceRefresh: true);
      final requiredRestoreBytes = (fileBytes * 4) + 8 * 1024 * 1024;
      if (budget.availableForArchiveBytes < requiredRestoreBytes) {
        throw StateError(
          'المساحة المتاحة لا تكفي لاستعادة النسخة مع الحفاظ على هامش الأمان.',
        );
      }

      return await candleStore.importBackup(
        backupFile,
        expectedSymbol: expectedSymbol,
        expectedInstrumentId: expectedInstrumentId,
        expectedSourceId: expectedSourceId,
      );
    } finally {
      if (await backupFile.exists()) {
        await backupFile.delete();
      }
    }
  }
}
