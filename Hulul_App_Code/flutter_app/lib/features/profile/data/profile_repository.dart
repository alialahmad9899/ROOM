import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../auth/auth_repository.dart';
import '../../settings/locale_controller.dart';
import 'profile.dart';

/// Basic data storage. Today on the device (temporary, owner 2026-11-23);
/// later the server account replaces this class.
abstract interface class ProfileRepository {
  Future<Profile> load();
  Future<void> save(Profile p);
}

class LocalProfileRepository implements ProfileRepository {
  LocalProfileRepository(this._prefs);

  static const _key = 'profile_v1';
  final SharedPreferences _prefs;

  @override
  Future<Profile> load() async {
    final raw = _prefs.getString(_key);
    return raw == null ? const Profile() : Profile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  @override
  Future<void> save(Profile p) => _prefs.setString(_key, jsonEncode(cleanProfile(p).toJson()));

  /// Sign-out / account deleted: the device copy goes (shared phones).
  Future<void> clear() => _prefs.remove(_key);
}

/// Trimmed, insurance number without spaces in capitals (server checks it).
Profile cleanProfile(Profile p) => Profile(
      name: p.name.trim(),
      birthDate: p.birthDate,
      phone: p.phone.trim(),
      insurer: p.insurer.trim(),
      insuranceNo: p.insuranceNo.trim().replaceAll(' ', '').toUpperCase(),
      city: p.city.trim(),
    );

/// Signed in: the account row in "profiles" (RLS: only the person and
/// staff), with a copy on the device for offline reading.
class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository(this._local);

  final LocalProfileRepository _local;
  sb.SupabaseClient get _db => sb.Supabase.instance.client;
  String? get _uid => _db.auth.currentUser?.id;

  @override
  Future<Profile> load() async {
    final uid = _uid;
    if (uid == null) return _local.load();
    Map<String, dynamic>? row;
    try {
      row = await _db
          .from('profiles')
          .select('name, birth_date, phone, insurer, insurance_no, city')
          .eq('id', uid)
          .maybeSingle();
    } on sb.PostgrestException {
      // Column "city" not on the server yet (migration 0036): read without it.
      row = await _db
          .from('profiles')
          .select('name, birth_date, phone, insurer, insurance_no')
          .eq('id', uid)
          .maybeSingle();
    }
    if (row == null) return const Profile();
    final p = Profile(
      name: row['name'] as String? ?? '',
      birthDate: DateTime.tryParse(row['birth_date'] as String? ?? ''),
      phone: row['phone'] as String? ?? '',
      insurer: row['insurer'] as String? ?? '',
      insuranceNo: row['insurance_no'] as String? ?? '',
      city: row['city'] as String? ?? '',
    );
    await _local.save(p);
    return p;
  }

  @override
  Future<void> save(Profile p) async {
    final uid = _uid;
    if (uid == null) throw StateError('not signed in');
    final c = cleanProfile(p);
    final b = c.birthDate;
    final data = {
      'name': c.name,
      'birth_date': b == null
          ? null
          : '${b.year.toString().padLeft(4, '0')}-${b.month.toString().padLeft(2, '0')}-${b.day.toString().padLeft(2, '0')}',
      'phone': c.phone,
      'insurer': c.insurer,
      'insurance_no': c.insuranceNo,
    };
    try {
      await _db.from('profiles').update({...data, 'city': c.city}).eq('id', uid);
    } on sb.PostgrestException {
      // No "city" column yet (migration 0036): save the rest.
      await _db.from('profiles').update(data).eq('id', uid);
    }
    await _local.save(c);
  }
}

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final local = LocalProfileRepository(ref.watch(sharedPreferencesProvider));
  // Server + signed in -> the account; else the device (as before).
  final signedIn = ref.watch(authRepositoryProvider) != null &&
      ref.watch(authEmailProvider).value != null;
  return signedIn ? SupabaseProfileRepository(local) : local;
});

final profileProvider = AsyncNotifierProvider<ProfileController, Profile>(ProfileController.new);

class ProfileController extends AsyncNotifier<Profile> {
  @override
  Future<Profile> build() => ref.watch(profileRepositoryProvider).load();

  Future<void> save(Profile p) async {
    final repo = ref.read(profileRepositoryProvider);
    await repo.save(p);
    state = AsyncData(await repo.load());
  }
}
