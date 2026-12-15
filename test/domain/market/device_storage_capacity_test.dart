import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/data/local/storage_budget_guard.dart';
import 'package:orbit_ai/domain/market/device_storage_capacity.dart';

void main() {
  group('StorageBudgetPolicy', () {
    const policy = StorageBudgetPolicy();

    test('reserves the greater of minimum and proportional free space', () {
      const capacity = DeviceStorageCapacity(
        totalBytes: 128 * 1024 * 1024 * 1024,
        availableBytes: 8 * 1024 * 1024 * 1024,
        freeBytes: 8 * 1024 * 1024 * 1024,
      );

      final budget = policy.evaluate(capacity);

      expect(
        budget.protectedReserveBytes,
        (capacity.availableBytes * 0.10).ceil(),
      );
      expect(
        budget.availableForArchiveBytes,
        capacity.availableBytes - budget.protectedReserveBytes,
      );
      expect(budget.reserveReached, isFalse);
    });

    test('uses the minimum reserve when the proportional amount is smaller',
        () {
      const capacity = DeviceStorageCapacity(
        totalBytes: 64 * 1024 * 1024 * 1024,
        availableBytes: 1024 * 1024 * 1024,
        freeBytes: 1024 * 1024 * 1024,
      );

      final budget = policy.evaluate(capacity);

      expect(budget.protectedReserveBytes, 512 * 1024 * 1024);
      expect(budget.availableForArchiveBytes, 512 * 1024 * 1024);
    });

    test('does not allow archive growth when current free space is below reserve',
        () {
      const capacity = DeviceStorageCapacity(
        totalBytes: 32 * 1024 * 1024 * 1024,
        availableBytes: 256 * 1024 * 1024,
        freeBytes: 256 * 1024 * 1024,
      );

      final budget = policy.evaluate(capacity);

      expect(budget.protectedReserveBytes, 512 * 1024 * 1024);
      expect(budget.availableForArchiveBytes, 0);
      expect(budget.reserveReached, isTrue);
    });

    test('grows with available storage instead of imposing a fixed cap', () {
      const smallCapacity = DeviceStorageCapacity(
        totalBytes: 32 * 1024 * 1024 * 1024,
        availableBytes: 4 * 1024 * 1024 * 1024,
        freeBytes: 4 * 1024 * 1024 * 1024,
      );
      const largeCapacity = DeviceStorageCapacity(
        totalBytes: 128 * 1024 * 1024 * 1024,
        availableBytes: 32 * 1024 * 1024 * 1024,
        freeBytes: 32 * 1024 * 1024 * 1024,
      );

      final smallBudget = policy.evaluate(smallCapacity);
      final largeBudget = policy.evaluate(largeCapacity);

      expect(
        largeBudget.availableForArchiveBytes,
        greaterThan(smallBudget.availableForArchiveBytes),
      );
    });

    test('rejects impossible capacity values', () {
      const invalid = DeviceStorageCapacity(
        totalBytes: 1024,
        availableBytes: 2048,
        freeBytes: 2048,
      );

      expect(() => policy.evaluate(invalid), throwsFormatException);
    });
  });

  group('StorageBudgetGuard', () {
    test('caches capacity measurements and refreshes on request', () async {
      final provider = _FakeStorageProvider(
        const DeviceStorageCapacity(
          totalBytes: 16 * 1024 * 1024 * 1024,
          availableBytes: 4 * 1024 * 1024 * 1024,
          freeBytes: 4 * 1024 * 1024 * 1024,
        ),
      );
      final guard = StorageBudgetGuard(
        capacityProvider: provider,
        cacheDuration: const Duration(minutes: 1),
      );

      final first = await guard.readBudget();
      final cached = await guard.readBudget();
      expect(provider.readCount, 1);
      expect(cached.availableForArchiveBytes, first.availableForArchiveBytes);

      await guard.readBudget(forceRefresh: true);
      expect(provider.readCount, 2);
    });

    test('coalesces concurrent requests into one platform storage read', () async {
      final provider = _DeferredStorageProvider();
      final guard = StorageBudgetGuard(
        capacityProvider: provider,
        cacheDuration: const Duration(minutes: 1),
      );

      final first = guard.readBudget();
      final forced = guard.readBudget(forceRefresh: true);
      final archiveCheck = guard.canGrowArchive(requiredBytes: 1024);

      expect(provider.readCount, 1);
      provider.complete(
        const DeviceStorageCapacity(
          totalBytes: 16 * 1024 * 1024 * 1024,
          availableBytes: 4 * 1024 * 1024 * 1024,
          freeBytes: 4 * 1024 * 1024 * 1024,
        ),
      );

      final results = await Future.wait([first, forced]);
      expect(results, hasLength(2));
      expect(results[0].availableForArchiveBytes,
          results[1].availableForArchiveBytes);
      expect(await archiveCheck, isTrue);
      expect(provider.readCount, 1);
    });

    test('clears a failed in-flight measurement so a later read can retry', () async {
      final provider = _RetryableDeferredStorageProvider();
      final guard = StorageBudgetGuard(
        capacityProvider: provider,
        cacheDuration: const Duration(minutes: 1),
      );

      final first = guard.readBudget();
      final concurrent = guard.readBudget(forceRefresh: true);
      expect(provider.readCount, 1);
      provider.fail(StateError('temporary platform failure'));

      await Future.wait([
        expectLater(first, throwsStateError),
        expectLater(concurrent, throwsStateError),
      ]);

      provider.capacity = const DeviceStorageCapacity(
        totalBytes: 16 * 1024 * 1024 * 1024,
        availableBytes: 4 * 1024 * 1024 * 1024,
        freeBytes: 4 * 1024 * 1024 * 1024,
      );
      provider.nextRead = Completer<DeviceStorageCapacity>();

      final retry = guard.readBudget(forceRefresh: true);
      expect(provider.readCount, 2);
      provider.completeRetry();
      final budget = await retry;
      expect(budget.availableForArchiveBytes, greaterThan(0));
      expect(provider.readCount, 2);
    });

    test('fails closed when Android storage capacity cannot be read', () async {
      final guard = StorageBudgetGuard(
        capacityProvider: _FailingStorageProvider(),
      );

      expect(await guard.canGrowArchive(), isFalse);
    });

    test('denies archive growth at the protected reserve', () async {
      final guard = StorageBudgetGuard(
        capacityProvider: _FakeStorageProvider(
          const DeviceStorageCapacity(
            totalBytes: 16 * 1024 * 1024 * 1024,
            availableBytes: 128 * 1024 * 1024,
            freeBytes: 128 * 1024 * 1024,
          ),
        ),
      );

      expect(await guard.canGrowArchive(), isFalse);
    });

    test('checks the estimated write size against remaining archive allowance',
        () async {
      final guard = StorageBudgetGuard(
        capacityProvider: _FakeStorageProvider(
          const DeviceStorageCapacity(
            totalBytes: 16 * 1024 * 1024 * 1024,
            availableBytes: 513 * 1024 * 1024,
            freeBytes: 513 * 1024 * 1024,
          ),
        ),
      );

      expect(await guard.canGrowArchive(requiredBytes: 1024 * 1024), isTrue);
      expect(
        await guard.canGrowArchive(requiredBytes: 1024 * 1024 + 1),
        isFalse,
      );
    });

    test('rejects negative estimated write sizes', () async {
      final guard = StorageBudgetGuard(
        capacityProvider: _FakeStorageProvider(
          const DeviceStorageCapacity(
            totalBytes: 16 * 1024 * 1024 * 1024,
            availableBytes: 4 * 1024 * 1024 * 1024,
            freeBytes: 4 * 1024 * 1024 * 1024,
          ),
        ),
      );

      await expectLater(
        guard.canGrowArchive(requiredBytes: -1),
        throwsArgumentError,
      );
    });

    test('force refresh sees capacity after space becomes available', () async {
      final provider = _MutableStorageProvider(
        const DeviceStorageCapacity(
          totalBytes: 16 * 1024 * 1024 * 1024,
          availableBytes: 128 * 1024 * 1024,
          freeBytes: 128 * 1024 * 1024,
        ),
      );
      final guard = StorageBudgetGuard(
        capacityProvider: provider,
        cacheDuration: const Duration(minutes: 5),
      );

      expect(await guard.canGrowArchive(), isFalse);

      provider.capacity = const DeviceStorageCapacity(
        totalBytes: 16 * 1024 * 1024 * 1024,
        availableBytes: 4 * 1024 * 1024 * 1024,
        freeBytes: 4 * 1024 * 1024 * 1024,
      );

      expect(await guard.canGrowArchive(forceRefresh: true), isTrue);
      expect(provider.readCount, 2);
    });
  });
}

