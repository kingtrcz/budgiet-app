import 'dart:io';

import 'package:budgiet/features/accounts/data/account_repository.dart';
import 'package:budgiet/features/accounts/domain/account.dart';
import 'package:budgiet/features/planning/data/planning_repository.dart';
import 'package:budgiet/infrastructure/database/app_database.dart';
import 'package:budgiet/infrastructure/database/manual_exchange_rates.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Schema 6 to 7 preserves a foreign-currency goal reservation', () async {
    final directory = await Directory.systemTemp.createTemp(
      'budgiet_migration_',
    );
    addTearDown(() async {
      await directory.delete(recursive: true);
    });
    final file = File('${directory.path}/migration.sqlite');
    final seed = AppDatabase.forTesting(NativeDatabase(file));
    try {
      await LocalAccountRepository(seed).save(
        const FinancialAccount(
          id: 'eur',
          name: 'EUR számla',
          type: 'cash',
          currency: 'EUR',
          balance: 10000,
        ),
      );
      final planning = PlanningRepository(seed);
      await planning.addGoal('Utazás', 'HUF', 100000, DateTime(2027, 4));
      final goal = (await seed.select(seed.savingsGoals).get()).single;
      await ManualExchangeRates(seed).saveRate('EUR', 'HUF', '400');
      await planning.allocate(goal.id, 'eur', 3);
    } finally {
      await seed.close();
    }

    // Construct a synthetic v6 file using the v6->v7 schema delta.
    // The account, goal, allocation, and stored quote existed before v7.
    final db = AppDatabase.forTesting(
      NativeDatabase(
        file,
        setup: (database) {
          database.execute('DROP TABLE simulation_events');
          database.execute('DROP TABLE simulation_scenarios');
          database.execute('DROP TABLE manual_rates');
          database.execute('PRAGMA user_version = 6');
        },
      ),
    );
    addTearDown(db.close);

    final account = (await LocalAccountRepository(db).list()).single;
    final goal = (await db.select(db.savingsGoals).get()).single;
    final allocation = (await db.select(db.goalAllocations).get()).single;
    final exchange = (await PlanningRepository(db)
        .goalExchanges())[allocation.id]!;

    expect(account.balance, 10000);
    expect(goal.targetMinor, 100000);
    expect(allocation.goalId, goal.id);
    expect(allocation.accountId, account.id);
    expect(allocation.amountMinor, 3);
    expect(exchange.targetMinor, 1200);
    expect(exchange.rate, '400');
    expect(await db.select(db.manualRates).get(), isEmpty);
    expect(await db.select(db.simulationScenarios).get(), isEmpty);
    expect(await db.select(db.simulationEvents).get(), isEmpty);
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 7);
  });
}
