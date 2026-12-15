import '../../domain/market/device_storage_capacity.dart';

/// Caches the device-space reading and fails closed when Android cannot
/// provide a trustworthy measurement. No cleanup or data deletion is done.
class StorageBudgetGuard {
  StorageBudgetGuard({
    required this.capacityProvider,
    this.policy = const StorageBudgetPolicy(),
    this.cacheDuration = const Duration(seconds: 30),
  });

  final DeviceStorageCapacityProvider capacityProvider;
  final StorageBudgetPolicy policy;
  final Duration cacheDuration;

  DateTime? _lastReadAt;
  StorageBudget? _cachedBudget;
  Object? _cachedError;
  Future<StorageBudget>? _pendingRead;

  Future<StorageBudget> readBudget({bool forceRefresh = false}) async {
    // REST and WebSocket can request a capacity check in the same event loop.
    // Share the in-flight StatFs call rather than issuing concurrent platform
    // channel reads for the same storage volume.
    final pendingRead = _pendingRead;
    if (pendingRead != null) return pendingRead;

    final now = DateTime.now();
    final lastReadAt = _lastReadAt;
    if (!forceRefresh &&
        lastReadAt != null &&
        now.difference(lastReadAt) < cacheDuration) {
      final cachedError = _cachedError;
      if (cachedError != null) {
        throw StateError('Storage measurement failed: $cachedError');
      }
      final cached = _cachedBudget;
      if (cached != null) return cached;
    }

    final request = _readFreshBudget(now);
    _pendingRead = request;
    try {
      return await request;
    } finally {
      if (identical(_pendingRead, request)) {
        _pendingRead = null;
      }
    }
  }

  Future<StorageBudget> _readFreshBudget(DateTime requestedAt) async {
    _lastReadAt = requestedAt;
    try {
      final capacity = await capacityProvider.read();
      final budget = policy.evaluate(capacity);
      _cachedBudget = budget;
      _cachedError = null;
      return budget;
    } catch (error) {
      _cachedBudget = null;
      _cachedError = error;
      rethrow;
    }
  }

  /// Returns false when the reserve has been reached or capacity cannot be
  /// measured. This protects the local archive without deleting user data.
  Future<bool> canGrowArchive({
    bool forceRefresh = false,
    int requiredBytes = 0,
  }) async {
    if (requiredBytes < 0) {
      throw ArgumentError.value(requiredBytes, 'requiredBytes');
    }
    try {
      final budget = await readBudget(forceRefresh: forceRefresh);
      return budget.availableForArchiveBytes > 0 &&
          budget.availableForArchiveBytes >= requiredBytes;
    } catch (_) {
      return false;
    }
  }
}
