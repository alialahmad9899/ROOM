import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/vault.dart';
import '../../settings/locale_controller.dart';
import 'my_card_repository.dart';
import 'wallet_doc.dart';
import 'wallet_repository.dart';

enum Relation { spouse, child, parent, sibling, other }

/// A family member with an own file in "أوراقي" (owner spec: full files
/// for family members).
class FamilyMember {
  const FamilyMember({
    required this.id,
    required this.name,
    required this.relation,
    this.birthDate,
    this.note = '',
    this.officeOk = false,
  });

  final String id;
  final String name;
  final Relation relation;
  final DateTime? birthDate;
  final String note;

  /// Round 18 (owner, GDPR): an ADULT member's papers go into "خلّي المكتب
  /// يشوف ملفي" only when he agreed ("هو موافق"). Minors are covered by the
  /// parent's own consent.
  final bool officeOk;

  /// Under 18 by the birth date. No birth date = treated as adult (asks).
  bool minorOn(DateTime now) => birthDate != null && ageOn(birthDate!, now) < 18;

  /// May this member's papers be in the office copy?
  bool sharedWithOffice(DateTime now) => minorOn(now) || officeOk;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'relation': relation.name,
        'birthDate': birthDate?.toIso8601String(),
        'note': note,
        if (officeOk) 'officeOk': true,
      };

  static FamilyMember fromJson(Map<String, dynamic> j) => FamilyMember(
        id: j['id'] as String,
        name: j['name'] as String? ?? '',
        relation: Relation.values.asNameMap()[j['relation']] ?? Relation.other,
        birthDate: j['birthDate'] == null ? null : DateTime.tryParse(j['birthDate'] as String),
        note: j['note'] as String? ?? '',
        officeOk: j['officeOk'] as bool? ?? false,
      );
}

/// Age in whole years on [now].
int ageOn(DateTime birth, DateTime now) {
  var a = now.year - birth.year;
  if (now.month < birth.month || (now.month == birth.month && now.day < birth.day)) a--;
  return a;
}

/// Papers of one person: '' = me. Older papers only had a typed name; they
/// belong to the member with that name.
List<WalletDoc> docsOf(String memberId, List<WalletDoc> docs, List<FamilyMember> family) {
  final byName = {for (final m in family) m.name: m.id};
  String owner(WalletDoc d) =>
      d.memberId.isNotEmpty ? d.memberId : (d.person.isEmpty ? '' : (byName[d.person] ?? d.person));
  return docs.where((d) => owner(d) == memberId).toList();
}

/// Family members, today on the device only (later on the server).
abstract interface class FamilyRepository {
  Future<List<FamilyMember>> list();
  Future<FamilyMember> save(FamilyMember m);
  Future<void> delete(String id);
}

class LocalFamilyRepository implements FamilyRepository {
  LocalFamilyRepository(SharedPreferences prefs, [Uint8List? key]) : _vault = VaultPrefs(prefs, key);

  static const _key = 'wallet_family_v1';
  final VaultPrefs _vault;

  Future<List<FamilyMember>> _read() async {
    final raw = await _vault.read(_key);
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => FamilyMember.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> _write(List<FamilyMember> all) =>
      _vault.write(_key, jsonEncode([for (final m in all) m.toJson()]));

  /// In the order they were added.
  @override
  Future<List<FamilyMember>> list() => _read();

  @override
  Future<FamilyMember> save(FamilyMember m) async {
    final all = await _read();
    final i = all.indexWhere((x) => x.id == m.id);
    i < 0 ? all.add(m) : all[i] = m;
    await _write(all);
    return m;
  }

  @override
  Future<void> delete(String id) async =>
      _write((await _read()).where((m) => m.id != id).toList());
}

final familyRepositoryProvider = Provider<FamilyRepository>(
  (ref) => LocalFamilyRepository(
      ref.watch(sharedPreferencesProvider), ref.watch(vaultKeyProvider)),
);

final familyProvider =
    AsyncNotifierProvider<FamilyController, List<FamilyMember>>(FamilyController.new);

class FamilyController extends AsyncNotifier<List<FamilyMember>> {
  @override
  Future<List<FamilyMember>> build() => ref.watch(familyRepositoryProvider).list();

  Future<FamilyMember> save({
    String? id,
    required String name,
    required Relation relation,
    DateTime? birthDate,
    String note = '',
    bool officeOk = false,
  }) async {
    final repo = ref.read(familyRepositoryProvider);
    final now = DateTime.now();
    final m = await repo.save(FamilyMember(
      id: id ?? 'm-${now.microsecondsSinceEpoch}-${Random().nextInt(1 << 16)}',
      name: name.trim(),
      relation: relation,
      birthDate: birthDate,
      note: note.trim(),
      officeOk: officeOk,
    ));
    state = AsyncData(await repo.list());
    return m;
  }

  /// Removes the member and all of their papers.
  Future<void> delete(FamilyMember m) async {
    final docs = ref.read(walletProvider).value ?? const <WalletDoc>[];
    final family = state.value ?? const <FamilyMember>[];
    for (final d in docsOf(m.id, docs, family)) {
      await ref.read(walletProvider.notifier).delete(d.id);
    }
    await ref.read(myCardRepositoryProvider).write(const {}, m.id);
    ref.invalidate(cardOfProvider(m.id));
    final repo = ref.read(familyRepositoryProvider);
    await repo.delete(m.id);
    state = AsyncData(await repo.list());
  }
}
