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
}
