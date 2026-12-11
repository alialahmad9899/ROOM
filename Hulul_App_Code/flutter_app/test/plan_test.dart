import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/subscription/domain/plan_rules.dart';

void main() {
  test('monthly: 50 € + 10 € per family member', () {
    expect(monthlyPrice(1), 50);
    expect(monthlyPrice(3), 70);
    expect(monthlyPrice(5), 90);
    expect(() => monthlyPrice(0), throwsArgumentError);
    expect(() => monthlyPrice(maxPeople + 1), throwsArgumentError);
  });

  test('yearly: 12 months minus 15 %', () {
    expect(yearlyPrice(1), 480);
    expect(yearlyPrice(3), 672);
    expect(yearlySaving(3), 168);
  });

  test('round 14: first monthly payment = 3 months, no launch offer', () {
    expect(firstPayment(1, Billing.monthly), 150);
    expect(firstPayment(3, Billing.monthly), 210);
    expect(firstPayment(1, Billing.yearly), 480);
  });

  test('round 14: cap 10 per person, 20 for a family; counter per month', () {
    expect(mattersCap(1), 10);
    expect(mattersCap(2), 20);
    expect(mattersCap(5), 20);
    final now = DateTime(2027, 3, 15);
    expect(mattersThisMonth([DateTime(2027, 3, 1), DateTime(2027, 3, 31), DateTime(2027, 2, 28), DateTime(2026, 3, 5)], now), 2);
  });

  test('round 14: early cancel refund = paid minus services at normal price', () {
    expect(refundOnEarlyCancel(paid: 150, consultEuros: 40, posts: 2), 80);
    expect(refundOnEarlyCancel(paid: 150, consultEuros: 0, posts: 20), 0);
  });
}
