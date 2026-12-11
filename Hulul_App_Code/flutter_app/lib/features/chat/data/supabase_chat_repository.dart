import '../domain/appointment_mark.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../documents/data/attachment.dart';
import '../../requests/data/supabase_requests_repository.dart' show fileFromRow;
import '../domain/voice_rules.dart';
import 'chat_repository.dart';

/// The chat with the office on the server (owner 2026-11-24).
/// [clientId]: whose conversation. A client always has their own; a staff
/// member picks one on the office board. Who may read and write is checked
/// by the server (RLS); voice only after the first request (0008).
class SupabaseChatRepository implements ChatRepository {
  SupabaseChatRepository({required this.clientId});

  final String clientId;
  sb.SupabaseClient get _db => sb.Supabase.instance.client;

  String get _uid {
    final id = _db.auth.currentUser?.id;
    if (id == null) throw StateError('not signed in');
    return id;
  }

  static const _fileCols = 'id, name, size_bytes, created_at';
  static const _base =
      'id, from_client, body, voice_seconds, reply_to, created_at, '
      'voice:files!messages_voice_file_fkey($_fileCols), message_files(files($_fileCols))';

  /// Server has 0021 (read_at + voice_wave)? null = not known yet. The app
  /// works without it: no blue ticks, waves drawn from the file id.
  static bool? hasReadTicks;

  /// Server has 0023 (call log lines in the chat)? Same fallback idea.
  static bool? hasCallLog;

  static String get _select =>
      (hasReadTicks == false ? _base : '$_base, read_at, voice_wave') +
      (hasCallLog == false ? '' : ', call_id');

  /// Unknown column / function = the server waits for 0021.
  static bool _missing0021(sb.PostgrestException e) =>
      e.code == '42703' ||
      e.code == 'PGRST204' ||
      e.code == 'PGRST202' ||
      e.message.contains('read_at') ||
      e.message.contains('voice_wave') ||
      e.message.contains('mark_chat_read');

  Future<T> _try0021<T>(Future<T> Function() run) async {
    try {
      final r = await run();
      hasReadTicks ??= true;
      hasCallLog ??= true;
      return r;
    } on sb.PostgrestException catch (e) {
      if (hasCallLog != false && e.message.contains('call_id')) {
        hasCallLog = false; // server waits for 0023
        return _try0021(run);
      }
      if (hasReadTicks == false || !_missing0021(e)) rethrow;
      hasReadTicks = false;
      return _try0021(run);
    }
  }

  /// Oldest first; "deleted for me" messages left out.
  @override
  Future<List<ChatMessage>> list() async {
    final hidden = {
      for (final h in await _db.from('message_hidden').select('message_id').eq('user_id', _uid))
        h['message_id'] as String,
    };
    final rows = await _try0021(
      () => _db
          .from('messages')
          .select(_select)
          .eq('client_id', clientId)
          .order('created_at', ascending: true),
    );
    return [
      for (final r in rows)
        if (!hidden.contains(r['id'])) messageFromRow(r),
    ];
  }

  @override
  Future<ChatMessage> send(
    String text, {
    List<Attachment> files = const [],
    Attachment? voice,
    int voiceSeconds = 0,
    String? replyTo,
    String? wave,
    bool fromClient = true,
  }) async {
    final clean = text.trim();
    if (clean.isEmpty && files.isEmpty && voice == null) throw ArgumentError('empty message');
    if (voice != null && voiceSeconds > maxVoice.inSeconds) {
      throw ArgumentError('voice longer than 3 minutes');
    }
    final w = voice == null ? null : cleanWave(wave);
    final row = await _try0021(
      () => _db
          .from('messages')
          .insert({
            'client_id': clientId,
            'sender_id': _uid,
            'from_client': fromClient,
            'body': clean,
            'voice_file': voice?.id,
            'voice_seconds': voice == null ? 0 : voiceSeconds,
            'reply_to': replyTo,
            if (w != null && hasReadTicks != false) 'voice_wave': w,
          })
          .select('id')
          .single(),
    );
    for (final f in files) {
      await _db.from('message_files').insert({'message_id': row['id'], 'file_id': f.id});
    }
    return messageFromRow(
      await _try0021(() => _db.from('messages').select(_select).eq('id', row['id']).single()),
    );
  }

