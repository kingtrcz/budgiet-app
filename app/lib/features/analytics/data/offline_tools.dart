import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/money/money.dart';
import '../../../infrastructure/database/app_database.dart';
import '../../../infrastructure/database/manual_exchange_rates.dart';
import '../../planning/data/planning_repository.dart';
import 'dated_change.dart';
import 'insights.dart';

export 'dated_change.dart';

class FinancialAlert {
  const FinancialAlert(this.id, this.message, {required this.isRead});

  final String id;
  final String message;
  final bool isRead;
}

class OfflineTools {
  OfflineTools(this.db);
  final AppDatabase db;
  static String normalizeRate(String input) =>
      ManualExchangeRates.normalizeRate(input);

  Future<void> saveRate(String source, String target, String rate) =>
      ManualExchangeRates(db).saveRate(source, target, rate);

  static int convert(
    int amount,
    String source,
    String target,
    String rate, {
    bool inverse = false,
  }) => ManualExchangeRates.convert(
    amount,
    source,
    target,
    rate,
    inverse: inverse,
  );

  Future<int?> converted(int amount, String source, String target) =>
      ManualExchangeRates(db).converted(amount, source, target);

  static const _reservePrefix = 'forecastReserve:';

  Stream<Map<String, int>> watchForecastReserves() =>
      (db.select(
        db.userSettings,
      )..where((row) => row.key.like('$_reservePrefix%'))).watch().map(
        (rows) => {
          for (final row in rows)
            row.key.substring(_reservePrefix.length):
                int.tryParse(row.value) ?? 0,
        },
      );

  Future<void> saveForecastReserve(String currency, int amount) async {
    if (amount < 0) {
      throw ArgumentError.value(amount, 'amount');
    }
    await db
        .into(db.userSettings)
        .insert(
          UserSettingsCompanion.insert(
            key: '$_reservePrefix$currency',
            value: amount.toString(),
          ),
          mode: InsertMode.insertOrReplace,
        );
  }

  Future<void> saveScenario(
    String name,
    String currency,
    List<DatedChange> events,
  ) async {
    if (name.trim().isEmpty) {
      throw ArgumentError('Név szükséges.');
    }
    await db.transaction(() async {
      final existing =
          await (db.select(db.simulationScenarios)..where(
                (r) => r.name.equals(name.trim()) & r.currency.equals(currency),
              ))
              .getSingleOrNull();
      final id = existing?.id ?? const Uuid().v4();
      if (existing == null) {
        await db
            .into(db.simulationScenarios)
            .insert(
              SimulationScenariosCompanion.insert(
                id: id,
                name: name.trim(),
                currency: currency,
              ),
            );
      }
      await (db.delete(
        db.simulationEvents,
      )..where((r) => r.scenarioId.equals(id))).go();
      for (final event in events) {
        await db
            .into(db.simulationEvents)
            .insert(
              SimulationEventsCompanion.insert(
                id: const Uuid().v4(),
                scenarioId: id,
                eventDate: event.date,
                amountMinor: event.amount,
              ),
            );
      }
    });
  }

  Future<List<String>> scenarioNames(String currency) async {
    final rows =
        await (db.select(db.simulationScenarios)
              ..where((row) => row.currency.equals(currency))
              ..orderBy([(row) => OrderingTerm.asc(row.name)]))
            .get();
    return rows.map((row) => row.name).toList();
  }

  Future<List<DatedChange>?> restoreScenario(
    String name,
    String currency,
  ) async {
    final row =
        await (db.select(db.simulationScenarios)..where(
              (r) => r.name.equals(name.trim()) & r.currency.equals(currency),
            ))
            .getSingleOrNull();
    if (row == null) {
      return null;
    }
    return (await (db.select(
          db.simulationEvents,
        )..where((r) => r.scenarioId.equals(row.id))).get())
        .map((r) => DatedChange(r.eventDate, r.amountMinor))
        .toList();
  }

  Future<void> deleteScenario(String name, String currency) =>
      db.transaction(() async {
        final row =
            await (db.select(db.simulationScenarios)..where(
                  (r) =>
                      r.name.equals(name.trim()) & r.currency.equals(currency),
                ))
                .getSingleOrNull();
        if (row == null) {
          return;
        }
        await (db.delete(
          db.simulationEvents,
        )..where((r) => r.scenarioId.equals(row.id))).go();
        await (db.delete(
          db.simulationScenarios,
        )..where((r) => r.id.equals(row.id))).go();
      });
  Future<List<String>> alerts(DateTime now) async =>
      (await financialAlerts(now)).map((alert) => alert.message).toList();

