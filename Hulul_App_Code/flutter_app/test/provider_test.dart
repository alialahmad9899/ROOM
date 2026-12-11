import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/arrange/data/appointment_request.dart';
import 'package:hulul/features/arrange/domain/arrange_rules.dart';
import 'package:hulul/features/documents/data/attachment.dart';
import 'package:hulul/features/providers/data/provider_application.dart';
import 'package:hulul/features/settings/locale_controller.dart';
import 'package:hulul/features/subscription/data/subscription_state.dart';
import 'dart:typed_data';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('application needs full name, 5-digit PLZ, a language and a proof', () {
    expect(
        applicationProblems(
            kind: ProviderKind.translator, name: 'Ali', plz: '0431', languages: ['de'], files: 0),
        [
          ApplicationProblem.name,
          ApplicationProblem.plz,
          ApplicationProblem.languages,
          ApplicationProblem.proof,
        ]);
    expect(
        applicationProblems(
            kind: ProviderKind.doctor, name: 'Dr. Sara K', plz: '04315', languages: ['de'], files: 1),
        isEmpty);
    expect(
        applicationProblems(
            kind: ProviderKind.translator,
            name: 'Ali Hassan',
            plz: '04315',
            languages: ['ar', 'de'],
            files: 1,
            level: GermanLevel.b2),
        isEmpty);
  });

  test('send -> pending, office decides with an internal note, withdraw deletes', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final c = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
    addTearDown(c.dispose);
    final n = c.read(providerApplicationProvider.notifier);
    await n.send(
        kind: ProviderKind.translator,
        name: 'Ali Hassan',
        languages: ['ar', 'de'],
        plz: '04315',
        phone: '',
        about: '',
        files: [PickedFile('zeugnis.pdf', Uint8List.fromList([1, 2, 3]))],
        level: GermanLevel.b2);
    expect(c.read(providerApplicationProvider)!.status, ApplicationStatus.pending);
    await n.decide(ApplicationStatus.approved, note: 'Zeugnis geprüft');
    final a = ProviderApplicationRepository(prefs).read()!;
    expect(a.status, ApplicationStatus.approved);
    expect(a.notes, ['Zeugnis geprüft']);
    await n.withdraw();
    expect(c.read(providerApplicationProvider), isNull);
    expect(prefs.getKeys().where((k) => k.startsWith('file_v1_')), isEmpty);
  });

  test('subscriber: arranging is free, test switch is remembered', () async {
    expect(arrangeFee(ArrangeUrgency.urgent), 25);
    expect(arrangeFee(ArrangeUrgency.urgent, subscriber: true), 0);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final c = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
    addTearDown(c.dispose);
    expect(c.read(isSubscriberProvider), isFalse);
    await c.read(isSubscriberProvider.notifier).setTest(true);
    expect(c.read(isSubscriberProvider), isTrue);
    expect(prefs.getBool(SubscriberState.key), isTrue);
  });

  test('WhatsApp link from German and international numbers', () {
    expect(whatsappUri('0176 123 456 78').toString(), 'https://wa.me/4917612345678');
    expect(whatsappUri('+49 341 1234567').toString(), 'https://wa.me/493411234567');
    expect(whatsappUri('0049 176 1234567').toString(), 'https://wa.me/491761234567');
    expect(whatsappUri('123'), isNull);
  });

  test('partner code: 3 letters + 4 digits, typed loosely, found only when approved', () {
    final code = makePartnerCode('Ali Hassan');
    expect(RegExp(r'^ALI-\d{4}$').hasMatch(code), isTrue);
    expect(RegExp(r'^[A-Z]{3}-\d{4}$').hasMatch(makePartnerCode('علي')), isTrue);
    final a = ProviderApplication(
      kind: ProviderKind.translator,
      name: 'Ali Hassan',
      languages: const ['ar'],
      plz: '04315',
      phone: '',
      about: '',
      createdAt: DateTime(2026, 11, 20),
      code: 'ALI-4821',
      status: ApplicationStatus.approved,
      decidedAt: DateTime(2026, 11, 23),
    );
    expect(partnerByCode([a], ' ali 4821 ')?.name, 'Ali Hassan');
    expect(partnerByCode([a], 'ALI-4822'), isNull);
    expect(partnerByCode([a], ''), isNull);
    // Approved before round 18 (2026-12-10): keeps the old 90 days from 1.1.2027.
    expect(a.freeUntil, DateTime(2027, 1, 1).add(const Duration(days: partnerOldFreeDays)));
    final later = ProviderApplication.fromJson(
        {...a.toJson(), 'decidedAt': DateTime(2027, 2, 1).toIso8601String()});
    // Round 18: new partners get ONE month.
    expect(partnerFreeDays, 30);
    expect(later.freeUntil, DateTime(2027, 2, 1).add(const Duration(days: partnerFreeDays)));
    expect(a.copyWith(status: ApplicationStatus.pending).freeUntil, isNull);
  });
}