  /// Blue ticks for the other side (0021). Before 0021: nothing happens.
  @override
  Future<void> markRead() async {
    if (hasReadTicks == false) return;
    try {
      await _db.rpc('mark_chat_read', params: {'p_client': clientId});
    } on sb.PostgrestException catch (e) {
      if (!_missing0021(e)) rethrow;
      hasReadTicks = false;
    }
  }

  /// "Delete for me": hidden for this person only, the other side keeps it.
  /// Returns null so the files are NOT deleted (the other side still sees
  /// them).
  @override
  Future<ChatMessage?> delete(String id) async {
    await _db.from('message_hidden').upsert({'user_id': _uid, 'message_id': id});
    return null;
  }

  /// Calls [onChange] when a message of this conversation arrives or is
  /// read (Realtime), and [onTyping] when someone types in it (broadcast,
  /// nothing stored; true = the client types).
  sb.RealtimeChannel watch({
    required void Function() onChange,
    required void Function(bool fromClient) onTyping,
    String name = 'chat',
  }) {
    final filter = sb.PostgresChangeFilter(
      type: sb.PostgresChangeFilterType.eq,
      column: 'client_id',
      value: clientId,
    );
    return _db
        .channel('$name-$clientId')
        .onPostgresChanges(
          event: sb.PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: filter,
          callback: (_) => onChange(),
        )
        .onPostgresChanges(
          event: sb.PostgresChangeEvent.update,
          schema: 'public',
          table: 'messages',
          filter: filter,
          callback: (_) => onChange(),
        )
        .onBroadcast(event: 'typing', callback: (p) => onTyping(p['c'] == true))
        .subscribe();
  }

  static void sendTyping(sb.RealtimeChannel channel, {required bool fromClient}) {
    channel.sendBroadcastMessage(event: 'typing', payload: {'c': fromClient}).ignore();
  }
}

ChatMessage messageFromRow(Map<String, dynamic> r) {
  final voice = r['voice'] as Map<String, dynamic>?;
  return ChatMessage(
    id: r['id'] as String,
    fromClient: r['from_client'] as bool? ?? true,
    text: r['body'] as String? ?? '',
    sentAt: DateTime.parse(r['created_at'] as String).toLocal(),
    files: [
      for (final l in (r['message_files'] as List? ?? const []))
        if (l['files'] != null) fileFromRow(l['files'] as Map<String, dynamic>),
    ],
    voice: voice == null ? null : fileFromRow(voice),
    voiceSeconds: r['voice_seconds'] as int? ?? 0,
    replyTo: r['reply_to'] as String?,
    wave: cleanWave(r['voice_wave'] as String?),
    onServer: true,
    readAt: r['read_at'] == null ? null : DateTime.parse(r['read_at'] as String).toLocal(),
    callId: r['call_id'] as String?,
  );
}

/// One conversation on the office board.
class OfficeConversation {
  const OfficeConversation({
    required this.clientId,
    required this.name,
    required this.lastText,
    required this.at,
    required this.fromClient,
  });

  final String clientId;
  final String name;
  final String lastText;
  final DateTime at;

  /// The client wrote last: the office still has to answer.
  final bool fromClient;
}

/// Staff only (RLS): the latest message of every client, newest first.
Future<List<OfficeConversation>> loadOfficeConversations() async {
  final rows = await sb.Supabase.instance.client
      .from('messages')
      .select(
        'client_id, from_client, body, voice_seconds, created_at, '
        'client:profiles!messages_client_id_fkey(name)',
      )
      .order('created_at', ascending: false)
      .limit(500);
  final seen = <String>{};
  return [
    for (final r in rows)
      if (seen.add(r['client_id'] as String))
        OfficeConversation(
          clientId: r['client_id'] as String,
          name: (r['client'] as Map<String, dynamic>?)?['name'] as String? ?? '',
          lastText: withoutAppointmentMark(r['body'] as String? ?? ''),
          at: DateTime.parse(r['created_at'] as String).toLocal(),
          fromClient: r['from_client'] as bool? ?? true,
        ),
  ];
}
