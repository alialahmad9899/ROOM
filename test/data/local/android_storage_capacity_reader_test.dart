import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/data/local/android_storage_capacity_reader.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.orbitai.app/storage');
  const reader = AndroidStorageCapacityReader();

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('reads and validates Android StatFs capacity values', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'readCapacity');
      return <String, Object?>{
        'totalBytes': 16 * 1024 * 1024 * 1024,
        'availableBytes': 4 * 1024 * 1024 * 1024,
        'freeBytes': 4 * 1024 * 1024 * 1024,
      };
    });

    final capacity = await reader.read();

    expect(capacity.totalBytes, 16 * 1024 * 1024 * 1024);
    expect(capacity.availableBytes, 4 * 1024 * 1024 * 1024);
    expect(capacity.freeBytes, 4 * 1024 * 1024 * 1024);
  });

  test('rejects a missing platform response', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async => null);

    await expectLater(reader.read(), throwsFormatException);
  });

  test('rejects incomplete platform capacity fields', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      return <String, Object?>{
        'totalBytes': 1024,
        'availableBytes': 512,
      };
    });

    await expectLater(reader.read(), throwsFormatException);
  });

  test('rejects impossible values returned by Android', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      return <String, Object?>{
        'totalBytes': 1024,
        'availableBytes': 2048,
        'freeBytes': 1024,
      };
    });

    await expectLater(reader.read(), throwsFormatException);
  });
}
