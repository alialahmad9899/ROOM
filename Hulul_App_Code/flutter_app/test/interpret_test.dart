import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/documents/data/attachment.dart';
import 'package:hulul/features/interpret/data/interpret_request.dart';
import 'package:hulul/features/settings/locale_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<(ProviderContainer, SharedPreferences)> _c() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final c = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
  return (c, prefs);
}

PickedFile _f(String n) => PickedFile(n, Uint8List.fromList([1, 2, 3]));

void main() {
  final now = DateTime(2026, 11, 23, 12);

  test('rules per kind, documents need the share consent', () {
    expect(
        interpretProblems(
            kind: InterpretKind.appointment, when: null, place: '', plz: '1', files: 0, now: now),
        [InterpretProblem.when, InterpretProblem.place, InterpretProblem.plz]);
    expect(
        interpretProblems(
            kind: InterpretKind.phone,
            when: DateTime(2026, 11, 23, 11),
            place: '',
            plz: '',
            files: 0,
            now: now),
        [InterpretProblem.past]);
    expect(
        interpretProblems(
            kind: InterpretKind.document,
            when: null,
            place: '',
            plz: '',
            files: 0,
            now: now,
            shareConsent: false),
        [InterpretProblem.files, InterpretProblem.consent]);
  });

  test('urgent under 48 h', () {
    final r = InterpretRequest(
        id: 'a', kind: InterpretKind.phone, language: 'ar', createdAt: now,
        when: DateTime(2026, 11, 24, 9));
    expect(r.urgentAt(now), isTrue);
    expect(r.urgentAt(DateTime(2026, 11, 20)), isFalse);
  });

  test('appointment: office offers, client confirms', () async {
    final (c, prefs) = await _c();
    addTearDown(c.dispose);
    final n = c.read(interpretProvider.notifier);
    final r = await n.send(
        kind: InterpretKind.appointment,
        language: 'ku',
        when: DateTime.now().add(const Duration(days: 5)),
        place: 'Jobcenter Leipzig',
        plz: '04315',
        medical: true);
    await n.offer(r.id, name: 'Ali Hassan', phone: '0176 1234567', price: '40 € / Std.');
    await n.confirm(r.id);
    final back = InterpretRepository(prefs).list().single;
    expect(back.status, InterpretStatus.confirmed);
    expect((back.offerName, back.price, back.medical), ('Ali Hassan', '40 € / Std.', true));
  });

  test('document: wanted translator, quote, accept, delivery by upload', () async {
    final (c, _) = await _c();
    addTearDown(c.dispose);
    final n = c.read(interpretProvider.notifier);
    final r = await n.send(
        kind: InterpretKind.document,
        language: 'ar',
        files: [_f('zeugnis.jpg'), _f('seite2.jpg')],
        certified: true,
        wantedTranslator: 'Ali Hassan',
        shareConsent: true);
    expect(r.pages, 2);
    expect(r.shareConsentAt, isNotNull);

    // Inbox: only the wanted translator sees it, and only in his languages.
    final all = c.read(interpretProvider);
    expect(translatorInbox(all, me: 'Ali Hassan', languages: ['ar']), hasLength(1));
    expect(translatorInbox(all, me: 'Other', languages: ['ar']), isEmpty);
    expect(translatorInbox(all, me: 'Ali Hassan', languages: ['ku']), isEmpty);
    expect(translatorMaySeeFiles(all.single, 'Ali Hassan'), isTrue);
    expect(translatorMaySeeFiles(all.single, 'Other'), isFalse);

    await n.offer(r.id, name: 'Ali Hassan', phone: '0176', price: '60 €',
        dueDate: DateTime.now().add(const Duration(days: 3)));
    // A second offer cannot overwrite the first.
    await n.offer(r.id, name: 'Other', phone: '1');
    expect(c.read(interpretProvider).single.offerName, 'Ali Hassan');

    // Upload before the client agreed is only a message, not a delivery.
    await n.addMessage(r.id, by: InterpretBy.translator, text: 'Frage', files: []);
    await n.confirm(r.id);
    await n.addMessage(r.id,
        by: InterpretBy.translator, text: 'fertig', files: [_f('uebersetzung.pdf')]);
    final done = c.read(interpretProvider).single;
    expect(done.status, InterpretStatus.delivered);
    expect(done.deliveredFiles.single.name, 'uebersetzung.pdf');
    expect(done.finishedAt, isNotNull);
  });

  test('papers are deleted 30 days after the end', () async {
    final (c, prefs) = await _c();
    addTearDown(c.dispose);
    final n = c.read(interpretProvider.notifier);
    final r = await n.send(
        kind: InterpretKind.document, language: 'ar', files: [_f('a.jpg')], shareConsent: true);
    await n.cancel(r.id);
    expect(prefs.getKeys().where((k) => k.startsWith('file_v1_')), hasLength(1));
    await n.purgeOldFiles(DateTime.now().add(const Duration(days: 20)));
    expect(c.read(interpretProvider).single.files, hasLength(1));
    await n.purgeOldFiles(DateTime.now().add(const Duration(days: 31)));
    expect(c.read(interpretProvider).single.files, isEmpty);
    expect(prefs.getKeys().where((k) => k.startsWith('file_v1_')), isEmpty);
  });

  test('only Arabic and Kurdish for now', () async {
    expect(interpretLanguages, ['ar', 'ku']);
    final (c, _) = await _c();
    addTearDown(c.dispose);
    expect(
        () => c.read(interpretProvider.notifier).send(
            kind: InterpretKind.phone,
            language: 'fa',
            when: DateTime.now().add(const Duration(days: 3))),
        throwsArgumentError);
  });

  test('no sorting: every translator sees certified and medical requests too (owner)', () {
    final now = DateTime(2026, 11, 23);
    final all = [
      InterpretRequest(
          id: 'c', kind: InterpretKind.document, language: 'ar', createdAt: now, certified: true),
      InterpretRequest(
          id: 'm', kind: InterpretKind.appointment, language: 'ar', createdAt: now, medical: true),
      InterpretRequest(id: 'n', kind: InterpretKind.phone, language: 'ar', createdAt: now),
    ];
    expect(translatorInbox(all, me: 'Anyone', languages: ['ar']).map((r) => r.id), ['c', 'm', 'n']);
  });
}
