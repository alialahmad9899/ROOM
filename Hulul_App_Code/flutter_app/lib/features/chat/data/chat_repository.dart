import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../auth/auth_repository.dart';
import '../../documents/data/attachment.dart';
import '../../documents/data/attachments_repository.dart';
import '../../requests/data/requests_repository.dart' show officeTestModeProvider;
import '../../settings/locale_controller.dart';
import '../domain/appointment_mark.dart';
import '../domain/voice_rules.dart';
import 'supabase_chat_repository.dart';

/// One message between the client and the Hulul office.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.fromClient,
    required this.text,
    required this.sentAt,
    this.files = const [],
    this.voice,
    this.voiceSeconds = 0,
    this.replyTo,
    this.wave,
    this.onServer = false,
    this.readAt,
    this.callId,
  });

  final String id;
  final bool fromClient;
  final String text;
  final DateTime sentAt;
  final List<Attachment> files;

  /// Voice message (at most 3 minutes) and its length.
  final Attachment? voice;
  final int voiceSeconds;

  /// Id of the message this one answers (WhatsApp-like quote).
  final String? replyTo;

  /// Voice bars, one digit 0-9 each (from the microphone level).
  final String? wave;

  /// Stored on the server (two grey ticks). Device-only messages show one.
  final bool onServer;

  /// When the other side opened the chat (blue ticks). Needs 0021.
  final DateTime? readAt;

  /// Call log line written by the server after a call (0023).
  final String? callId;

  /// The text a person reads (without the appointment mark).
  String get shown => withoutAppointmentMark(text);

  /// Sent for this appointment (round 13), or null.
  String? get appointmentId => appointmentOf(text);

  Map<String, dynamic> toJson() => {
    'id': id,
    'fromClient': fromClient,
    'text': text,
    'sentAt': sentAt.toIso8601String(),
    'files': [for (final f in files) f.toJson()],
    'voice': voice?.toJson(),
    'voiceSeconds': voiceSeconds,
    if (replyTo != null) 'replyTo': replyTo,
    if (wave != null) 'wave': wave,
  };

  static ChatMessage fromJson(Map<String, dynamic> j) => ChatMessage(
    id: j['id'] as String,
    fromClient: j['fromClient'] as bool? ?? true,
    text: j['text'] as String? ?? '',
    sentAt: DateTime.parse(j['sentAt'] as String),
    files: Attachment.listFromJson(j['files']),
    voice: j['voice'] == null ? null : Attachment.fromJson(j['voice'] as Map<String, dynamic>),
    voiceSeconds: j['voiceSeconds'] as int? ?? 0,
    replyTo: j['replyTo'] as String?,
    wave: j['wave'] as String?,
  );
}

/// Messages. Today on the device only (test version, owner 2026-11-23:
/// "to see the screen"); later a server implementation brings the office
/// replies. Nothing is made up: office lines exist only when the owner
/// types them himself in the test "office view".
abstract interface class ChatRepository {
  Future<List<ChatMessage>> list();
  Future<ChatMessage> send(
    String text, {
    List<Attachment> files,
    Attachment? voice,
    int voiceSeconds,
    String? replyTo,
    String? wave,
    bool fromClient,
  });

  /// The other side's messages count as read now (WhatsApp blue ticks).
  Future<void> markRead();

  /// Removes the message from this phone; returns it (to delete its files).
  Future<ChatMessage?> delete(String id);
}

class LocalChatRepository implements ChatRepository {
  LocalChatRepository(this._prefs, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  static const _key = 'chat_v1';
  final SharedPreferences _prefs;
  final DateTime Function() _clock;

  List<ChatMessage> _read() {
    final raw = _prefs.getString(_key);
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> _write(List<ChatMessage> all) =>
      _prefs.setString(_key, jsonEncode(all.map((e) => e.toJson()).toList()));

  /// Oldest first, like every chat.
  @override
  Future<List<ChatMessage>> list() async => _read()..sort((a, b) => a.sentAt.compareTo(b.sentAt));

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
    final now = _clock();
    final all = _read();
    final m = ChatMessage(
      id: '${now.microsecondsSinceEpoch}-${Random().nextInt(1 << 20)}',
      fromClient: fromClient,
      text: clean,
      sentAt: now,
      files: files,
      voice: voice,
      voiceSeconds: voice == null ? 0 : voiceSeconds,
      replyTo: all.any((e) => e.id == replyTo) ? replyTo : null,
      wave: voice == null ? null : cleanWave(wave),
    );
    await _write([...all, m]);
    return m;
  }

  /// On this phone only: nobody else reads it.
  @override
  Future<void> markRead() async {}

  @override
  Future<ChatMessage?> delete(String id) async {
    final all = _read();
    final m = all.where((e) => e.id == id).firstOrNull;
    if (m == null) return null;
    await _write(all..removeWhere((e) => e.id == id));
    return m;
  }
}

/// Signed in with a server: the conversation on the server – the person's
/// own, or (staff with the office view on) the client picked on the office
/// board. Else on the device, as before.
final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  if (!ref.watch(serverSignedInProvider)) {
    return LocalChatRepository(ref.watch(sharedPreferencesProvider));
  }
  final picked = ref.watch(officeTestModeProvider) && ref.watch(isStaffProvider)
      ? ref.watch(officeChatClientProvider)
      : null;
  return SupabaseChatRepository(
    clientId: picked?.clientId ?? sb.Supabase.instance.client.auth.currentUser!.id,
  );
});

