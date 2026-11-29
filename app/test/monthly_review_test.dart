import 'package:budgiet/features/accounts/data/account_repository.dart';
import 'package:budgiet/features/accounts/domain/account.dart';
import 'package:budgiet/features/analytics/data/insights.dart';
import 'package:budgiet/features/transactions/data/transaction_repository.dart';
import 'package:budgiet/infrastructure/database/app_database.dart';
import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Historical wealth uses dated ledger entries and separate currencies',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final accounts = LocalAccountRepository(db);
      final transactions = TransactionRepository(db);
      await withClock(Clock.fixed(DateTime(2026, 11, 1)), () async {
        await accounts.save(
          const FinancialAccount(
            id: 'a',
            name: 'Cash',
            type: 'cash',
            currency: 'HUF',
            balance: 10000,
          ),
        );
        await accounts.save(
          const FinancialAccount(
            id: 'b',
            name: 'Euro',
            type: 'bank',
            currency: 'EUR',
            balance: 100,
          ),
        );
      });
      await transactions.save(
        type: 'transfer',
        accountId: 'a',
        targetId: 'b',
        amount: 4000,
        targetAmount: 10,
        description: 'Exchange',
        date: '2026-11-10',
      );
      await transactions.save(
        type: 'expense',
        accountId: 'a',
        categoryId: 'food',
        amount: 500,
        description: 'Deleted',
        date: '2026-11-11',
      );
      await transactions.setDeleted(
        (await db.select(db.transactions).get())
            .singleWhere((row) => row.description == 'Deleted')
            .id,
        true,
      );
      await transactions.save(
        type: 'expense',
        accountId: 'a',
        categoryId: 'food',
        amount: 1000,
        description: 'Later',
        date: '2026-12-21',
      );

      final history = await InsightsRepository(db)
          .wealthHistory(DateTime(2026, 12, 15), months: 3);
      expect(history.first.balances, isEmpty);
      expect(history[1].balances, {'HUF': 6000, 'EUR': 110});
      expect(history.last.balances, history[1].balances);
      expect(history.last.date, DateTime(2026, 12, 15));
    },
  );

  test('Monthly review compares categories and excludes transfers from savings rate', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final accounts = LocalAccountRepository(db);
    final transactions = TransactionRepository(db);
    for (final id in ['a', 'b']) {
      await accounts.save(
        FinancialAccount(
          id: id,
          name: id,
          type: 'cash',
          currency: 'HUF',
          balance: 10000,
        ),
      );
    }
    await transactions.save(
      type: 'expense',
      accountId: 'a',
      categoryId: 'food',
      amount: 300,
      description: 'Previous',
      date: '2026-11-02',
    );
    await transactions.save(
      type: 'expense',
      accountId: 'a',
      categoryId: 'food',
      amount: 250,
      description: 'Current',
      date: '2026-12-03',
    );
    final incomeCategory = (await db.select(db.categories).get()).firstWhere(
      (category) => category.type == 'income',
    );
    await transactions.save(
      type: 'income',
      accountId: 'a',
      categoryId: incomeCategory.id,
      amount: 1000,
      description: 'Pay',
      date: '2026-12-04',
    );
    await transactions.save(
      type: 'transfer',
      accountId: 'a',
      targetId: 'b',
      amount: 700,
      description: 'Internal transfer',
      date: '2026-12-05',
    );
    final summary = (await InsightsRepository(db)
        .load(DateTime(2026, 12, 15), 30))['HUF']!;
    expect(summary.netCashFlow, 750);
    expect(summary.savingsRateBasisPoints, 7500);
    expect(summary.categories.values.single, 250);
    expect(summary.previousCategories.values.single, 300);
    expect(CurrencySummary().savingsRateBasisPoints, isNull);
  });
}
