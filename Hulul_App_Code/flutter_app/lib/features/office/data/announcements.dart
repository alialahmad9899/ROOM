import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/server_config.dart';
import '../../settings/locale_controller.dart' show sharedPreferencesProvider;

/// Round 19 (owner 2026-12-09, admin dashboard point 1): one message from
/// the office to ALL clients at once ("المكتب مسكّر بالعطلة", new opening
/// hours ...). Server table public.announcements (0039): every signed-in
/// person reads, only staff write; a push goes to every client phone. In
/// the test build: kept on this phone. Never client data, only office news.
class Announcement {
  const Announcement({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    this.until,
  });

  final String id;
  final String title;
  final String body;
  final DateTime createdAt;

  /// Shown on the client's home up to and including this day; null = 14 days.
  final DateTime? until;

  static const defaultDays = 14;

  /// Still on the client's home on [now]?
  bool activeOn(DateTime now) {
    final last = until ?? createdAt.add(const Duration(days: defaultDays));
    final day = DateTime(now.year, now.month, now.day);
    return !DateTime(last.year, last.month, last.day).isBefore(day);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'created_at': createdAt.toUtc().toIso8601String(),
        if (until != null) 'until': _day(until!),
      };

  static String _day(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static Announcement fromJson(Map<String, dynamic> j) => Announcement(
        id: '${j['id']}',
        title: j['title'] as String? ?? '',
        body: j['body'] as String? ?? '',
        createdAt: DateTime.tryParse('${j['created_at']}')?.toLocal() ?? DateTime.now(),
        until: j['until'] == null ? null : DateTime.tryParse('${j['until']}'),
      );
}

abstract interface class AnnouncementsRepository {
  /// Newest first.
  Future<List<Announcement>> list();
  Future<void> add({required String title, required String body, DateTime? until});
  Future<void> remove(String id);
}

class LocalAnnouncements implements AnnouncementsRepository {
  LocalAnnouncements(this._read, this._write);
  final String? Function() _read;
  final Future<void> Function(String) _write;

  @override
  Future<List<Announcement>> list() async {
    final raw = _read();
    if (raw == null) return const [];
    final all = [for (final e in jsonDecode(raw) as List) Announcement.fromJson(e as Map<String, dynamic>)];
    return all..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<void> add({required String title, required String body, DateTime? until}) async {
    final all = await list();
    final now = DateTime.now();
    await _write(jsonEncode([
      Announcement(id: 'a${now.microsecondsSinceEpoch}', title: title, body: body, createdAt: now, until: until)
          .toJson(),
      for (final a in all) a.toJson(),
    ]));
  }

  @override
  Future<void> remove(String id) async {
    final all = await list();
    await _write(jsonEncode([for (final a in all) if (a.id != id) a.toJson()]));
  }
}

class SupabaseAnnouncements implements AnnouncementsRepository {
  sb.SupabaseClient get _db => sb.Supabase.instance.client;

  @override
  Future<List<Announcement>> list() async {
    try {
      final rows = await _db
          .from('announcements')
          .select('id, title, body, created_at, until')
          .isFilter('deleted_at', null)
          .order('created_at', ascending: false)
          .limit(50);
      return [for (final r in rows) Announcement.fromJson(r)];
    } on sb.PostgrestException {
      return const []; // 0039 not applied yet
    }
  }

  @override
  Future<void> add({required String title, required String body, DateTime? until}) async {
    await _db.from('announcements').insert({
      'title': title,
      'body': body,
      if (until != null) 'until': Announcement._day(until),
    });
  }

  @override
  Future<void> remove(String id) async {
    await _db.from('announcements').update({'deleted_at': DateTime.now().toUtc().toIso8601String()}).eq('id', id);
  }
}

final announcementsRepositoryProvider = Provider<AnnouncementsRepository>((ref) {
  if (serverConfigured) return SupabaseAnnouncements();
  final p = ref.watch(sharedPreferencesProvider);
  return LocalAnnouncements(() => p.getString('announcements_v1'), (v) => p.setString('announcements_v1', v));
});

final announcementsProvider =
    FutureProvider<List<Announcement>>((ref) => ref.watch(announcementsRepositoryProvider).list());

/// Announcements the client closed on this phone (the X on the home card).
final announcementsClosedProvider =
    NotifierProvider<AnnouncementsClosed, Set<String>>(AnnouncementsClosed.new);

class AnnouncementsClosed extends Notifier<Set<String>> {
  static const key = 'announcements_closed_v1';

  @override
  Set<String> build() => {...?ref.watch(sharedPreferencesProvider).getStringList(key)};

  Future<void> close(String id) async {
    state = {...state, id};
    await ref.read(sharedPreferencesProvider).setStringList(key, state.toList());
  }
}
