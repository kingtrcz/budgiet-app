import 'package:budgiet/core/money/money.dart';
import 'package:budgiet/infrastructure/database/app_database.dart';
import 'package:budgiet/features/accounts/data/account_repository.dart';
import 'package:budgiet/features/accounts/domain/account.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Money exact minor units', () {
    expect(Money.parse('12500', 'HUF'), 1250000);
    expect(Money.parse('-125,50', 'EUR'), -12550);
    expect(Money.parse('1500', 'JPY'), 1500);
    expect(Money.parse('12.345', 'KWD'), 12345);
    expect(() => Money.parse('1.001', 'EUR'), throwsFormatException);
    expect(Money.format(-12550, 'EUR'), '-125,50');
  });
  test('Account create, edit and archive', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = LocalAccountRepository(db);
    const a = FinancialAccount(
      id: 'a',
      name: 'Bank',
      type: 'bank',
      currency: 'HUF',
      balance: 25000000,
    );
    await repo.save(a);
    expect((await repo.watch().first).single.balance, 25000000);
    await expectLater(repo.archive('a'), throwsStateError);
    await repo.save(
      const FinancialAccount(
        id: 'b',
        name: 'Cash',
        type: 'cash',
        currency: 'HUF',
        balance: 0,
      ),
    );
    await repo.save(
      const FinancialAccount(
        id: 'b',
        name: 'Wallet',
        type: 'cash',
        currency: 'HUF',
        balance: 0,
      ),
    );
    expect((await repo.watch().first).any((a) => a.name == 'Wallet'), isTrue);
    await repo.archive('b');
    expect((await repo.watch().first).length, 1);
  });
}
