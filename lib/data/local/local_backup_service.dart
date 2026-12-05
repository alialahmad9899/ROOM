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
    final estimatedTemporaryBytes = snapshot.estimatedBackupWorkingBytes;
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
        maxBytes: budget.availableForArchiveBytes,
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
    final selection =
        await _channel.invokeMapMethod<String, Object?>('openBackup');
    if (selection == null) return null;

    final selectedUri = selection['uri'];
    if (selectedUri is! String || selectedUri.isEmpty) {
      throw const FormatException(
        'لم يُرجع منتقي Android رابط النسخة الاحتياطية.',
      );
    }

    final rawFileBytes = selection['sizeBytes'];
    if (rawFileBytes != null && rawFileBytes is! num) {
      throw const FormatException('حجم ملف النسخة الاحتياطية غير صالح.');
    }
    if (rawFileBytes is num && rawFileBytes < 0) {
      throw const FormatException('حجم ملف النسخة الاحتياطية غير صالح.');
    }

    // Check capacity before Android copies the selected document into app cache.
    const restoreOverheadBytes = 8 * 1024 * 1024;
    final budget = await storageBudgetGuard.readBudget(forceRefresh: true);
    final availableForArchive = budget.availableForArchiveBytes;
    final maximumStagingBytes = availableForArchive > restoreOverheadBytes
        ? (availableForArchive - restoreOverheadBytes) ~/ 4
        : 0;
    if (maximumStagingBytes <= 0) {
      throw StateError(
        'المساحة المتاحة لا تكفي لتجهيز النسخة مع الحفاظ على هامش الأمان.',
      );
    }
    if (rawFileBytes is num && rawFileBytes.toInt() > maximumStagingBytes) {
      throw StateError(
        'حجم النسخة الاحتياطية يتجاوز المساحة الآمنة المتاحة قبل الاستعادة.',
      );
    }

    final selectedPath = await _channel.invokeMethod<String>(
      'stageBackup',
      {
        'uri': selectedUri,
        'maxBytes': maximumStagingBytes,
      },
    );
    if (selectedPath == null || selectedPath.isEmpty) {
      throw const FormatException(
        'تعذر تجهيز ملف النسخة الاحتياطية للاستعادة.',
      );
    }

    final backupFile = File(selectedPath);
    try {
      if (!await backupFile.exists()) {
        throw const FormatException(
          'لم يتم العثور على ملف النسخة الاحتياطية المؤقت.',
        );
      }

      // Recheck after staging in case available space changed during the copy.
      final fileBytes = await backupFile.length();
      final refreshedBudget =
          await storageBudgetGuard.readBudget(forceRefresh: true);
      final requiredRestoreBytes = (fileBytes * 4) + restoreOverheadBytes;
      if (refreshedBudget.availableForArchiveBytes < requiredRestoreBytes) {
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
