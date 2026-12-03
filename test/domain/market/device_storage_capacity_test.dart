import 'package:flutter_test/flutter_test.dart';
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
}
