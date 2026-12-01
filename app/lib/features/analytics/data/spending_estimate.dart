import 'package:drift/drift.dart';

import '../../../infrastructure/database/app_database.dart';
import '../../planning/data/planning_repository.dart';

class SpendingEstimate {
  const SpendingEstimate(
    this.start,
    this.end,
    this.byCurrency, {
    this.insufficientHistory = const {},
  });

  final String start;
  final String end;
  // A currency is present only if an account existed at the start of the window.
  final Map<String, Map<String, int>> byCurrency;
  final Set<String> insufficientHistory;
}

Future<SpendingEstimate> estimateVariableSpending(
  AppDatabase db,
  DateTime now,
) => db.transaction(() async {
  final firstMonth = DateTime(now.year, now.month - 3);
  final firstDay = PlanningRepository.day(firstMonth);
  final cutoff = PlanningRepository.day(DateTime(now.year, now.month));
  final lastDay = PlanningRepository.day(DateTime(now.year, now.month, 0));
  final rows = await db
      .customSelect(
        """
    SELECT expense.original_currency_code AS currency,
           portion.category_id AS category,
           category.name AS name,
           SUM(CASE WHEN item.type = 'refund'
                    THEN -portion.amount_minor ELSE portion.amount_minor END) AS net
    FROM transactions item
    JOIN transactions expense ON expense.id = COALESCE(item.refund_of, item.id)
    JOIN transaction_categories portion ON portion.transaction_id = item.id
    JOIN categories category ON category.id = portion.category_id
    WHERE item.deleted_at IS NULL AND expense.deleted_at IS NULL
      AND item.type IN ('expense', 'refund') AND expense.type = 'expense'
      AND expense.transaction_date >= ? AND expense.transaction_date < ?
      AND item.transaction_date < ?
      AND NOT EXISTS (
        SELECT 1 FROM recurring_payments payment WHERE payment.transaction_id = expense.id
      )
    GROUP BY expense.original_currency_code, portion.category_id, category.name
    ORDER BY currency, name, category
    """,
        variables: [
          Variable.withString(firstDay),
          Variable.withString(cutoff),
          Variable.withString(cutoff),
        ],
        readsFrom: {
          db.transactions,
          db.transactionCategories,
          db.categories,
          db.recurringPayments,
        },
      )
      .get();
  final accounts = await db.select(db.accounts).get();
  final estimates = <String, Map<String, int>>{
    for (final account in accounts)
      if (account.createdAt <= firstMonth.millisecondsSinceEpoch)
        account.currencyCode: <String, int>{},
  };
  final totals = <String, Map<String, int>>{
    for (final currency in estimates.keys) currency: <String, int>{},
  };
  for (final row in rows) {
    final currency = totals[row.read<String>('currency')];
    if (currency == null) {
      continue;
    }
    final name = row.read<String>('name');
    final net = row.read<int>('net');
    currency.update(name, (previous) => previous + net, ifAbsent: () => net);
  }
  for (final currency in totals.entries) {
    for (final category in currency.value.entries) {
      final net = category.value;
      estimates[currency.key]![category.key] = net > 0 ? (net + 1) ~/ 3 : 0;
    }
  }
  final insufficientHistory =
      accounts.map((account) => account.currencyCode).toSet()
        ..removeAll(estimates.keys);
  return SpendingEstimate(
    firstDay,
    lastDay,
    estimates,
    insufficientHistory: insufficientHistory,
  );
});
