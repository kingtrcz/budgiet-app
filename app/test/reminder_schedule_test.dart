import 'package:budgiet/features/reminders/reminder_schedule.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('An advance reminder crosses the month boundary in local time', () {
    expect(
      reminderTime(DateTime(2026, 12, 2), 3, DateTime(2026, 11, 28)),
      DateTime(2026, 11, 29, 9),
    );
  });

  test('An elapsed reminder is not scheduled again', () {
    expect(
      reminderTime(DateTime(2026, 12, 2), 3, DateTime(2026, 11, 29, 9)),
      isNull,
    );
  });
}
