import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'directory_marks.dart';
import 'place.dart';

/// Reads the directory. Today from the bundled file; later the same interface
/// can read from the server without touching the screens.
class DirectoryRepository {
  DirectoryRepository(this._bundle);

  final AssetBundle _bundle;
  List<Place>? _cache;

  Future<List<Place>> all() async {
    if (_cache != null) return _cache!;
    // Read + decode here: loadString hands files over 50 KB to a background
    // isolate, which tests never finish (the directory is ~0.8 MB since the
    // Overture import, 2026-11-26). Decoding takes a few ms on a phone.
    final bytes = await _bundle.load('assets/data/leipzig.json');
    final raw = utf8.decode(bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes));
    final rows = (jsonDecode(raw) as Map<String, dynamic>)['rows'] as List;
    final ar = jsonDecode(await _bundle.loadString('assets/data/arabic_speakers.json'))
        as Map<String, dynamic>;
    final arabicIds = {for (final id in (ar['ids'] as List? ?? const [])) id as String};
    final places = rows
        .map((r) => Place.fromJson(r as Map<String, dynamic>, arabicIds: arabicIds))
        .whereType<Place>()
        .toList()
      // Arabic speakers first, then A-Z.
      ..sort((a, b) => a.arabic != b.arabic
          ? (a.arabic ? -1 : 1)
          : a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return _cache = places;
  }
}

final directoryRepositoryProvider =
    Provider((ref) => DirectoryRepository(rootBundle));

final placesProvider = FutureProvider<List<Place>>((ref) async {
  final all = await ref.watch(directoryRepositoryProvider).all();
  // Round 18: the office's checks ("مؤكد من حلول", Arabic yes/no).
  Map<String, DirectoryMark> marks;
  try {
    marks = await ref.watch(directoryMarksProvider.future);
  } catch (_) {
    marks = const {};
  }
  if (marks.isEmpty) return all;
  final marked = [
    for (final p in all)
      if (marks[p.id] case final m?) p.withMark(hululOk: m.hululOk, arabic: m.arabic) else p
  ];
  // Checked by Hulul first, then Arabic speakers, then A-Z.
  return marked
    ..sort((a, b) => a.hululOk != b.hululOk
        ? (a.hululOk ? -1 : 1)
        : a.arabic != b.arabic
            ? (a.arabic ? -1 : 1)
            : a.name.toLowerCase().compareTo(b.name.toLowerCase()));
});
