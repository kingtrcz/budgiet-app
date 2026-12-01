import 'package:budgiet/features/accounts/data/account_repository.dart';
import 'package:budgiet/features/analytics/data/insights.dart';
import 'package:budgiet/features/analytics/data/offline_tools.dart';
import 'package:budgiet/features/demo/demo_data.dart';
import 'package:budgiet/infrastructure/database/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Demo has an isolated balance and a purchase that should wait until payday',
    () async {
      final demo = AppDatabase.forTesting(NativeDatabase.memory());
      final other = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(demo.close);
      addTearDown(other.close);
      final now = DateTime(2026, 11, 29);
      await seedDemoData(demo, now);
      final scenario = (await OfflineTools(demo)
          .restoreScenario(demoScenarioName, 'HUF'))!;
      final summary = (await InsightsRepository(demo).load(now, 30))['HUF']!;
      final planned = ForecastComparison(
        start: now,
        days: 30,
        summary: summary,
        events: scenario,
      );
      final baseline = ForecastComparison(
        start: now,
        days: 30,
        summary: summary,
        events: const [],
      );
      expect(summary.balance, 8000000);
      expect(planned.firstShortfall?.date, '2026-12-03');
      expect(planned.firstShortfall?.simulated, -500000);
      expect(planned.timeline.last.simulated, 21500000);

      final afterPayday = (await OfflineTools(demo)
          .restoreScenario('Monitor fizetés után', 'HUF'))!;
      final laterPurchase = ForecastComparison(
        start: now,
        days: 30,
        summary: summary,
        events: afterPayday,
      );
      expect(laterPurchase.firstShortfall, isNull);
      expect(laterPurchase.timeline.last.simulated, 21500000);
      expect(baseline.earliestAffordableDate(3000000), '2026-12-07');
      expect(await LocalAccountRepository(other).list(), isEmpty);
    },
  );

  test(
    'Reminder preferences select events using the configured lead time',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final date = DateTime(2026, 11, 29);
      await seedDemoData(db, date);
      final tools = OfflineTools(db);
      Future<void> setting(String key, String value) async {
        await db
            .into(db.userSettings)
            .insertOnConflictUpdate(
              UserSettingsCompanion.insert(key: key, value: value),
            );
      }

      expect(
        (await tools.financialAlerts(date))
            .any((alert) => alert.message.contains('Lakbér')),
        isTrue,
      );
      await setting('reminderLeadDays', '3');
      expect(
        (await tools.financialAlerts(date))
            .any((alert) => alert.message.contains('Lakbér')),
        isFalse,
      );
      await setting('reminderLeadDays', '7');
      await setting('reminderPayments', 'off');
      expect(
        (await tools.financialAlerts(date))
            .any((alert) => alert.message.contains('Lakbér')),
        isFalse,
      );
      await setting('alerts', 'off');
      expect(await tools.financialAlerts(date), isEmpty);
    },
  );
}
