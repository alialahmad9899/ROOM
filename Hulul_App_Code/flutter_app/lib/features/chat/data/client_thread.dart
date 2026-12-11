import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../auth/auth_repository.dart';
import '../../documents/data/attachment.dart';
import '../../documents/data/attachments_repository.dart';
import '../../settings/locale_controller.dart';
import 'chat_repository.dart';
import 'supabase_chat_repository.dart';

/// One client's conversation by id, independent of the Messages tab: used by
/// an appointment's page and the client file (round 13). '' = my own.
final clientThreadProvider = AsyncNotifierProvider.autoDispose
    .family<ClientThread, List<ChatMessage>, String>(ClientThread.new);

class ClientThread extends AsyncNotifier<List<ChatMessage>> {
  ClientThread(this.clientId);

  final String clientId;
  late ChatRepository _repo;

  @override
  Future<List<ChatMessage>> build() async {
    if (!ref.watch(serverSignedInProvider)) {
      _repo = LocalChatRepository(ref.watch(sharedPreferencesProvider));
      return _repo.list();
    }
    final repo = SupabaseChatRepository(
        clientId: clientId.isEmpty ? sb.Supabase.instance.client.auth.currentUser!.id : clientId);
    _repo = repo;
    Timer? soon;
    final channel = repo.watch(
      name: 'thread',
      onChange: () {
        soon?.cancel();
        soon = Timer(const Duration(milliseconds: 250), _reload);
      },
      onTyping: (_) {},
    );
    ref.onDispose(() {
      soon?.cancel();
      sb.Supabase.instance.client.removeChannel(channel);
    });
    return repo.list();
  }

  Future<void> _reload() async {
    try {
      final list = await _repo.list();
      state = AsyncData(list);
    } catch (_) {}
  }

  Future<void> send(String text, {List<PickedFile> files = const [], required bool fromClient}) async {
    final store = ref.read(attachmentStoreProvider);
    final saved = [for (final f in files) await store.save(f)];
    await _repo.send(text, files: saved, fromClient: fromClient);
    ref.invalidate(chatProvider);
    await _reload();
  }

  Future<void> sendVoice(PickedFile file, int seconds,
      {String text = '', String? wave, required bool fromClient}) async {
    final saved = await ref.read(attachmentStoreProvider).save(file);
    await _repo.send(text, voice: saved, voiceSeconds: seconds, wave: wave, fromClient: fromClient);
    ref.invalidate(chatProvider);
    await _reload();
  }

  Future<void> markRead() async {
    try {
      await _repo.markRead();
    } catch (_) {}
  }
}