  Future<void> markAlertsRead(Iterable<FinancialAlert> alerts) =>
      db.transaction(() async {
        for (final alert in alerts.where((alert) => !alert.isRead)) {
          await db
              .into(db.userSettings)
              .insert(
                UserSettingsCompanion.insert(
                  key: 'readAlert:${alert.id}',
                  value: 'true',
                ),
                mode: InsertMode.insertOrIgnore,
              );
        }
      });

  Future<List<FinancialAlert>> financialAlerts(DateTime now) async {
    final settings = {
      for (final r in await db.select(db.userSettings).get()) r.key: r.value,
    };
    if (settings['alerts'] == 'off') {
      return [];
    }
    final p = PlanningRepository(db);
    final messages = <FinancialAlert>[];
    void addAlert(String id, String message) {
      messages.add(
        FinancialAlert(
          id,
          message,
          isRead: settings['readAlert:$id'] == 'true',
        ),
      );
    }

    final today = PlanningRepository.day(now);
    final lead = switch (settings['reminderLeadDays']) {
      '1' => 1,
      '3' => 3,
      _ => 7,
    };
    final horizon = DateTime(now.year, now.month, now.day + lead);
    final soon = PlanningRepository.day(horizon);
    if (settings['reminderPayments'] != 'off') {
      await p.generate(horizon);
      final rules = {
        for (final r in await db.select(db.recurringRules).get()) r.id: r,
      };
      for (final o in await db.select(db.recurringOccurrences).get()) {
        final r = rules[o.ruleId];
        if (r != null &&
            r.active &&
            r.type == 'expense' &&
            !await p.isSkipped(o.id) &&
            o.dueDate.compareTo(soon) <= 0 &&
            await p.paid(o.id) < o.amountMinor) {
          addAlert(
            'occurrence:${o.id}',
            '${o.dueDate.compareTo(today) < 0 ? "Lejárt" : "Esedékes"}: ${r.name} (${o.dueDate})',
          );
        }
      }
    }
    if (settings['reminderGoals'] == 'on') {
      final goalExchanges = await p.goalExchanges();
      final allocations = await db.select(db.goalAllocations).get();
      for (final goal in await db.select(db.savingsGoals).get()) {
        if (goal.deadline.compareTo(soon) > 0 ||
            await p.isGoalClosed(goal.id)) {
          continue;
        }
        final reserved = allocations
            .where((row) => row.goalId == goal.id)
            .fold<int>(
              0,
              (total, row) =>
                  total +
                  (goalExchanges[row.id]?.targetMinor ?? row.amountMinor),
            );
        if (reserved < goal.targetMinor) {
          addAlert(
            'goalDeadline:${goal.id}:${goal.deadline}',
            'Megtakarítási cél: ${goal.name} (${goal.deadline}) · '
                '${Money.display(goal.targetMinor - reserved, goal.currencyCode)} hiányzik',
          );
        }
      }
    }
    if (settings['reminderShortfall'] == 'on') {
      final forecasts = await InsightsRepository(db).load(now, lead);
      for (final summary in forecasts.values) {
        for (final account in summary.accountForecasts.values) {
          final point = account.project(now, lead).firstShortfall;
          if (point != null) {
            addAlert(
              'accountShortfall:${account.id}:${point.date}',
              '${account.name}: ${point.date} nap végén várhatóan '
                  '${Money.display(-point.simulated, account.currency)} hiányzik.',
            );
          }
        }
      }
    }
    if (settings['reminderBudgets'] == 'off') {
      return messages;
    }
    for (final b in await db.select(db.budgets).get()) {
      if (b.startDate.compareTo(today) > 0 || b.endDate.compareTo(today) < 0) {
        continue;
      }
      final spent = (await p.budgetUsage(b)).actualMinor;
      final threshold = (await p.options(b))?.threshold ?? 80;
      if (spent != null && spent * 100 >= b.amountMinor * threshold) {
        final reachedLimit = spent >= b.amountMinor;
        addAlert(
          'budget:${b.id}:${reachedLimit ? 'limit' : 'threshold'}',
          '${b.name}: ${reachedLimit ? "keret elérve" : "figyelmeztetési küszöb elérve"}',
        );
      }
    }
    return messages;
  }
}
