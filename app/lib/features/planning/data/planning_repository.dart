import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/money/money.dart';
import '../../../infrastructure/database/app_database.dart';
import '../../accounts/data/account_repository.dart';
import '../../transactions/data/transaction_repository.dart';

class PlanningRepository {
  PlanningRepository(this.db);
  final AppDatabase db;
  String id() => const Uuid().v4();
  static String day(DateTime d) => d.toIso8601String().substring(0, 10);
  void positive(int n) {
    if (n <= 0) {
      throw ArgumentError('Pozitív összeg szükséges.');
    }
  }

  Future<void> addRule(
    String name,
    String account,
    String category,
    String type,
    int amount,
    DateTime start,
    String frequency,
  ) async {
    positive(amount);
    if (name.trim().isEmpty ||
        !['weekly', 'monthly', 'yearly'].contains(frequency)) {
      throw ArgumentError('Érvénytelen szabály.');
    }
    final a = await (db.select(
      db.accounts,
    )..where((a) => a.id.equals(account))).getSingle();
    final c = await (db.select(
      db.categories,
    )..where((c) => c.id.equals(category))).getSingle();
    if (a.archivedAt != null || c.type != type) {
      throw StateError('Érvénytelen számla vagy kategória.');
    }
    await db
        .into(db.recurringRules)
        .insert(
          RecurringRulesCompanion.insert(
            id: id(),
            name: name.trim(),
            accountId: account,
            categoryId: category,
            type: type,
            amountMinor: amount,
            startDate: day(start),
            frequency: frequency,
            active: true,
          ),
        );
  }

  // Existing occurrences retain their original amount and schedule.
  Future<void> editRule(String ruleId, String name, int amount) async {
    positive(amount);
    if (name.trim().isEmpty) throw ArgumentError('Név szükséges.');
    await (db.update(
      db.recurringRules,
    )..where((r) => r.id.equals(ruleId))).write(
      RecurringRulesCompanion(
        name: Value(name.trim()),
        amountMinor: Value(amount),
      ),
    );
  }

  Future<void> closeGoal(String goalId) => db.transaction(() async {
    final rows = await (db.select(
      db.goalAllocations,
    )..where((a) => a.goalId.equals(goalId))).get();
    final totals = <String, int>{};
    for (final a in rows) {
      totals.update(
        a.accountId,
        (n) => n + a.amountMinor,
        ifAbsent: () => a.amountMinor,
      );
    }
    for (final e in totals.entries) {
      if (e.value != 0) {
        await db
            .into(db.goalAllocations)
            .insert(
              GoalAllocationsCompanion.insert(
                id: id(),
                goalId: goalId,
                accountId: e.key,
                amountMinor: -e.value,
              ),
            );
      }
    }
    await db
        .into(db.userSettings)
        .insert(
          UserSettingsCompanion.insert(
            key: 'closedGoal:$goalId',
            value: 'true',
          ),
          mode: InsertMode.insertOrReplace,
        );
  });

  Future<bool> isGoalClosed(String goalId) async =>
      (await (db.select(db.userSettings)
                ..where((s) => s.key.equals('closedGoal:$goalId')))
              .getSingleOrNull())
          ?.value ==
      'true';

  Future<void> renewBudget(Budget b, {bool automatic = false}) async {
    final start = DateTime.parse(b.startDate);
    final end = DateTime.parse(b.endDate);
    final next = DateTime(end.year, end.month, end.day + 1);
    final length = DateTime.utc(
      end.year,
      end.month,
      end.day,
    ).difference(DateTime.utc(start.year, start.month, start.day)).inDays;
    final nextEnd = DateTime(next.year, next.month, next.day + length);
    await db.transaction(() async {
      final existing =
          await (db.select(db.budgets)..where(
                (r) =>
                    r.name.equals(b.name) &
                    r.categoryId.equals(b.categoryId) &
                    r.currencyCode.equals(b.currencyCode) &
                    r.startDate.equals(day(next)),
              ))
              .get();
      if (existing.isNotEmpty) {
        if (automatic) {
          return;
        }
        throw StateError('Ez az időszak már létezik.');
      }
      final opt = await options(b);
      await addBudget(
        b.name,
        b.categoryId,
        b.currencyCode,
        b.amountMinor,
        next,
        nextEnd,
        additionalCategories: await budgetCategoryIds(b),
        threshold: opt?.threshold ?? 80,
        autoRenew: opt?.autoRenew ?? false,
      );
    });
  }

  Future<void> deactivateRule(String id) async {
    await (db.update(db.recurringRules)..where((r) => r.id.equals(id))).write(
      const RecurringRulesCompanion(active: Value(false)),
    );
  }

