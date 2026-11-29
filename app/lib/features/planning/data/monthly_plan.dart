/// Keeps each installment anchored to the original day of the month.
DateTime installmentDate(DateTime anchor, int monthOffset) {
  final month = DateTime(anchor.year, anchor.month + monthOffset);
  final lastDay = DateTime(month.year, month.month + 1, 0).day;
  return DateTime(
    month.year,
    month.month,
    anchor.day < lastDay ? anchor.day : lastDay,
  );
}

int monthlyCoverage(
  int outstanding,
  DateTime today,
  DateTime due, {
  bool includeToday = true,
}) {
  if (outstanding <= 0) {
    return 0;
  }
  final monthDifference =
      (due.year - today.year) * 12 + due.month - today.month;
  var installments = 1;
  if (monthDifference > 0) {
    final lastInstallment = installmentDate(today, monthDifference);
    installments = monthDifference + (lastInstallment.isAfter(due) ? 0 : 1);
  }
  if (!includeToday && installments > 1) {
    installments--;
  }
  return (outstanding + installments - 1) ~/ installments;
}

/// Shares one monthly amount between goals in the caller's priority order.
/// Excess from a completed goal goes to the next goal in the same month.
List<DateTime?> scheduleGoals(
  Iterable<int> outstanding,
  int monthlyAmount,
  DateTime today,
) {
  var total = BigInt.zero;
  final monthly = BigInt.from(monthlyAmount);
  final dates = <DateTime?>[];
  for (final amount in outstanding) {
    if (amount > 0) {
      total += BigInt.from(amount);
    }
    dates.add(_scheduleGoal(amount, monthly, today, total));
  }
  return dates;
}

DateTime? _scheduleGoal(
  int outstanding,
  BigInt monthly,
  DateTime today,
  BigInt cumulative,
) {
  if (outstanding <= 0) {
    return installmentDate(today, 0);
  }
  if (monthly <= BigInt.zero) {
    return null;
  }
  final months = (cumulative + monthly - BigInt.one) ~/ monthly;
  // Avoid a date outside Dart's supported DateTime range for tiny contributions.
  if (months > BigInt.from(12000)) {
    return null;
  }
  return installmentDate(today, months.toInt());
}
