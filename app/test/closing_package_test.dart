import 'package:budgiet/features/accounts/data/account_repository.dart';
import 'package:budgiet/features/accounts/domain/account.dart';
import 'package:budgiet/features/analytics/data/insights.dart';
import 'package:budgiet/features/analytics/data/offline_tools.dart';
import 'package:budgiet/features/planning/data/planning_repository.dart';
import 'package:budgiet/features/transactions/data/transaction_repository.dart';
import 'package:budgiet/infrastructure/database/app_database.dart';
import 'package:budgiet/infrastructure/database/manual_exchange_rates.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late LocalAccountRepository accounts;
  late PlanningRepository planning;
  late TransactionRepository transactions;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    accounts = LocalAccountRepository(db);
    planning = PlanningRepository(db);
    transactions = TransactionRepository(db);
    await accounts.save(
      const FinancialAccount(
        id: 'cash',
        name: 'Cash',
        type: 'cash',
        currency: 'EUR',
        balance: 10000,
      ),
    );
  });

  test(
    'Signed corrections change balances and stay out of cash flow',
    () async {
      for (final amount in [1200, -300]) {
        await transactions.save(
          type: 'adjustment',
          accountId: 'cash',
          amount: amount,
          description: 'Counted cash',
          date: '2026-11-10',
        );
      }
      final history = await transactions.watch().first;
      expect(
        history.map((row) => row.originalAmountMinor),
        unorderedEquals([1200, -300]),
      );
      expect(await db.select(db.transactionCategories).get(), isEmpty);
      expect(
        (await db.select(db.accounts).get()).single.openingBalanceMinor,
        10000,
      );
      expect((await accounts.list()).single.balance, 10900);

      final summary = (await InsightsRepository(db)
          .load(DateTime(2026, 11, 15), 30))['EUR']!;
      expect(summary.balance, 10900);
      expect(summary.income, 0);
      expect(summary.expense, 0);
      expect(summary.categories, isEmpty);

      final negative = history.singleWhere(
        (row) => row.originalAmountMinor < 0,
      );
      await transactions.setDeleted(negative.id, true);
      expect((await accounts.list()).single.balance, 11200);
      expect((await db.select(db.transactionRevisions).get()), hasLength(1));
      await transactions.setDeleted(negative.id, false);
      expect((await accounts.list()).single.balance, 10900);
    },
  );

  test(
    'Budget converts relevant splits once and applies signed refunds',
    () async {
      await transactions.addCategory('Groceries', 'expense', parentId: 'food');
      final child = (await db.select(db.categories).get()).singleWhere(
        (row) => row.name == 'Groceries',
      );
      await planning.addBudget(
        'Food',
        'food',
        'HUF',
        1000000,
        DateTime(2026, 11, 1),
        DateTime(2026, 11, 30),
        additionalCategories: [child.id],
      );
      final budget = (await db.select(db.budgets).get()).single;

      await transactions.save(
        type: 'expense',
        accountId: 'cash',
        splits: {child.id: 50, 'food': 50, 'housing': 100},
        amount: 200,
        description: 'Split receipt',
        date: '2026-11-10',
      );
      await transactions.save(
        type: 'expense',
        accountId: 'cash',
        categoryId: child.id,
        amount: 100,
        description: 'Refundable item',
        date: '2026-11-11',
      );
      final original = (await transactions.watch().first).singleWhere(
        (row) => row.description == 'Refundable item',
      );
      await transactions.save(
        type: 'refund',
        accountId: 'cash',
        refundOf: original.id,
        amount: 50,
        description: 'Partial refund',
        date: '2026-11-12',
      );

      final incomplete = await planning.budgetUsage(budget);
      expect(incomplete.actualMinor, isNull);
      expect(incomplete.missingActualCurrencies, {'EUR'});

      await ManualExchangeRates(db).saveRate('EUR', 'HUF', '400.125');
      final complete = await planning.budgetUsage(budget);
      // Half-up per transaction: 40013 + 40013 − 20006.
      expect(complete.actualMinor, 60020);
      expect(complete.missingActualCurrencies, isEmpty);
    },
  );

  test(
    'Projection includes in-period unpaid amounts and excludes skips',
    () async {
      await planning.addRule(
        'Recurring food',
        'cash',
        'food',
        'expense',
        1000,
        DateTime(2026, 11, 6),
        'weekly',
      );
      await planning.addBudget(
        'Food',
        'food',
        'HUF',
        1000000,
        DateTime(2026, 11, 1),
        DateTime(2026, 11, 27),
      );
      final budget = (await db.select(db.budgets).get()).single;
      final now = DateTime(2026, 11, 15);
      final incomplete = await planning.budgetUsage(budget, forecastFrom: now);
      expect(incomplete.actualMinor, 0);
      expect(incomplete.projectedMinor, isNull);
      expect(incomplete.missingProjectedCurrencies, {'EUR'});
      await ManualExchangeRates(db).saveRate('EUR', 'HUF', '400');
      final occurrences = {
        for (final row in await db.select(db.recurringOccurrences).get())
          row.dueDate: row.id,
      };
      await planning.pay(
        occurrences['2026-11-06']!,
        1000,
        DateTime(2026, 11, 6),
      );
      await planning.pay(
        occurrences['2026-11-13']!,
        250,
        DateTime(2026, 11, 13),
      );
      await planning.setSkipped(occurrences['2026-11-20']!, true);
      await planning.generate(DateTime(2026, 12, 4));

      final usage = await planning.budgetUsage(budget, forecastFrom: now);
      expect(usage.actualMinor, 500000);
      expect(usage.projectedMinor, 1200000);
      expect(usage.missingProjectedCurrencies, isEmpty);
      expect(
        (await planning.budgetUsage(
          budget,
          forecastFrom: DateTime(2026, 11, 28),
        )).projectedMinor,
        isNull,
      );
    },
  );

  test(
    'Read state persists and due-to-overdue keeps the same alert ID',
    () async {
      for (final name in ['Rent', 'Utilities']) {
        await planning.addRule(
          name,
          'cash',
          'housing',
          'expense',
          1000,
          DateTime(2026, 11, 20),
          'monthly',
        );
      }
      final alerts = await OfflineTools(db)
          .financialAlerts(DateTime(2026, 11, 15));
      expect(alerts, hasLength(2));
      expect(alerts.every((alert) => !alert.isRead), isTrue);
      await OfflineTools(db).markAlertsRead([alerts.first]);

      final tools = OfflineTools(db);
      final overdue = await tools.financialAlerts(DateTime(2026, 11, 21));
      expect(overdue.where((alert) => alert.isRead).single.id, alerts.first.id);
      expect(
        overdue.every((alert) => alert.message.startsWith('Lejárt')),
        isTrue,
      );
      await tools.markAlertsRead(overdue);
      expect(
        (await OfflineTools(db).financialAlerts(DateTime(2026, 11, 21)))
            .every((alert) => alert.isRead),
        isTrue,
      );
    },
  );
}
