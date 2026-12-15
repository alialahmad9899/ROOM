abstract interface class DeviceStorageCapacityProvider {
  Future<DeviceStorageCapacity> read();
}

class DeviceStorageCapacity {
  const DeviceStorageCapacity({
    required this.totalBytes,
    required this.availableBytes,
    required this.freeBytes,
  });

  final int totalBytes;
  final int availableBytes;
  final int freeBytes;

  void validate() {
    if (totalBytes <= 0 ||
        availableBytes < 0 ||
        freeBytes < 0 ||
        availableBytes > totalBytes ||
        freeBytes > totalBytes) {
      throw const FormatException('Invalid Android storage capacity values.');
    }
  }
}

class StorageBudget {
  const StorageBudget({
    required this.totalBytes,
    required this.availableBytes,
    required this.protectedReserveBytes,
    required this.availableForArchiveBytes,
  });

  final int totalBytes;
  final int availableBytes;
  final int protectedReserveBytes;

  /// Remaining space above the protected system reserve.
  ///
  /// This is a dynamic allowance, not a fixed archive-size cap.
  final int availableForArchiveBytes;

  bool get reserveReached => availableForArchiveBytes == 0;
}

/// Computes a dynamic safety margin from the device's current free space.
///
/// The defaults are actively used to gate archive growth, but remain
/// provisional until calibrated on a real Spark 20C. Automatic retention,
/// compression and deletion policies are not enabled by this budget policy.
class StorageBudgetPolicy {
  const StorageBudgetPolicy({
    this.minimumReserveBytes = 512 * 1024 * 1024,
    this.reserveFractionOfAvailable = 0.10,
  });

  final int minimumReserveBytes;
  final double reserveFractionOfAvailable;

  StorageBudget evaluate(DeviceStorageCapacity capacity) {
    capacity.validate();
    if (minimumReserveBytes < 0 ||
        reserveFractionOfAvailable <= 0 ||
        reserveFractionOfAvailable >= 1) {
      throw ArgumentError('Invalid storage budget policy.');
    }

    final proportionalReserve =
        (capacity.availableBytes * reserveFractionOfAvailable).ceil();
    final reserve = proportionalReserve > minimumReserveBytes
        ? proportionalReserve
        : minimumReserveBytes;
    final availableForArchive = capacity.availableBytes > reserve
        ? capacity.availableBytes - reserve
        : 0;

    return StorageBudget(
      totalBytes: capacity.totalBytes,
      availableBytes: capacity.availableBytes,
      protectedReserveBytes: reserve,
      availableForArchiveBytes: availableForArchive,
    );
  }
}
