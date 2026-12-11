import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/server_config.dart';
import '../../settings/locale_controller.dart' show sharedPreferencesProvider;

/// Round 18 (owner point 11): the office checks directory entries by hand
/// in the admin app: "مؤكد من حلول" (we know them, they work well with our
/// clients) and "بيحكوا عربي" (checked by phone). Stored on the server
/// (0038 directory_marks, everyone reads, only staff write); in the test
/// build on this phone. The client app shows the marks on the cards.
class DirectoryMark {
  const DirectoryMark({required this.placeId, this.hululOk = false, this.arabic, this.note = ''});

  final String placeId;
  final bool hululOk;

  /// true = checked: speaks Arabic; false = checked: does NOT; null = not checked.
  final bool? arabic;
  final String note;

  bool get isEmpty => !hululOk && arabic == null && note.trim().isEmpty;

  DirectoryMark copyWith({bool? hululOk, bool? Function()? arabic, String? note}) => DirectoryMark(
        placeId: placeId,
        hululOk: hululOk ?? this.hululOk,
        arabic: arabic == null ? this.arabic : arabic(),
        note: note ?? this.note,
      );

  Map<String, dynamic> toJson() =>
      {'place_id': placeId, 'hulul_ok': hululOk, 'arabic': arabic, 'note': note};

  static DirectoryMark fromJson(Map<String, dynamic> j) => DirectoryMark(
        placeId: j['place_id'] as String,
        hululOk: j['hulul_ok'] as bool? ?? false,
        arabic: j['arabic'] as bool?,
        note: j['note'] as String? ?? '',
      );
}

abstract interface class DirectoryMarksRepository {
  Future<Map<String, DirectoryMark>> all();
  Future<void> save(DirectoryMark m);
}

class LocalDirectoryMarks implements DirectoryMarksRepository {
  LocalDirectoryMarks(this._read, this._write);
  final String? Function() _read;
  final Future<void> Function(String) _write;

  @override
  Future<Map<String, DirectoryMark>> all() async {
    final raw = _read();
    if (raw == null) return {};
    return {
      for (final m in (jsonDecode(raw) as List).map((e) => DirectoryMark.fromJson(e as Map<String, dynamic>)))
        m.placeId: m
    };
  }

  @override
  Future<void> save(DirectoryMark m) async {
    final all = await this.all();
    m.isEmpty ? all.remove(m.placeId) : all[m.placeId] = m;
    await _write(jsonEncode([for (final x in all.values) x.toJson()]));
  }
}

class SupabaseDirectoryMarks implements DirectoryMarksRepository {
  sb.SupabaseClient get _db => sb.Supabase.instance.client;

  @override
  Future<Map<String, DirectoryMark>> all() async {
    try {
      final rows = await _db.from('directory_marks').select('place_id, hulul_ok, arabic, note');
      return {for (final r in rows) r['place_id'] as String: DirectoryMark.fromJson(r)};
    } on sb.PostgrestException {
      return {}; // 0038 not applied yet: no marks, directory as bundled
    }
  }

  @override
  Future<void> save(DirectoryMark m) async {
    if (m.isEmpty) {
      await _db.from('directory_marks').delete().eq('place_id', m.placeId);
    } else {
      await _db.from('directory_marks').upsert(m.toJson());
    }
  }
}

final directoryMarksRepositoryProvider = Provider<DirectoryMarksRepository>((ref) {
  if (serverConfigured) return SupabaseDirectoryMarks();
  final prefs = ref.watch(sharedPreferencesProvider);
  return LocalDirectoryMarks(() => prefs.getString('dir_marks_v1'), (v) => prefs.setString('dir_marks_v1', v));
});

final directoryMarksProvider = FutureProvider<Map<String, DirectoryMark>>(
    (ref) => ref.watch(directoryMarksRepositoryProvider).all());

/// Lawyer websites with Arabic letters but no clear sentence that they
/// speak Arabic (tools/lawyer_deep.py): the office calls and decides.
class ArabicReviewRow {
  const ArabicReviewRow(this.id, this.name, this.web);
  final String id;
  final String name;
  final String web;
}

final arabicReviewProvider = FutureProvider<List<ArabicReviewRow>>((ref) async {
  try {
    final d = jsonDecode(await rootBundle.loadString('assets/data/arabic_review.json')) as Map<String, dynamic>;
    return [
      for (final r in (d['rows'] as List? ?? const []))
        ArabicReviewRow(r['id'] as String, r['name'] as String? ?? '', r['web'] as String? ?? '')
    ];
  } catch (_) {
    return const [];
  }
});
