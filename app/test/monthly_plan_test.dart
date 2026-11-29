import 'package:budgiet/features/planning/data/monthly_plan.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Monthly coverage keeps the month-end anchor and rounds up', () {
    final today = DateTime(2027, 1, 31, 15);
    expect(installmentDate(today, 1), DateTime(2027, 2, 28));
    expect(installmentDate(today, 2), DateTime(2027, 3, 31));
    expect(monthlyCoverage(10001, today, DateTime(2027, 3, 30)), 5001);
    expect(monthlyCoverage(10001, today, DateTime(2027, 3, 31)), 3334);
    expect(monthlyCoverage(10001, today, DateTime(2027, 1, 30)), 10001);
    expect(
      monthlyCoverage(10001, today, DateTime(2027, 3, 31), includeToday: false),
      5001,
    );
  });

  test('Goals share one monthly contribution and reuse the remainder', () {
    final today = DateTime(2027, 1, 31);
    expect(scheduleGoals([150, 50, 1, 0], 100, today), [
      DateTime(2027, 3, 31),
      DateTime(2027, 3, 31),
      DateTime(2027, 4, 30),
      today,
    ]);
    expect(scheduleGoals([0, 1], 0, today), [today, null]);
  });
}
