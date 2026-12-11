import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/chat/data/chat_repository.dart';
import 'package:hulul/features/chat/domain/voice_rules.dart';
import 'package:hulul/features/documents/data/attachment.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('messages are kept in order; empty ones are refused; no fake replies', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    var clock = DateTime(2026, 11, 23, 10);
    final repo = LocalChatRepository(prefs, clock: () => clock);
    expect(await repo.list(), isEmpty);
    await repo.send('  مرحبا  ');
    clock = DateTime(2026, 11, 23, 10, 5);
    final file = Attachment(id: 'f', name: 'brief.pdf', sizeBytes: 10, createdAt: clock);
    await repo.send('', files: [file]);
    expect(() => repo.send('   '), throwsArgumentError);
    final all = await LocalChatRepository(prefs).list();
    expect(all.map((m) => m.text), ['مرحبا', '']);
    expect(all.last.files.single.name, 'brief.pdf');
    expect(all.every((m) => m.fromClient), isTrue);
  });

  test('voice message: kept with its length, max 3 minutes, clock 0-9', () async {
    SharedPreferences.setMockInitialValues({});
    final repo = LocalChatRepository(await SharedPreferences.getInstance());
    final v = Attachment(id: 'v', name: 'voice-1.webm', sizeBytes: 900, createdAt: DateTime(2026));
    await repo.send('', voice: v, voiceSeconds: 65);
    final m = (await repo.list()).single;
    expect(m.voice?.name, 'voice-1.webm');
    expect(m.voiceSeconds, 65);
    expect(() => repo.send('', voice: v, voiceSeconds: 181), throwsArgumentError);
    expect(voiceClock(65), '1:05');
    expect(voiceClock(180), '3:00');
    expect(voiceMime('a.webm'), 'audio/webm');
    expect(voiceMime('a.m4a'), 'audio/mp4');
  });

  test('reply quote kept, unknown reply id dropped, delete removes the message', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    var clock = DateTime(2026, 11, 23, 10);
    final repo = LocalChatRepository(prefs, clock: () => clock);
    final a = await repo.send('سؤال');
    clock = DateTime(2026, 11, 23, 10, 1);
    final b = await repo.send('جواب', replyTo: a.id, fromClient: false);
    clock = DateTime(2026, 11, 23, 10, 2);
    final c = await repo.send('x', replyTo: 'nope');
    expect(b.replyTo, a.id);
    expect(b.fromClient, isFalse);
    expect(c.replyTo, isNull);
    expect((await repo.delete(a.id))?.text, 'سؤال');
    expect((await LocalChatRepository(prefs).list()).map((m) => m.text), ['جواب', 'x']);
    expect(await repo.delete('nope'), isNull);
  });
}
