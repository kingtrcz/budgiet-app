import 'package:budgiet/infrastructure/database/app_database.dart';
import 'package:budgiet/features/accounts/data/account_repository.dart';
import 'package:budgiet/features/accounts/domain/account.dart';
import 'package:budgiet/features/transactions/data/transaction_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Income, expense, transfer, edit, delete and restore', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final accounts = LocalAccountRepository(db);
    final repo = TransactionRepository(db);
    for (final id in ['a', 'b']) {
      await accounts.save(
        FinancialAccount(
          id: id,
          name: id,
          type: 'bank',
          currency: 'HUF',
          balance: 100000,
        ),
      );
    }
    Future<int> balance(String id) async =>
        (await accounts.watch().first).firstWhere((a) => a.id == id).balance;
    await repo.save(
      type: 'income',
      accountId: 'a',
      categoryId: 'salary',
      amount: 50000,
      description: 'Income',
      date: '2026-11-25',
    );
    expect(await balance('a'), 150000);
    await repo.save(
      type: 'expense',
      accountId: 'a',
      categoryId: 'food',
      amount: 10000,
      description: 'Expense',
      date: '2026-11-25',
    );
    expect(await balance('a'), 140000);
    await repo.save(
      type: 'transfer',
      accountId: 'a',
      targetId: 'b',
      amount: 20000,
      description: 'Transfer',
      date: '2026-11-25',
    );
    expect(await balance('a'), 120000);
    expect(await balance('b'), 120000);
    final t = (await repo.watch().first).firstWhere(
      (t) => t.type == 'transfer',
    );
    await repo.save(
      id: t.id,
      type: 'transfer',
      accountId: 'a',
      targetId: 'b',
      amount: 30000,
      description: 'Transfer',
      date: '2026-11-25',
    );
    expect(await balance('a'), 110000);
    await repo.setDeleted(t.id, true);
    expect(await balance('a'), 140000);
    await repo.setDeleted(t.id, false);
    expect(await balance('b'), 130000);
    await expectLater(
      repo.save(
        type: 'transfer',
        accountId: 'a',
        targetId: 'a',
        amount: 100,
        description: 'Invalid',
        date: '2026-11-25',
      ),
      throwsStateError,
    );
    expect(await balance('a'), 110000);
  });
  test('Foreign transfer preserves both amounts and category depth', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final accounts = LocalAccountRepository(db);
    final repo = TransactionRepository(db);
    await accounts.save(
      const FinancialAccount(
        id: 'h',
        name: 'HUF',
        type: 'bank',
        currency: 'HUF',
        balance: 1000000,
      ),
    );
    await accounts.save(
      const FinancialAccount(
        id: 'e',
        name: 'EUR',
        type: 'bank',
        currency: 'EUR',
        balance: 0,
      ),
    );
    await repo.save(
      type: 'transfer',
      accountId: 'h',
      targetId: 'e',
      amount: 400000,
      targetAmount: 1000,
      description: 'FX',
      date: '2026-11-26',
    );
    final rows = await accounts.watch().first;
    expect(rows.firstWhere((a) => a.id == 'h').balance, 600000);
    expect(rows.firstWhere((a) => a.id == 'e').balance, 1000);
    await repo.addCategory('Groceries', 'expense', parentId: 'food');
    final child = (await repo.watchCategories().first).firstWhere(
      (c) => c.name == 'Groceries',
    );
    expect(child.parentId, 'food');
    await expectLater(
      repo.addCategory('Too deep', 'expense', parentId: child.id),
      throwsStateError,
    );
  });
  test('Refund limits, splits and revision snapshots', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final accounts = LocalAccountRepository(db);
    final repo = TransactionRepository(db);
    await accounts.save(
      const FinancialAccount(
        id: 'a',
        name: 'A',
        type: 'bank',
        currency: 'HUF',
        balance: 100000,
      ),
    );
    await repo.save(
      type: 'expense',
      accountId: 'a',
      categoryId: 'food',
      amount: 10000,
      description: 'Expense',
      date: '2026-11-26',
    );
    final original = (await repo.watch().first).single;
    await repo.save(
      type: 'refund',
      accountId: 'a',
      refundOf: original.id,
      amount: 4000,
      description: 'Refund',
      date: '2026-11-26',
    );
    expect((await accounts.watch().first).single.balance, 94000);
    await expectLater(
      repo.save(
        type: 'refund',
        accountId: 'a',
        refundOf: original.id,
        amount: 7000,
        description: 'Invalid',
        date: '2026-11-26',
      ),
      throwsStateError,
    );
    await expectLater(repo.setDeleted(original.id, true), throwsStateError);
    await repo.save(
      type: 'expense',
      accountId: 'a',
      splits: {'food': 3000, 'housing': 2000},
      amount: 5000,
      description: 'Split',
      date: '2026-11-26',
    );
    final split = (await repo.watch().first).firstWhere(
      (t) => t.description == 'Split',
    );
    expect(
      (await db.select(db.transactionCategories).get())
          .where((c) => c.transactionId == split.id)
          .length,
      2,
    );
    Future<void> refundSplit(int amount, String description) => repo.save(
      type: 'refund',
      accountId: 'a',
      refundOf: split.id,
      amount: amount,
      description: description,
      date: '2026-11-26',
    );
    await refundSplit(1001, 'Partial split refund');
    final partial = (await repo.watch().first).singleWhere(
      (t) => t.description == 'Partial split refund',
    );
    Future<Map<String, int>> breakdown(String id) async => {
      for (final row in await db.select(db.transactionCategories).get())
        if (row.transactionId == id) row.categoryId: row.amountMinor,
    };
    expect(await breakdown(partial.id), {'food': 601, 'housing': 400});
    await repo.setDeleted(partial.id, true);
    await refundSplit(5000, 'Full split refund');
    await expectLater(repo.setDeleted(partial.id, false), throwsStateError);
    final full = (await repo.watch().first).singleWhere(
      (t) => t.description == 'Full split refund',
    );
    expect(await breakdown(full.id), {'food': 3000, 'housing': 2000});
    await repo.setDeleted(full.id, true);
    await repo.setDeleted(partial.id, false);
    await refundSplit(3999, 'Remaining split refund');
    final remaining = (await repo.watch().first).singleWhere(
      (t) => t.description == 'Remaining split refund',
    );
    expect(await breakdown(remaining.id), {'food': 2399, 'housing': 1600});
    await repo.setDeleted(remaining.id, true);
    await repo.setDeleted(partial.id, true);
    await repo.setDeleted(split.id, true);
    expect(
      (await db.select(db.transactionRevisions).get()).where(
        (row) => row.transactionId == split.id,
      ),
      hasLength(1),
    );
  });
}
