import 'package:budgiet/infrastructure/database/app_database.dart';
import 'package:budgiet/features/accounts/data/account_repository.dart';
import 'package:budgiet/features/accounts/domain/account.dart';
import 'package:budgiet/features/planning/data/planning_repository.dart';
import 'package:budgiet/features/transactions/data/transaction_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Monthly budgets catch up and retain calendar boundaries', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final p = PlanningRepository(db);
    await p.addBudget(
      'Food',
      'food',
      'HUF',
      10000,
      DateTime(2026, 1, 1),
      DateTime(2026, 1, 31),
      autoRenew: true,
    );
    await p.renewDueBudgets(DateTime(2026, 4, 15));
    final rows = await db.select(db.budgets).get();
    expect(rows.length, 4);
    expect(
      rows.singleWhere((b) => b.startDate == '2026-02-01').endDate,
      '2026-02-28',
    );
    expect(
      rows.singleWhere((b) => b.startDate == '2026-04-01').endDate,
      '2026-04-30',
    );
  });
  test(
    'Invalid dates and restoration of replaced recurring payment rejected',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await LocalAccountRepository(db).save(
        const FinancialAccount(
          id: 'a',
          name: 'Cash',
          type: 'cash',
          currency: 'HUF',
          balance: 100000,
        ),
      );
      final t = TransactionRepository(db);
      await expectLater(
        t.save(
          type: 'expense',
          accountId: 'a',
          categoryId: 'food',
          amount: 100,
          description: 'Invalid',
          date: '2026-02-30',
        ),
        throwsArgumentError,
      );
      final p = PlanningRepository(db);
      await p.addRule(
        'Food',
        'a',
        'food',
        'expense',
        1000,
        DateTime(2026, 1, 1),
        'monthly',
      );
      await p.generate(DateTime(2026, 1, 1));
      final o = (await db.select(db.recurringOccurrences).get()).single;
      await p.pay(o.id, 1000, DateTime(2026, 1, 1));
      final original = (await db.select(db.transactions).get()).single;
      await t.setDeleted(original.id, true);
      await p.pay(o.id, 1000, DateTime(2026, 1, 2));
      await expectLater(t.setDeleted(original.id, false), throwsStateError);
      expect(await p.paid(o.id), 1000);
    },
  );
}
