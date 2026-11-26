import 'package:budgiet/infrastructure/database/app_database.dart';
import 'package:budgiet/features/accounts/data/account_repository.dart';
import 'package:budgiet/features/accounts/domain/account.dart';
import 'package:budgiet/features/planning/data/planning_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Recurring partial payment, budget and goal reservations', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final accounts = LocalAccountRepository(db);
    final repo = PlanningRepository(db);
    await accounts.save(
      const FinancialAccount(
        id: 'a',
        name: 'Cash',
        type: 'cash',
        currency: 'HUF',
        balance: 100000,
      ),
    );
    await repo.addRule(
      'Food',
      'a',
      'food',
      'expense',
      10000,
      DateTime(2026, 1, 31),
      'monthly',
    );
    await repo.generate(DateTime(2026, 2, 28));
    await repo.generate(DateTime(2026, 2, 28));
    final occurrences = await db.select(db.recurringOccurrences).get();
    expect(occurrences.length, 2);
    expect(occurrences.any((o) => o.dueDate == '2026-02-28'), true);
    final o = occurrences.first;
    await repo.pay(o.id, 4000, DateTime(2026, 2, 1));
    expect(await repo.paid(o.id), 4000);
    await expectLater(
      repo.pay(o.id, 7000, DateTime(2026, 2, 1)),
      throwsStateError,
    );
    await repo.addBudget(
      'Food',
      'food',
      'HUF',
      20000,
      DateTime(2026, 2, 1),
      DateTime(2026, 2, 28),
    );
    expect(await repo.spent((await db.select(db.budgets).get()).single), 4000);
    await repo.addGoal('Goal', 'HUF', 50000, DateTime(2026, 12, 1));
    final g = (await db.select(db.savingsGoals).get()).single;
    await repo.allocate(g.id, 'a', 50000);
    await expectLater(repo.allocate(g.id, 'a', 50000), throwsStateError);
    await repo.allocate(g.id, 'a', -10000);
    expect((await accounts.watch().first).single.balance, 96000);
    expect((await accounts.list()).single.balance, 96000);
    await repo.renewBudget((await db.select(db.budgets).get()).single);
    expect((await db.select(db.budgets).get()).length, 2);
    await repo.closeGoal(g.id);
    expect(await repo.isGoalClosed(g.id), true);
    expect(
      (await db.select(db.goalAllocations).get()).fold<int>(
        0,
        (sum, a) => sum + a.amountMinor,
      ),
      0,
    );
    await expectLater(repo.allocate(g.id, 'a', 1000), throwsStateError);
    await repo.deactivateRule(occurrences.first.ruleId);
    await expectLater(
      repo.pay(o.id, 1000, DateTime(2026, 2, 1)),
      throwsStateError,
    );
  });
  test('Budget categories and renewal preserve options', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = PlanningRepository(db);
    await repo.addBudget(
      'Mixed',
      'food',
      'HUF',
      10000,
      DateTime(2026, 1, 1),
      DateTime(2026, 1, 31),
      additionalCategories: ['housing'],
      threshold: 65,
      autoRenew: true,
    );
    final b = (await db.select(db.budgets).get()).single;
    expect(await repo.budgetCategoryIds(b), containsAll(['food', 'housing']));
    await repo.renewDueBudgets(DateTime(2026, 2, 1));
    await repo.renewDueBudgets(DateTime(2026, 2, 1));
    final rows = await db.select(db.budgets).get();
    expect(rows.length, 2);
    final next = rows.singleWhere((r) => r.id != b.id);
    expect((await repo.options(next))?.threshold, 65);
    expect(
      await repo.budgetCategoryIds(next),
      containsAll(['food', 'housing']),
    );
  });
}
