import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/vault.dart';
import '../../settings/locale_controller.dart';
import 'wallet_repository.dart' show VaultPrefs;
import '../domain/card_fields.dart';

/// "بطاقتي" values, inside the locked wallet. Today on the device only.
/// [member] '' = me, else a family member id (owner 2026-11-24: numbers for
/// every person, like the papers).
abstract interface class MyCardRepository {
  Future<Map<CardField, String>> read([String member = '']);
  Future<void> write(Map<CardField, String> values, [String member = '']);
}

class LocalMyCardRepository implements MyCardRepository {
  LocalMyCardRepository(SharedPreferences prefs, [Uint8List? key]) : _vault = VaultPrefs(prefs, key);

  static const _key = 'wallet_card_v1';
  final VaultPrefs _vault;

  static String keyOf(String member) => member.isEmpty ? _key : '${_key}_$member';

  @override
  Future<Map<CardField, String>> read([String member = '']) async {
    final raw = await _vault.read(keyOf(member));
    if (raw == null) return {};
    final m = jsonDecode(raw) as Map<String, dynamic>;
    return {
      for (final e in m.entries) ?CardField.values.asNameMap()[e.key]: e.value as String,
    };
  }

  @override
  Future<void> write(Map<CardField, String> values, [String member = '']) =>
      _vault.write(keyOf(member), jsonEncode({
        for (final e in values.entries)
          if (e.value.trim().isNotEmpty) e.key.name: cardNormalize(e.key, e.value),
      }));
}

final myCardRepositoryProvider = Provider<MyCardRepository>(
  (ref) => LocalMyCardRepository(
      ref.watch(sharedPreferencesProvider), ref.watch(vaultKeyProvider)),
);

/// Numbers of one person ('' = me).
final cardOfProvider =
    AsyncNotifierProvider.family<CardOfController, Map<CardField, String>, String>(
        CardOfController.new);

/// My own numbers (forms, PDF export).
final myCardProvider = cardOfProvider('');

class CardOfController extends AsyncNotifier<Map<CardField, String>> {
  CardOfController(this.member);

  final String member;

  @override
  Future<Map<CardField, String>> build() => ref.watch(myCardRepositoryProvider).read(member);

  Future<void> save(Map<CardField, String> values) async {
    final repo = ref.read(myCardRepositoryProvider);
    await repo.write(values, member);
    state = AsyncData(await repo.read(member));
  }
}
