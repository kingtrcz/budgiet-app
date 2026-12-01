import 'package:budgiet/features/accounts/data/account_repository.dart';
import 'package:budgiet/features/accounts/domain/account.dart';
import 'package:budgiet/features/analytics/data/spending_estimate.dart';
import 'package:budgiet/features/planning/data/planning_repository.dart';
import 'package:budgiet/features/transactions/data/transaction_repository.dart';
import 'package:budgiet/infrastructure/database/app_database.dart';
import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Three closed months use original expense dates and exclude recurring payments', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final accounts = LocalAccountRepository(db);
    Future<void> account(String id, String currency, DateTime created) =>
        withClock(
          Clock.fixed(created),
          () => accounts.save(
            FinancialAccount(
              id: id,
              name: id,
              type: 'bank',
              currency: currency,
              balance: 10000,
            ),
          ),
        );
    await account('a', 'HUF', DateTime(2026, 7, 31));
    await account('b', 'EUR', DateTime(2026, 7, 31));
    await account('c', 'USD', DateTime(2026, 9, 1));
    final transactions = TransactionRepository(db);
    await transactions.save(
      type: 'expense',
      accountId: 'a',
      amount: 900,
      splits: {'food': 300, 'housing': 600},
      description: 'Split',
      date: '2026-08-03',
    );
    final original = (await db.select(db.transactions).get()).single;
    await transactions.save(
      type: 'refund',
      accountId: 'a',
      amount: 300,
      refundOf: original.id,
      description: 'Refund',
      date: '2026-10-02',
    );
    await transactions.save(
      type: 'expense',
      accountId: 'b',
      amount: 301,
      categoryId: 'food',
      description: 'Euro expense',
      date: '2026-10-05',
    );
    await transactions.save(
      type: 'expense',
      accountId: 'a',
      amount: 900,
      categoryId: 'food',
      description: 'Current month',
      date: '2026-11-05',
    );
    final planning = PlanningRepository(db);
    await planning.addRule(
      'Rent',
      'a',
      'housing',
      'expense',
      900,
      DateTime(2026, 9, 1),
      'yearly',
    );
    await planning.generate(DateTime(2026, 10, 1));
    final occurrence = (await db.select(db.recurringOccurrences).get()).single;
    await planning.pay(occurrence.id, 900, DateTime(2026, 9, 1));

    final result = await estimateVariableSpending(db, DateTime(2026, 11, 20));
    expect(result.start, '2026-08-01');
    expect(result.end, '2026-10-31');
    expect(result.byCurrency['HUF']?.values, unorderedEquals([67, 133]));
    expect(result.byCurrency['EUR']?.values, [100]);
    expect(result.byCurrency.containsKey('USD'), isFalse);
    expect(result.insufficientHistory, {'USD'});
  });

  test(
    'Closed months average to 45000 HUF and exclude internal transfers',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final accounts = LocalAccountRepository(db);
      await withClock(Clock.fixed(DateTime(2026, 7, 31)), () async {
        for (final (id, currency) in [
          ('main', 'HUF'),
          ('cash', 'HUF'),
          ('zero', 'EUR'),
        ]) {
          await accounts.save(
            FinancialAccount(
              id: id,
              name: id,
              type: 'cash',
              currency: currency,
              balance: 50000000,
            ),
          );
        }
      });
      final repo = TransactionRepository(db);
      for (final (date, amount) in [
        ('2026-07-31', 9000),
        ('2026-08-01', 3000000),
        ('2026-09-15', 4500000),
        ('2026-10-31', 6000000),
        ('2026-11-01', 9000),
      ]) {
        await repo.save(
          type: 'expense',
          accountId: 'main',
          categoryId: 'food',
          amount: amount,
          description: 'Food',
          date: date,
        );
      }
      await repo.save(
        type: 'transfer',
        accountId: 'main',
        targetId: 'cash',
        amount: 12000,
        description: 'Internal transfer',
        date: '2026-10-31',
      );

      final estimate = await estimateVariableSpending(
        db,
        DateTime(2026, 11, 30),
      );
      expect(estimate.start, '2026-08-01');
      expect(estimate.end, '2026-10-31');
      expect(estimate.byCurrency['HUF'], {'Élelmiszer': 4500000});
      expect(estimate.byCurrency['EUR'], isEmpty);
      expect(estimate.insufficientHistory, isEmpty);
    },
  );
}
