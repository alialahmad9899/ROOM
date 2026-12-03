import 'package:flutter/services.dart';

import '../../domain/market/device_storage_capacity.dart';

class AndroidStorageCapacityReader implements DeviceStorageCapacityProvider {
  const AndroidStorageCapacityReader({
    this._channel = const MethodChannel('com.orbitai.app/storage'),
  });

  final MethodChannel _channel;

  @override
  Future<DeviceStorageCapacity> read() async {
    final values = await _channel.invokeMapMethod<String, Object?>(
      'readCapacity',
    );
    if (values == null) {
      throw const FormatException('Android storage capacity was unavailable.');
    }

    final total = values['totalBytes'];
    final available = values['availableBytes'];
    final free = values['freeBytes'];
    if (total is! num || available is! num || free is! num) {
      throw const FormatException('Android returned incomplete storage data.');
    }

    final capacity = DeviceStorageCapacity(
      totalBytes: total.toInt(),
      availableBytes: available.toInt(),
      freeBytes: free.toInt(),
    );
    capacity.validate();
    return capacity;
  }
}
