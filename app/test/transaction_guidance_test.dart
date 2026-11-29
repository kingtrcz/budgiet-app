import 'package:budgiet/features/accounts/data/account_repository.dart';
import 'package:budgiet/features/accounts/domain/account.dart';
import 'package:budgiet/features/analytics/data/offline_tools.dart';
import 'package:budgiet/features/planning/data/planning_repository.dart';
import 'package:budgiet/features/transactions/data/transaction_repository.dart';
import 'package:budgiet/infrastructure/database/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Category rules are normalized and separated by transaction type',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await TransactionRepository(db)
          .saveCategoryRule(' Local   Shop ', 'expense', 'food');
      final reopened = TransactionRepository(db);
      expect(
        (await reopened.suggestedCategory('LOCAL shop', 'expense'))?.id,
        'food',
      );
      expect(await reopened.suggestedCategory('LOCAL shop', 'income'), isNull);
      expect(
        await reopened.suggestedCategory('LOCAL shop 2', 'expense'),
        isNull,
      );
    },
  );

  test(
    'Expense preview honors subcategories, edits and missing exchange rates',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final accounts = LocalAccountRepository(db);
      final transactions = TransactionRepository(db);
      final planning = PlanningRepository(db);
      await accounts.save(
        const FinancialAccount(
          id: 'a',
          name: 'Cash',
          type: 'cash',
          currency: 'HUF',
          balance: 10000,
        ),
      );
      await transactions.addCategory('Groceries', 'expense', parentId: 'food');
      final child = (await db.select(db.categories).get()).singleWhere(
        (row) => row.name == 'Groceries',
      );
      await planning.addBudget(
        'Food',
        'food',
        'HUF',
        5000,
        DateTime(2026, 11, 1),
        DateTime(2026, 11, 30),
        additionalCategories: [child.id],
      );
      await transactions.save(
        type: 'expense',
        accountId: 'a',
        categoryId: 'food',
        amount: 2000,
        description: 'Existing',
        date: '2026-11-10',
      );
      final transaction = (await db.select(db.transactions).get()).single;
      final edited = await planning.previewExpense(
        date: '2026-11-10',
        currency: 'HUF',
        transactionId: transaction.id,
        portions: {child.id: 3500, 'housing': 2000},
      );
      expect(edited.single.remaining, 1500);
      final missing = await planning.previewExpense(
        date: '2026-11-30',
        currency: 'EUR',
        portions: {child.id: 10},
      );
      expect(missing.single.remaining, isNull);
      await OfflineTools(db).saveRate('EUR', 'HUF', '400');
      final converted = await planning.previewExpense(
        date: '2026-11-30',
        currency: 'EUR',
        portions: {child.id: 10},
      );
      expect(converted.single.remaining, -1000);
      expect(
        (await db.select(db.transactions).get()).single.originalAmountMinor,
        2000,
      );
    },
  );
}