/// Staff on the server: whose conversation the office is answering.
final officeChatClientProvider = NotifierProvider<OfficeChatClient, OfficeConversation?>(
  OfficeChatClient.new,
);

class OfficeChatClient extends Notifier<OfficeConversation?> {
  @override
  OfficeConversation? build() => null;

  void pick(OfficeConversation? c) => state = c;
}

final chatProvider = AsyncNotifierProvider<ChatController, List<ChatMessage>>(ChatController.new);

class ChatController extends AsyncNotifier<List<ChatMessage>> {
  sb.RealtimeChannel? _channel;
  DateTime _lastTypingSent = DateTime(2000);
  bool _marking = false;

  @override
  Future<List<ChatMessage>> build() async {
    final repo = ref.watch(chatRepositoryProvider);
    _channel = null;
    if (repo is SupabaseChatRepository) {
      // New messages and read ticks arrive by themselves (Realtime).
      Timer? soon;
      ref.onDispose(() => soon?.cancel());
      Future<void> reload() async {
        try {
          final list = await repo.list();
          state = AsyncData(list);
          // Their message arrived: they stopped typing.
          if (list.isNotEmpty && list.last.fromClient != _meClient) {
            ref.read(chatTypingProvider.notifier).clear();
          }
        } catch (_) {}
      }

      final channel = repo.watch(
        // Many events at once (20 lines read) = one reload, not 20.
        onChange: () {
          soon?.cancel();
          soon = Timer(const Duration(milliseconds: 250), reload);
        },
        onTyping: (fromClient) {
          // Only the other side's typing is shown.
          if (fromClient != _meClient) ref.read(chatTypingProvider.notifier).ping();
        },
      );
      _channel = channel;
      ref.onDispose(() => sb.Supabase.instance.client.removeChannel(channel));
    }
    return repo.list();
  }

  /// The office view writes as the office.
  bool get _meClient => !ref.read(officeTestModeProvider);

  /// "عم يكتب…" for the other side: at most one signal every 2.5 s, over
  /// Realtime broadcast only (nothing stored). Nothing in local mode.
  void typing() {
    final ch = _channel;
    if (ch == null) return;
    final now = DateTime.now();
    if (now.difference(_lastTypingSent) < const Duration(milliseconds: 2500)) return;
    _lastTypingSent = now;
    SupabaseChatRepository.sendTyping(ch, fromClient: _meClient);
  }

  /// The chat is open on screen: the other side's lines become read.
  Future<void> markRead() async {
    if (_marking) return;
    final list = state.value ?? const <ChatMessage>[];
    final me = _meClient;
    if (!list.any((m) => m.fromClient != me && m.onServer && m.readAt == null)) return;
    _marking = true;
    try {
      await ref.read(chatRepositoryProvider).markRead();
      // Realtime brings the read times; without 0021 nothing changes.
    } catch (_) {
    } finally {
      _marking = false;
    }
  }

  Future<void> send(
    String text, {
    List<PickedFile> files = const [],
    String? replyTo,
    bool fromClient = true,
  }) async {
    final store = ref.read(attachmentStoreProvider);
    final saved = [for (final f in files) await store.save(f)];
    final repo = ref.read(chatRepositoryProvider);
    await repo.send(text, files: saved, replyTo: replyTo, fromClient: fromClient);
    state = AsyncData(await repo.list());
  }

  Future<void> sendVoice(
    PickedFile file,
    int seconds, {
    String? replyTo,
    String? wave,
    bool fromClient = true,
  }) async {
    final saved = await ref.read(attachmentStoreProvider).save(file);
    final repo = ref.read(chatRepositoryProvider);
    await repo.send(
      '',
      voice: saved,
      voiceSeconds: seconds,
      replyTo: replyTo,
      wave: wave,
      fromClient: fromClient,
    );
    state = AsyncData(await repo.list());
  }

  /// "Delete for me": message and its photos/voice leave this phone.
  Future<void> delete(String id) async {
    final repo = ref.read(chatRepositoryProvider);
    final m = await repo.delete(id);
    if (m != null) {
      final store = ref.read(attachmentStoreProvider);
      for (final f in [...m.files, ?m.voice]) {
        await store.delete(f.id);
      }
    }
    state = AsyncData(await repo.list());
  }
}

/// The other side is typing: shown under the chat header for 4 s after the
/// last signal.
final chatTypingProvider = NotifierProvider<ChatTyping, bool>(ChatTyping.new);

class ChatTyping extends Notifier<bool> {
  Timer? _off;

  @override
  bool build() {
    ref.onDispose(() => _off?.cancel());
    return false;
  }

  void ping() {
    _off?.cancel();
    state = true;
    _off = Timer(const Duration(seconds: 4), () => state = false);
  }

  void clear() {
    _off?.cancel();
    state = false;
  }
}

/// Voice messages of the other side already played on this phone
/// (WhatsApp: the dot by an unheard voice message disappears).
final voicePlayedProvider = NotifierProvider<VoicePlayed, Set<String>>(VoicePlayed.new);

class VoicePlayed extends Notifier<Set<String>> {
  static const _key = 'voice_played_v1';

  @override
  Set<String> build() =>
      (ref.watch(sharedPreferencesProvider).getStringList(_key) ?? const <String>[]).toSet();

  void mark(String messageId) {
    if (state.contains(messageId)) return;
    // Keep the newest 500 ids only.
    final next = [...state, messageId];
    final kept = next.length > 500 ? next.sublist(next.length - 500) : next;
    state = kept.toSet();
    ref.read(sharedPreferencesProvider).setStringList(_key, kept);
  }
}
