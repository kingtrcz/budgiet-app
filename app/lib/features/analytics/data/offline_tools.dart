import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/money/money.dart';
import '../../../infrastructure/database/app_database.dart';
import '../../planning/data/planning_repository.dart';

class DatedChange {
  const DatedChange(this.date, this.amount);
  final String date;
  final int amount;
}

class OfflineTools {
  OfflineTools(this.db);
  final AppDatabase db;
  static String normalizeRate(String input) {
    final value = input.trim().replaceAll(',', '.');
    if (!RegExp(r'^\d{1,12}(\.\d{1,12})?$').hasMatch(value) ||
        BigInt.parse(value.replaceAll('.', '')) == BigInt.zero) {
      throw const FormatException(
        'Pozitív árfolyam szükséges, legfeljebb 12 tizedesjeggyel.',
      );
    }
    return value;
  }

  Future<void> saveRate(String source, String target, String rate) async {
    if (source == target ||
        !Money.currencies.containsKey(source) ||
        !Money.currencies.containsKey(target)) {
      throw ArgumentError('Eltérő pénznemek szükségesek.');
    }
    await db
        .into(db.manualRates)
        .insert(
          ManualRatesCompanion.insert(
            source: source,
            target: target,
            rate: normalizeRate(rate),
            recordedAt: DateTime.now().toIso8601String(),
          ),
          mode: InsertMode.insertOrReplace,
        );
  }

  static int convert(
    int amount,
    String source,
    String target,
    String rate, {
    bool inverse = false,
  }) {
    final parts = normalizeRate(rate).split('.');
    final numerator = BigInt.parse(parts.join());
    final denominator = BigInt.from(10)
        .pow(parts.length == 2 ? parts[1].length : 0);
    final n =
        BigInt.from(amount).abs() *
        (inverse ? denominator : numerator) *
        BigInt.from(10).pow(Money.currencies[target]!);
    final d =
        (inverse ? numerator : denominator) *
        BigInt.from(10).pow(Money.currencies[source]!);
    final rounded = (n * BigInt.two + d) ~/ (d * BigInt.two);
    if (rounded > BigInt.from(9000000000000000)) {
      throw RangeError('Túl nagy átváltott összeg.');
    }
    return rounded.toInt() * (amount < 0 ? -1 : 1);
  }

  Future<int?> converted(int amount, String source, String target) async {
    if (source == target || amount == 0) {
      return amount;
    }
    final direct =
        await (db.select(db.manualRates)
              ..where((r) => r.source.equals(source) & r.target.equals(target)))
            .getSingleOrNull();
    if (direct != null) {
      return convert(amount, source, target, direct.rate);
    }
    final reverse =
        await (db.select(db.manualRates)
              ..where((r) => r.source.equals(target) & r.target.equals(source)))
            .getSingleOrNull();
    return reverse == null
        ? null
        : convert(amount, source, target, reverse.rate, inverse: true);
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
  Future<List<String>> alerts(DateTime now) async {
    final settings = {
      for (final r in await db.select(db.userSettings).get()) r.key: r.value,
    };
    if (settings['alerts'] == 'off') {
      return [];
    }
    final p = PlanningRepository(db);
    final messages = <String>[];
    final today = PlanningRepository.day(now);
    final soon = PlanningRepository.day(
      DateTime(now.year, now.month, now.day + 7),
    );
    final rules = {
      for (final r in await db.select(db.recurringRules).get()) r.id: r,
    };
    for (final o in await db.select(db.recurringOccurrences).get()) {
      final r = rules[o.ruleId];
      if (r != null &&
          r.active &&
          r.type == 'expense' &&
          o.dueDate.compareTo(soon) <= 0 &&
          await p.paid(o.id) < o.amountMinor) {
        messages.add(
          '${o.dueDate.compareTo(today) < 0 ? "Lejárt" : "Esedékes"}: ${r.name} (${o.dueDate})',
        );
      }
    }
    for (final b in await db.select(db.budgets).get()) {
      if (b.startDate.compareTo(today) > 0 || b.endDate.compareTo(today) < 0) {
        continue;
      }
      final spent = await p.spent(b);
      final threshold = (await p.options(b))?.threshold ?? 80;
      if (spent * 100 >= b.amountMinor * threshold) {
        messages.add(
          '${b.name}: ${spent >= b.amountMinor ? "keret elérve" : "figyelmeztetési küszöb elérve"}',
        );
      }
    }
    return messages;
  }
}