class _DeferredStorageProvider implements DeviceStorageCapacityProvider {
  final Completer<DeviceStorageCapacity> _completer =
      Completer<DeviceStorageCapacity>();
  int readCount = 0;

  @override
  Future<DeviceStorageCapacity> read() {
    readCount++;
    return _completer.future;
  }

  void complete(DeviceStorageCapacity capacity) => _completer.complete(capacity);
}

class _RetryableDeferredStorageProvider
    implements DeviceStorageCapacityProvider {
  int readCount = 0;
  DeviceStorageCapacity? capacity;
  Completer<DeviceStorageCapacity>? nextRead =
      Completer<DeviceStorageCapacity>();

  @override
  Future<DeviceStorageCapacity> read() {
    readCount++;
    final pending = nextRead;
    if (pending == null) {
      final current = capacity;
      if (current == null) throw StateError('No retry capacity configured.');
      return Future.value(current);
    }
    return pending.future;
  }

  void fail(Object error) => nextRead!.completeError(error);

  void completeRetry() {
    final pending = nextRead;
    if (pending == null) throw StateError('No retry is pending.');
    pending.complete(capacity!);
    nextRead = null;
  }
}

class _FakeStorageProvider implements DeviceStorageCapacityProvider {
  _FakeStorageProvider(this.capacity);

  final DeviceStorageCapacity capacity;
  int readCount = 0;

  @override
  Future<DeviceStorageCapacity> read() async {
    readCount++;
    return capacity;
  }
}

class _MutableStorageProvider implements DeviceStorageCapacityProvider {
  _MutableStorageProvider(this.capacity);

  DeviceStorageCapacity capacity;
  int readCount = 0;

  @override
  Future<DeviceStorageCapacity> read() async {
    readCount++;
    return capacity;
  }
}

class _FailingStorageProvider implements DeviceStorageCapacityProvider {
  @override
  Future<DeviceStorageCapacity> read() {
    throw StateError('Storage statistics are unavailable.');
  }
}
