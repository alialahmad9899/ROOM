import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/arrange/data/appointment_request.dart';
import 'package:hulul/features/arrange/data/supabase_arrange_repository.dart';
import 'package:hulul/features/chat/data/supabase_chat_repository.dart';
import 'package:hulul/features/consult/data/booking.dart';
import 'package:hulul/features/consult/data/supabase_bookings_repository.dart';
import 'package:hulul/features/consult/domain/booking_rules.dart';
import 'package:hulul/features/documents/data/supabase_attachment_store.dart';
import 'package:hulul/features/interpret/data/interpret_request.dart';
import 'package:hulul/features/interpret/data/supabase_interpret.dart';
import 'package:hulul/features/providers/data/provider_application.dart';
import 'package:hulul/features/providers/data/supabase_providers.dart';
import 'package:hulul/features/requests/data/service_request.dart';
import 'package:hulul/features/requests/data/supabase_requests_repository.dart';

void main() {
  const file = {'id': 'f1', 'name': 'بوست.jpg', 'size_bytes': 1200, 'created_at': '2026-11-24T10:00:00Z'};

  test('server request row -> request with photos, thread in time order, notes kept for staff', () {
    final r = requestFromRow({
      'id': 'r1',
      'kind': 'letter',
      'title': 'Jobcenter',
      'details': 'شو بدهن؟',
      'urgent': true,
      'deadline': '2026-12-01',
      'status': 'working',
      'agency': 'jobcenter',
      'created_at': '2026-11-24T09:00:00Z',
      'profiles': {'name': 'Ahmad Ali', 'phone': '0151'},
      'files': [file],
      'request_entries': [
        {'id': 'e2', 'kind': 'office', 'body': 'ابعتلنا الصفحة 2', 'status': null,
         'created_at': '2026-11-24T11:00:00Z', 'request_entry_files': [{'files': file}]},
        {'id': 'e1', 'kind': 'note', 'body': 'حكينا JC', 'status': null,
         'created_at': '2026-11-24T10:30:00Z', 'request_entry_files': []},
      ],
    });
    expect(r.agency, Agency.jobcenter);
    expect(r.status, RequestStatus.working);
    expect(r.attachments.single.name, 'بوست.jpg');
    expect(r.entries.map((e) => e.id), ['e1', 'e2']);
    expect(r.clientEntries.map((e) => e.id), ['e2'], reason: 'notes never for the client');
    expect(r.entries.last.files.single.id, 'f1');
    expect(r.clientName, '', reason: 'name only on the office board');
  });

  test('office board shows who sent it', () {
    final r = requestFromRow({
      'id': 'r1', 'kind': 'other', 'title': 'x', 'status': 'received', 'agency': 'other',
      'created_at': '2026-11-24T09:00:00Z', 'profiles': {'name': 'Ahmad Ali', 'phone': '0151'},
    }, withClient: true);
    expect(r.clientName, 'Ahmad Ali');
    expect(r.clientPhone, '0151');
  });

  test('server message row -> chat message with photos, voice and quote', () {
    final m = messageFromRow({
      'id': 'm1', 'from_client': false, 'body': '', 'voice_seconds': 12, 'reply_to': 'm0',
      'created_at': '2026-11-24T12:00:00Z', 'voice': file, 'message_files': [{'files': file}],
    });
    expect(m.fromClient, isFalse);
    expect(m.voice!.id, 'f1');
    expect(m.voiceSeconds, 12);
    expect(m.files.single.name, 'بوست.jpg');
    expect(m.replyTo, 'm0');
  });

  test('storage path is safe; Arabic name kept in the row only', () {
    expect(safeStorageName('بوست جوب سنتر.pdf'), endsWith('.pdf'));
    expect(safeStorageName('بوست جوب سنتر.pdf'), isNot(contains(' ')));
    expect(safeStorageName(''), 'file');
    expect(contentTypeFor('a.PDF'), 'application/pdf');
    expect(contentTypeFor('v.m4a'), 'audio/mp4');
  });

  test('booking row: UTC on the server -> Berlin wall time in the app', () {
    final b = bookingFromRow({
      'id': 'b1', 'mode': 'call', 'minutes': 30, 'topic': 'jc', 'starts_at': '2027-01-05T18:00:00+00:00',
      'price_euro': 25, 'status': 'awaitingPayment', 'pay_method': 'online', 'created_at': '2026-12-01T10:00:00Z',
    });
    expect(b.start, DateTime(2027, 1, 5, 19));
    expect(b.mode, ConsultMode.call);
    expect(b.payMethod, PayMethod.online);
  });

  test('busy times of other clients block the same slot (no names)', () {
    final busy = busyAsBooking(DateTime.utc(2027, 1, 5, 9), DateTime.utc(2027, 1, 5, 9, 30));
    expect(busy.start, DateTime(2027, 1, 5, 10));
    expect(busy.minutes, 30);
    final free = freeSlots(
        day: DateTime(2027, 1, 5), mode: ConsultMode.office, minutes: 10, existing: [busy], now: DateTime(2026, 12, 1));
    expect(free, isNot(contains(DateTime(2027, 1, 5, 10))));
    expect(free, contains(DateTime(2027, 1, 5, 10, 30)));
  });

  test('appointment request row -> request with referral file', () {
    final a = arrangeFromRow({
      'id': 'a1', 'category': 'doctor', 'specialty': 'hno', 'wished_place': '', 'city': 'Leipzig', 'plz': '04315',
      'arabic_wish': true, 'insurance': 'public', 'insurance_name': 'AOK', 'referral': 'have', 'reason': 'Ohr',
      'urgency': 'urgent', 'windows': ['morning'], 'avoid': '', 'alternative': 'earliest', 'fee_euro': 25,
      'status': 'searching', 'created_at': '2026-11-24T09:00:00Z', 'rfile': file,
    });
    expect(a.category, ArrangeCategory.doctor);
    expect(a.feeEuro, 25);
    expect(a.windows, {TimeWindow.morning});
    expect(a.referralFile!.name, 'بوست.jpg');
  });

  test('interpret row: own flag, wanted partner by id, thread in order', () {
    final r = interpretFromRow({
      'id': 'i1', 'user_id': 'me', 'kind': 'document', 'language': 'ku', 'starts_at': null, 'minutes': 0,
      'place': '', 'plz': '', 'medical': false, 'certified': true, 'note': '', 'status': 'offered',
      'offer_name': 'Sara', 'offer_phone': '0176', 'offer_note': '', 'created_at': '2026-11-24T09:00:00Z',
      'pages': 2, 'wanted_provider': 'p1', 'share_consent_at': '2026-11-24T09:00:00Z', 'price': '40 €',
      'due_date': '2026-12-01', 'finished_at': null, 'interpret_files': [{'files': file}],
      'interpret_messages': [
        {'by_role': 'translator', 'body': 'b', 'created_at': '2026-11-24T11:00:00Z', 'interpret_message_files': []},
        {'by_role': 'client', 'body': 'a', 'created_at': '2026-11-24T10:00:00Z', 'interpret_message_files': []},
      ],
    }, me: 'me', partnerNames: {'p1': 'Sara'});
    expect(r.mine, isTrue);
    expect(r.wantedTranslator, 'Sara');
    expect(r.wantedProviderId, 'p1');
    expect(r.status, InterpretStatus.offered);
    expect(r.thread.map((m) => m.text), ['a', 'b']);
    expect(r.files.single.id, 'f1');
    expect(interpretFromRow({...{'id': 'i2', 'user_id': 'other', 'created_at': '2026-11-24T09:00:00Z'}}, me: 'me').mine,
        isFalse);
  });

  test('public partner row (no status column) reads as approved', () {
    final p = applicationFromRow({
      'id': 'p1', 'kind': 'translator', 'name': 'Sara', 'city': 'Leipzig', 'plz': '04315',
      'languages': ['ar'], 'sworn': false, 'german_level': 'b2', 'code': 'SAR-1234', 'phone': '0176',
      'about': '', 'decided_at': '2026-12-01T10:00:00Z',
    });
    expect(p.status, ApplicationStatus.approved);
    expect(p.level, GermanLevel.b2);
    expect(p.id, 'p1');
  });
}
