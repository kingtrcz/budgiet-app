import 'package:budgiet/features/accounts/data/account_repository.dart';
import 'package:budgiet/features/accounts/domain/account.dart';
import 'package:budgiet/features/analytics/data/dated_change.dart';
import 'package:budgiet/features/analytics/data/insights.dart';
import 'package:budgiet/features/planning/data/planning_repository.dart';
import 'package:budgiet/infrastructure/database/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Accounts can show a shortfall despite a positive aggregate', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final accounts = LocalAccountRepository(db);
    await accounts.save(
      const FinancialAccount(
        id: 'a',
        name: 'Bills',
        type: 'bank',
        currency: 'HUF',
        balance: 1000,
      ),
    );
    await accounts.save(
      const FinancialAccount(
        id: 'b',
        name: 'Cash',
        type: 'cash',
        currency: 'HUF',
        balance: 4000,
      ),
    );
    final planning = PlanningRepository(db);
    final start = DateTime(2026, 11, 27);
    await planning.addRule(
      'Internet',
      'a',
      'housing',
      'expense',
      1500,
      DateTime(2026, 11, 30),
      'monthly',
    );
    final summary = (await InsightsRepository(db).load(start, 30))['HUF']!;
    expect(summary.forecast, 3500);
    final source = summary.accountForecasts['a']!;
    final target = summary.accountForecasts['b']!;
    expect(source.project(start, 30).firstShortfall?.date, '2026-11-30');
    expect(
      source
          .project(start, 30, transfer: const DatedChange('2026-11-29', 500))
          .firstShortfall,
      isNull,
    );
    expect(
      source
          .project(start, 30, transfer: const DatedChange('2026-12-01', 500))
          .firstShortfall,
      isNotNull,
    );
    expect(
      target
          .project(start, 30, transfer: const DatedChange('2026-11-29', -500))
          .simulated,
      3500,
    );
    expect(
      (await accounts.list())
          .firstWhere((account) => account.id == 'a')
          .balance,
      1000,
    );
  });

  test(
    'Fee history records price changes and leaves generated payments intact',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await LocalAccountRepository(db).save(
        const FinancialAccount(
          id: 'a',
          name: 'Cash',
          type: 'cash',
          currency: 'HUF',
          balance: 5000,
        ),
      );
      final planning = PlanningRepository(db);
      await planning.addRule(
        'Internet',
        'a',
        'housing',
        'expense',
        1000,
        DateTime(2026, 11, 27),
        'monthly',
      );
      final rule = (await db.select(db.recurringRules).get()).single;
      await planning.generate(DateTime(2026, 11, 27));
      await planning.editRule(rule.id, 'Online', 1000);
      await planning.editRule(rule.id, 'Online', 1200);
      final change = (await PlanningRepository(
        db,
      ).feeChanges())[rule.id]!.single;
      expect(change.before, 1000);
      expect(change.after, 1200);
      expect(PlanningRepository.annualizedFee(change.after, 'monthly'), 14400);
      expect(
        (await db.select(db.recurringOccurrences).get()).single.amountMinor,
        1000,
      );
    },
  );
}
