import 'dart:convert';

import 'package:budgiet/features/accounts/data/account_repository.dart';
import 'package:budgiet/features/accounts/domain/account.dart';
import 'package:budgiet/features/analytics/data/insights.dart';
import 'package:budgiet/features/planning/data/planning_repository.dart';
import 'package:budgiet/infrastructure/database/app_database.dart';
import 'package:budgiet/infrastructure/database/cloud_sync.dart';
import 'package:budgiet/infrastructure/database/manual_exchange_rates.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late CloudSync sync;
  late PlanningRepository planning;
  late LocalAccountRepository accounts;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    sync = CloudSync(db, 'user-a');
    addTearDown(sync.stop);
    planning = PlanningRepository(db);
    accounts = LocalAccountRepository(db);
    await accounts.save(
      const FinancialAccount(
        id: 'eur',
        name: 'Cash EUR',
        type: 'cash',
        currency: 'EUR',
        balance: 10000,
      ),
    );
  });

  test('Foreign reservation and release retain the original quote', () async {
    await planning.addGoal('Trip', 'HUF', 100000, DateTime(2027, 4));
    final goal = (await db.select(db.savingsGoals).get()).single;
    await expectLater(planning.allocate(goal.id, 'eur', 3), throwsStateError);
    expect(await db.select(db.goalAllocations).get(), isEmpty);

    final rates = ManualExchangeRates(db);
    await rates.saveRate('HUF', 'EUR', '0.0025');
    await planning.allocate(goal.id, 'eur', 3);
    await rates.saveRate('EUR', 'HUF', '500');
    await planning.allocate(goal.id, 'eur', -1);
    final rows = await db.select(db.goalAllocations).get();
    final exchanges = await planning.goalExchanges();
    final added = rows.singleWhere((row) => row.amountMinor > 0);
    final released = rows.singleWhere((row) => row.amountMinor < 0);
    expect(exchanges[added.id]!.targetMinor, 1200);
    expect(exchanges[released.id]!.targetMinor, -400);
    expect(exchanges[released.id]!.inverse, isTrue);
    expect(exchanges[released.id]!.rate, '0.0025');

    final summary = (await InsightsRepository(db)
        .load(DateTime(2026, 11, 27), 30))['EUR']!;
    expect(summary.balance, 10000);
    expect(summary.balance - summary.reserved, 9998);
    await expectLater(planning.allocate(goal.id, 'eur', -3), throwsStateError);

    final payload = await sync.snapshot();
    await sync.replace(payload);
    expect((await planning.goalExchanges()).length, 2);
    await planning.closeGoal(goal.id);
    expect(
      (await db.select(db.goalAllocations).get()).fold<int>(
        0,
        (sum, row) => sum + row.amountMinor,
      ),
      0,
    );
    expect(
      (await planning.goalExchanges()).values.fold<int>(
        0,
        (sum, entry) => sum + entry.targetMinor,
      ),
      0,
    );
  });

  test(
    'Restoring legacy backup keeps baseline and creates a reversible copy',
    () async {
      final previous = await sync.snapshot();
      await db
          .into(db.userSettings)
          .insert(
            UserSettingsCompanion.insert(
              key: CloudSync.backupKey,
              value: previous,
            ),
          );
      await db
          .into(db.userSettings)
          .insert(UserSettingsCompanion.insert(key: 'currency', value: 'EUR'));
      final current = await sync.snapshot();
      await sync.remember(current);

      const legacy = SyncBackup(CloudSync.backupKey, cloud: false);
      await sync.restoreBackup(legacy);
      expect(await sync.snapshot(), previous);
      expect(await sync.baseline(), current);
      expect(
        (await db.select(db.userSettings).get()).any(
          (row) => row.key == CloudSync.restorePendingKey,
        ),
        isTrue,
      );
      final all = (await sync.listBackups()).items;
      final created = all.singleWhere((row) => row.id != CloudSync.backupKey);
      await sync.restoreBackup(created);
      expect(await sync.snapshot(), current);
      expect((await sync.listBackups()).items, hasLength(3));
    },
  );

  test('Invalid row rolls back restore and its newly created backup', () async {
    final current = await sync.snapshot();
    final tampered = jsonDecode(current) as Map<String, dynamic>;
    final account =
        (tampered['accounts'] as List).single as Map<String, dynamic>;
    account['opening_balance_minor'] = 'not an integer';
    await db
        .into(db.userSettings)
        .insert(
          UserSettingsCompanion.insert(
            key: CloudSync.backupKey,
            value: jsonEncode(tampered),
          ),
        );
    await sync.remember(current);
    await expectLater(
      sync.restoreBackup(const SyncBackup(CloudSync.backupKey, cloud: false)),
      throwsStateError,
    );
    expect(await sync.snapshot(), current);
    expect(await sync.baseline(), current);
    expect((await sync.listBackups()).items, hasLength(1));
    expect((await accounts.list()).single.balance, 10000);
  });

  for (final kind in [
    'malformed JSON',
    'unknown schema',
    'broken foreign key',
  ]) {
    test('Restore rejects $kind without changing data or backup', () async {
      final original = await sync.snapshot();
      final data = jsonDecode(original) as Map<String, dynamic>;
      if (kind == 'unknown schema') {
        data['unknown_table'] = [];
      } else if (kind == 'broken foreign key') {
        final account =
            (data['accounts'] as List).single as Map<String, dynamic>;
        account['currency_code'] = 'MISSING';
      }
      final backup = kind == 'malformed JSON' ? '{' : jsonEncode(data);
      await db
          .into(db.userSettings)
          .insert(
            UserSettingsCompanion.insert(
              key: CloudSync.backupKey,
              value: backup,
            ),
          );
      await sync.remember(original);

      await expectLater(
        sync.restoreBackup(const SyncBackup(CloudSync.backupKey, cloud: false)),
        throwsA(anyOf(isA<FormatException>(), isA<StateError>())),
      );
      expect(await sync.snapshot(), original);
      expect(await sync.baseline(), original);
      final settings = await db.select(db.userSettings).get();
      expect(
        settings.singleWhere((row) => row.key == CloudSync.backupKey).value,
        backup,
      );
      expect((await sync.listBackups()).items, hasLength(1));
      expect(
        settings.any((row) => row.key == CloudSync.restorePendingKey),
        isFalse,
      );
    });
  }

  test(
    'Snapshot replacement rolls back when the session ends before commit',
    () async {
      final original = await sync.snapshot();
      final data = jsonDecode(original) as Map<String, dynamic>;
      final account = (data['accounts'] as List).single as Map<String, dynamic>;
      account['name'] = 'Remote replacement';
      await sync.remember(original);

      await expectLater(
        sync.replace(jsonEncode(data), canCommit: () => false),
        throwsStateError,
      );
      expect(await sync.snapshot(), original);
      expect(await sync.baseline(), original);
    },
  );
}
