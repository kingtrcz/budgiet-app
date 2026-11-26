import '../../../infrastructure/database/app_database.dart';
import '../../accounts/data/account_repository.dart';
import '../../planning/data/planning_repository.dart';

class CurrencySummary {
  int balance = 0,
      income = 0,
      expense = 0,
      previousIncome = 0,
      previousExpense = 0,
      expectedIncome = 0,
      expectedExpense = 0,
      reserved = 0;
  final categories = <String, int>{};
  int get forecast => balance + expectedIncome - expectedExpense;
  int simulate(int change) => forecast + change;
}

class InsightsRepository {
  InsightsRepository(this.db);
  final AppDatabase db;
  Stream<int> changes() => db
      .customSelect(
        'SELECT 1 AS tick',
        readsFrom: {
          db.accounts,
          db.transactions,
          db.transactionEntries,
          db.transactionCategories,
          db.categories,
          db.recurringRules,
          db.recurringOccurrences,
          db.recurringPayments,
          db.budgets,
          db.savingsGoals,
          db.goalAllocations,
        },
      )
      .watch()
      .map((_) => 0);
  Future<Map<String, CurrencySummary>> load(
    DateTime now,
    int days, {
    DateTime? periodStart,
    DateTime? periodEnd,
  }) async {
    final planning = PlanningRepository(db);
    final end = DateTime(now.year, now.month, now.day + days);
    final result = <String, CurrencySummary>{};
    CurrencySummary get(String c) => result.putIfAbsent(c, CurrencySummary.new);
    final start = PlanningRepository.day(
      periodStart ?? DateTime(now.year, now.month),
    );
    final anchor = periodStart ?? DateTime(now.year, now.month);
    final previous = PlanningRepository.day(
      DateTime(anchor.year, anchor.month - 1),
    );
    final today = PlanningRepository.day(periodEnd ?? now);
    final accounts = await LocalAccountRepository(db).list();
    for (final a in accounts) {
      get(a.currency).balance += a.balance;
    }
    final rows = await (db.select(
      db.transactions,
    )..where((t) => t.deletedAt.isNull())).get();
    final currentExpenses = <String, Transaction>{};
    for (final t in rows) {
      if (t.transactionDate.compareTo(previous) < 0 ||
          t.transactionDate.compareTo(today) > 0 ||
          t.type == 'transfer') {
        continue;
      }
      final s = get(t.originalCurrencyCode);
      final current = t.transactionDate.compareTo(start) >= 0;
      final n = t.originalAmountMinor;
      if (t.type == 'income') {
        if (current) {
          s.income += n;
        } else {
          s.previousIncome += n;
        }
      }
      if (t.type == 'expense' || t.type == 'refund') {
        final signed = t.type == 'refund' ? -n : n;
        if (current) {
          s.expense += signed;
          currentExpenses[t.id] = t;
        } else {
          s.previousExpense += signed;
        }
      }
    }
    final names = {
      for (final c in await db.select(db.categories).get()) c.id: c.name,
    };
    for (final c in await db.select(db.transactionCategories).get()) {
      final t = currentExpenses[c.transactionId];
      if (t == null) {
        continue;
      }
      final s = get(t.originalCurrencyCode);
      final name = names[c.categoryId] ?? c.categoryId;
      s.categories.update(
        name,
        (n) => n + (t.type == 'refund' ? -c.amountMinor : c.amountMinor),
        ifAbsent: () => t.type == 'refund' ? -c.amountMinor : c.amountMinor,
      );
    }
    final rules = {
      for (final r in await db.select(db.recurringRules).get()) r.id: r,
    };
    final currencies = {for (final a in accounts) a.id: a.currency};
    for (final o in await db.select(db.recurringOccurrences).get()) {
      final r = rules[o.ruleId];
      if (r == null ||
          !r.active ||
          o.dueDate.compareTo(PlanningRepository.day(end)) > 0) {
        continue;
      }
      final currency = currencies[r.accountId];
      if (currency == null) {
        continue;
      }
      final remaining = o.amountMinor - await planning.paid(o.id);
      if (remaining <= 0) {
        continue;
      }
      if (r.type == 'income') {
        get(currency).expectedIncome += remaining;
      } else {
        get(currency).expectedExpense += remaining;
      }
    }
    for (final a in await db.select(db.goalAllocations).get()) {
      final currency = currencies[a.accountId];
      if (currency != null) {
        get(currency).reserved += a.amountMinor;
      }
    }
    return result;
  }
}
