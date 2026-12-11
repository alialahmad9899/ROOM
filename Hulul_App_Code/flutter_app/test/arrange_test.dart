import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/arrange/data/appointment_request.dart';
import 'package:hulul/features/arrange/data/arrange_repository.dart';
import 'package:hulul/features/arrange/domain/arrange_rules.dart';
import 'dart:typed_data';

import 'package:hulul/features/documents/data/attachment.dart';
import 'package:shared_preferences/shared_preferences.dart';

ArrangeDraft _ok() => ArrangeDraft()
  ..reason = 'وجع بالركبة'
  ..consentBook = true
  ..consentFee = true
  ..referralFile = _photo;

final _photo = PickedFile('ueberweisung.jpg', Uint8List(10));

void main() {
  test('fee: 15 normal, 25 urgent, 0 for subscribers', () {
    expect(arrangeFee(ArrangeUrgency.normal), 15);
    expect(arrangeFee(ArrangeUrgency.urgent), 25);
    expect(arrangeFee(ArrangeUrgency.urgent, subscriber: true), 0);
  });

  test('questions per category', () {
    expect(specialtiesFor(ArrangeCategory.doctor), contains('ortho'));
    expect(specialtiesFor(ArrangeCategory.lawyer), contains('asylum'));
    expect(specialtiesFor(ArrangeCategory.tax), isEmpty);
    expect(asksInsurance(ArrangeCategory.dentist), isTrue);
    expect(asksInsurance(ArrangeCategory.lawyer), isFalse);
    expect(asksReferral(ArrangeCategory.doctor), isTrue);
    // Owner round 9: a paper (referral or police/office post) for every kind.
    expect(asksReferral(ArrangeCategory.lawyer), isTrue);
    expect(tipFor(ArrangeCategory.psy), ArrangeTip.service116117);
    expect(tipFor(ArrangeCategory.lawyer), ArrangeTip.beratungshilfe);
    expect(tipFor(ArrangeCategory.tax), ArrangeTip.none);
  });

  test('time windows', () {
    expect(normalizeWindows({}), {TimeWindow.any});
    expect(normalizeWindows({TimeWindow.morning}), {TimeWindow.morning});
    expect(normalizeWindows({TimeWindow.morning, TimeWindow.afternoon}),
        {TimeWindow.morning, TimeWindow.afternoon});
    expect(normalizeWindows({TimeWindow.morning, TimeWindow.noon, TimeWindow.afternoon}),
        {TimeWindow.any});
    expect(normalizeWindows({TimeWindow.any, TimeWindow.morning}), {TimeWindow.any});
  });

  test('problems: reason, city, PLZ format and both consents', () {
    final d = ArrangeDraft()..city = ' ';
    expect(arrangeProblems(d), [
      ArrangeProblem.city,
      ArrangeProblem.reason,
      ArrangeProblem.referralFile,
      ArrangeProblem.consentBook,
      ArrangeProblem.consentFee,
    ]);
    expect(arrangeProblems(_ok()), isEmpty);
    // A referral photo is needed only for "I have one".
    expect(arrangeProblems(_ok()..referralFile = null), [ArrangeProblem.referralFile]);
    expect(arrangeProblems(_ok()
      ..referralFile = null
      ..referral = Referral.later), isEmpty);
    expect(arrangeProblems(_ok()..plz = '0431'), [ArrangeProblem.plz]);
    expect(arrangeProblems(_ok()..plz = '04315'), isEmpty);
    expect(() => requestFromDraft(d, id: 'x', now: DateTime(2026)), throwsArgumentError);
  });

  test('referral later waits for documents; fields of other categories are dropped', () {
    final now = DateTime(2026, 11, 23);
    final doc = requestFromDraft(_ok()..referral = Referral.later, id: 'a', now: now);
    expect(doc.status, ArrangeStatus.waitingForDocuments);
    expect(doc.insurance, Insurance.public);

    final law = requestFromDraft(
        _ok()
          ..category = ArrangeCategory.lawyer
          ..specialty = 'ortho' // a doctor key, not valid for lawyers
          ..referral = Referral.later
          ..urgency = ArrangeUrgency.urgent,
        id: 'b',
        now: now);
    // Round 9: a lawyer's paper that comes later also waits first.
    expect(law.status, ArrangeStatus.waitingForDocuments);
    expect(law.specialty, isNull);
    expect(law.insurance, isNull);
    expect(law.referral, Referral.later);
    expect(law.feeEuro, 25);
  });

  test('local repository saves and reloads, newest first', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    var clock = DateTime(2026, 11, 23, 9);
    final repo = LocalArrangeRepository(prefs, clock: () => clock);
    await repo.create(_ok()..specialty = 'ortho');
    clock = DateTime(2026, 11, 23, 10);
    await repo.create(_ok()
      ..category = ArrangeCategory.tax
      ..plz = '04315'
      ..windows = {TimeWindow.morning});
    final again = await LocalArrangeRepository(prefs).list();
    expect(again.map((r) => r.category), [ArrangeCategory.tax, ArrangeCategory.doctor]);
    expect(again.first.plz, '04315');
    expect(again.first.windows, {TimeWindow.morning});
    expect(again.last.specialty, 'ortho');
    expect(again.last.feeEuro, 15);
  });

  test('referral sent later: stored and the search starts', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = LocalArrangeRepository(prefs);
    final r = await repo.create(_ok()..referral = Referral.later);
    expect(r.status, ArrangeStatus.waitingForDocuments);
    expect(r.referralFile, isNull);
    final file = Attachment(id: 'f1', name: 'ref.pdf', sizeBytes: 900, createdAt: DateTime(2026));
    await repo.attachReferral(r.id, file);
    final again = (await repo.list()).single;
    expect(again.status, ArrangeStatus.searching);
    expect(again.referral, Referral.have);
    expect(again.referralFile?.name, 'ref.pdf');
  });

  test('wished place from the directory is kept', () {
    final r = requestFromDraft(_ok()..wishedPlace = ' Praxis A, Leipzig ', id: 'w', now: DateTime(2026));
    expect(r.wishedPlace, 'Praxis A, Leipzig');
    expect(AppointmentRequest.fromJson(r.toJson()).wishedPlace, 'Praxis A, Leipzig');
  });
}