  Future<void> editBudget(String id, String name, int amount) async {
    positive(amount);
    if (name.trim().isEmpty) {
      throw ArgumentError('Név szükséges.');
    }
    await (db.update(db.budgets)..where((b) => b.id.equals(id))).write(
      BudgetsCompanion(name: Value(name.trim()), amountMinor: Value(amount)),
    );
  }

  Future<void> editGoal(
    String id,
    String name,
    int amount,
    DateTime deadline,
  ) async {
    positive(amount);
    if (name.trim().isEmpty) {
      throw ArgumentError('Név szükséges.');
    }
    await (db.update(db.savingsGoals)..where((g) => g.id.equals(id))).write(
      SavingsGoalsCompanion(
        name: Value(name.trim()),
        targetMinor: Value(amount),
        deadline: Value(day(deadline)),
      ),
    );
  }

  Future<void> generate(DateTime until) => db.transaction(() async {
    final rules = await (db.select(
      db.recurringRules,
    )..where((r) => r.active.equals(true))).get();
    final existing = (await db.select(db.recurringOccurrences).get())
        .map((o) => o.id)
        .toSet();
    for (final r in rules) {
      final start = DateTime.parse(r.startDate);
      for (var i = 0; i < 10000; i++) {
        final month = DateTime(
          start.year,
          start.month + i * (r.frequency == 'yearly' ? 12 : 1),
        );
        final last = DateTime(month.year, month.month + 1, 0).day;
        final due = r.frequency == 'weekly'
            ? DateTime(start.year, start.month, start.day + 7 * i)
            : DateTime(
                month.year,
                month.month,
                start.day > last ? last : start.day,
              );
        if (day(due).compareTo(day(until)) > 0) {
          break;
        }
        final key = '${r.id}:${day(due)}';
        if (existing.contains(key)) {
          continue;
        }
        await db
            .into(db.recurringOccurrences)
            .insert(
              RecurringOccurrencesCompanion.insert(
                id: key,
                ruleId: r.id,
                dueDate: day(due),
                amountMinor: r.amountMinor,
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }
    }
  });
  Future<int> paid(String occurrence) async {
    final rows = await db
        .customSelect(
          'SELECT COALESCE(SUM(t.original_amount_minor),0) AS total FROM recurring_payments p JOIN transactions t ON t.id=p.transaction_id WHERE p.occurrence_id=? AND t.deleted_at IS NULL',
          variables: [Variable.withString(occurrence)],
          readsFrom: {db.recurringPayments, db.transactions},
        )
        .getSingle();
    return rows.read<int>('total');
  }

  Future<void> pay(String occurrence, int amount, DateTime date) =>
      db.transaction(() async {
        positive(amount);
        final o = await (db.select(
          db.recurringOccurrences,
        )..where((o) => o.id.equals(occurrence))).getSingle();
        final r = await (db.select(
          db.recurringRules,
        )..where((r) => r.id.equals(o.ruleId))).getSingle();
        if (!r.active) {
          throw StateError('A szabály nem aktív.');
        }
        if (amount > o.amountMinor - await paid(occurrence)) {
          throw StateError('Az összeg meghaladja a fennmaradó tartozást.');
        }
        final before = (await db.select(db.transactions).get())
            .map((t) => t.id)
            .toSet();
        await TransactionRepository(db).save(
          type: r.type,
          accountId: r.accountId,
          categoryId: r.categoryId,
          amount: amount,
          description: r.name,
          date: day(date),
        );
        final created = (await db.select(db.transactions).get()).singleWhere(
          (t) => !before.contains(t.id),
        );
        await db
            .into(db.recurringPayments)
            .insert(
              RecurringPaymentsCompanion.insert(
                id: id(),
                occurrenceId: occurrence,
                transactionId: created.id,
                amountMinor: amount,
              ),
            );
      });
  Future<void> addBudget(
    String name,
    String category,
    String currency,
    int amount,
    DateTime start,
    DateTime end, {
    List<String> additionalCategories = const [],
    int threshold = 80,
    bool autoRenew = false,
  }) async {
    positive(amount);
    if (name.trim().isEmpty ||
        end.isBefore(start) ||
        !Money.currencies.containsKey(currency)) {
      throw ArgumentError('Érvénytelen keret.');
    }
    final c = await (db.select(
      db.categories,
    )..where((c) => c.id.equals(category))).getSingle();
    if (c.type != 'expense') {
      throw ArgumentError('Kiadási kategória szükséges.');
    }
    if (threshold < 1 || threshold > 100) {
      throw ArgumentError('A küszöb 1–100% lehet.');
    }
    final ids = {category, ...additionalCategories};
    for (final key in ids) {
      final row = await (db.select(
        db.categories,
      )..where((c) => c.id.equals(key))).getSingle();
      if (row.type != 'expense') {
        throw ArgumentError('Kiadási kategória szükséges.');
      }
    }
    final budgetId = id();
    await db.transaction(() async {
      await db
          .into(db.budgets)
          .insert(
            BudgetsCompanion.insert(
              id: budgetId,
              name: name.trim(),
              categoryId: category,
              currencyCode: currency,
              amountMinor: amount,
              startDate: day(start),
              endDate: day(end),
            ),
          );
      for (final key in ids) {
        await db
            .into(db.budgetCategories)
            .insert(
              BudgetCategoriesCompanion.insert(
                budgetId: budgetId,
                categoryId: key,
              ),
            );
      }
      await db
          .into(db.budgetOptions)
          .insert(
            BudgetOptionsCompanion.insert(
              budgetId: budgetId,
              threshold: threshold,
              autoRenew: autoRenew,
            ),
          );
    });
  }

  Future<List<String>> budgetCategoryIds(Budget b) async {
    final rows = await (db.select(
      db.budgetCategories,
    )..where((r) => r.budgetId.equals(b.id))).get();
    return {b.categoryId, ...rows.map((r) => r.categoryId)}.toList();
  }

  Future<BudgetOption?> options(Budget b) => (db.select(
    db.budgetOptions,
  )..where((r) => r.budgetId.equals(b.id))).getSingleOrNull();

  Future<void> renewDueBudgets(DateTime now) async {
    final rows = await db.select(db.budgets).get();
    for (final b in rows) {
      if ((await options(b))?.autoRenew != true ||
          b.endDate.compareTo(day(now)) >= 0) {
        continue;
      }
      await renewBudget(b, automatic: true);
    }
  }

  Future<int> spent(Budget b) async {
    final ids = await budgetCategoryIds(b);
    final placeholders = List.filled(ids.length, "?").join(",");
    final row = await db
        .customSelect(
          'SELECT COALESCE(SUM(CASE WHEN t.type=\'refund\' THEN -tc.amount_minor ELSE tc.amount_minor END),0) AS total FROM transaction_categories tc JOIN transactions t ON t.id=tc.transaction_id JOIN categories c ON c.id=tc.category_id WHERE t.deleted_at IS NULL AND t.type IN (\'expense\',\'refund\') AND t.original_currency_code=? AND t.transaction_date BETWEEN ? AND ? AND (c.id IN ($placeholders) OR c.parent_id IN ($placeholders))',
          variables: [
            Variable.withString(b.currencyCode),
            Variable.withString(b.startDate),
            Variable.withString(b.endDate),
            ...ids.map(Variable.withString),
            ...ids.map(Variable.withString),
          ],
          readsFrom: {db.transactions, db.transactionCategories, db.categories},
        )
        .getSingle();
    return row.read<int>('total');
  }

  Future<void> addGoal(
    String name,
    String currency,
    int amount,
    DateTime deadline,
  ) async {
    positive(amount);
    if (name.trim().isEmpty || !Money.currencies.containsKey(currency)) {
      throw ArgumentError('Érvénytelen céladatok.');
    }
    await db
        .into(db.savingsGoals)
        .insert(
          SavingsGoalsCompanion.insert(
            id: id(),
            name: name.trim(),
            currencyCode: currency,
            targetMinor: amount,
            deadline: day(deadline),
          ),
        );
  }

  Future<void> allocate(String goal, String account, int amount) =>
      db.transaction(() async {
        if (await isGoalClosed(goal)) throw StateError('A cél lezárt.');
        if (amount == 0) {
          throw ArgumentError('Nem nulla összeg szükséges.');
        }
        final g = await (db.select(
          db.savingsGoals,
        )..where((g) => g.id.equals(goal))).getSingle();
        final a = (await LocalAccountRepository(
          db,
        ).list()).firstWhere((a) => a.id == account);
        if (a.type == 'credit' || a.currency != g.currencyCode) {
          throw StateError('Nem megfelelő számla.');
        }
        final all = await (db.select(
          db.goalAllocations,
        )..where((a) => a.accountId.equals(account))).get();
        final reserved = all.fold<int>(0, (s, a) => s + a.amountMinor);
        final current = all
            .where((a) => a.goalId == goal)
            .fold<int>(0, (s, a) => s + a.amountMinor);
        if ((amount > 0 && amount > a.balance - reserved) ||
            current + amount < 0) {
          throw StateError('Nincs elegendő szabad összeg.');
        }
        await db
            .into(db.goalAllocations)
            .insert(
              GoalAllocationsCompanion.insert(
                id: id(),
                goalId: goal,
                accountId: account,
                amountMinor: amount,
              ),
            );
      });
}
