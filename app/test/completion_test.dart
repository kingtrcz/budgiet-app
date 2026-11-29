import 'package:budgiet/infrastructure/database/app_database.dart';
import 'package:budgiet/features/accounts/data/account_repository.dart';
import 'package:budgiet/features/accounts/domain/account.dart';
import 'package:budgiet/features/planning/data/planning_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Skipped occurrences cannot be paid and can be restored', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final a = LocalAccountRepository(db);
    await a.save(
      const FinancialAccount(
        id: 'a',
        name: 'Cash',
        type: 'cash',
        currency: 'HUF',
        balance: 10000,
      ),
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
    await p.setSkipped(o.id, true);
    expect(await p.isSkipped(o.id), true);
    await expectLater(
      p.pay(o.id, 1000, DateTime(2026, 1, 1)),
      throwsStateError,
    );
    await p.setSkipped(o.id, false);
    await p.editOccurrence(o.id, 2000);
    await p.pay(o.id, 1500, DateTime(2026, 1, 1));
    await expectLater(p.editOccurrence(o.id, 1000), throwsStateError);
    await expectLater(p.setSkipped(o.id, true), throwsStateError);
  });
  test('Archived account can be reactivated', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final a = LocalAccountRepository(db);
    await a.save(
      const FinancialAccount(
        id: 'a',
        name: 'Cash',
        type: 'cash',
        currency: 'HUF',
        balance: 0,
      ),
    );
    await a.archive('a');
    expect(await a.list(), isEmpty);
    await a.reactivate('a');
    expect((await a.list()).single.id, 'a');
  });
}
