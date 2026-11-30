/// Device-local wall clock. Refresh the schedule after returning to the app
/// so a changed time zone is applied to pending reminders.
DateTime? reminderTime(DateTime due, int leadDays, DateTime now) {
  final scheduled = DateTime(due.year, due.month, due.day - leadDays, 9);
  return scheduled.isAfter(now) ? scheduled : null;
}

const deviceRemindersKey = 'deviceRemindersEnabled';
