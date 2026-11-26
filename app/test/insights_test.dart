import 'package:budgiet/features/analytics/data/offline_tools.dart';
import 'package:budgiet/features/analytics/data/insights.dart';
import 'package:budgiet/infrastructure/database/app_database.dart';
import 'package:budgiet/features/accounts/data/account_repository.dart';
import 'package:budgiet/features/accounts/domain/account.dart';
import 'package:budgiet/features/transactions/data/transaction_repository.dart';
import 'package:budgiet/features/planning/data/planning_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Exact currency conversion and dated scenario persistence', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final tools = OfflineTools(db);
    await tools.saveRate('EUR', 'HUF', '400.25');
    expect(await tools.converted(100, 'EUR', 'HUF'), 40025);
    expect(await tools.converted(40025, 'HUF', 'EUR'), 100);
    expect(await tools.converted(100, 'USD', 'HUF'), isNull);
    await tools.saveScenario('Test', 'HUF', [
      const DatedChange('2026-12-01', -500),
    ]);
    expect((await tools.restoreScenario('Test', 'HUF'))!.single.amount, -500);
    await tools.deleteScenario('Test', 'HUF');
    expect(await tools.restoreScenario('Test', 'HUF'), isNull);
  });
  test('Currency summaries, forecast and simulation', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await LocalAccountRepository(db).save(
      const FinancialAccount(
        id: 'a',
        name: 'Cash',
        type: 'cash',
        currency: 'HUF',
        balance: 10000,
      ),
    );
    await TransactionRepository(db).save(
      type: 'expense',
      accountId: 'a',
      categoryId: 'food',
      amount: 2000,
      description: 'Food',
      date: '2026-11-01',
    );
    final p = PlanningRepository(db);
    await p.addRule(
      'Rent',
      'a',
      'housing',
      'expense',
      3000,
      DateTime(2026, 11, 30),
      'monthly',
    );
    await p.generate(DateTime(2026, 12, 15));
    final s = (await InsightsRepository(db)
        .load(DateTime(2026, 11, 15), 30))['HUF']!;
    expect(s.balance, 8000);
    expect(s.expense, 2000);
    expect(s.expectedExpense, 3000);
    expect(s.forecast, 5000);
    expect(s.simulate(-1000), 4000);
  });
}
