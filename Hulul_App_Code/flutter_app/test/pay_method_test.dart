import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/consult/data/booking.dart';

void main() {
  test('office: online or at the office; remote: online only (owner 2026-11-24)', () {
    expect(payMethodsFor(ConsultMode.office), [PayMethod.online, PayMethod.office]);
    expect(payMethodsFor(ConsultMode.call), [PayMethod.online]);
  });

  test('pay method kept on the device; old bookings read as online', () {
    final b = Booking(
      id: '1',
      mode: ConsultMode.office,
      minutes: 10,
      topic: ConsultTopic.other,
      start: DateTime(2027, 1, 5, 10),
      priceEuro: 10,
      createdAt: DateTime(2026, 12, 1),
      payMethod: PayMethod.office,
    );
    expect(Booking.fromJson(b.toJson()).payMethod, PayMethod.office);
    expect(Booking.fromJson(b.toJson()..remove('pay')).payMethod, PayMethod.online);
  });
}
