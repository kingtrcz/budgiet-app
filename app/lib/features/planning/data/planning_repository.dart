import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/money/money.dart';
import '../../../infrastructure/database/app_database.dart';
import '../../../infrastructure/database/goal_exchange.dart';
import '../../../infrastructure/database/manual_exchange_rates.dart';
import '../../accounts/data/account_repository.dart';
import '../../transactions/data/transaction_repository.dart';

class BudgetUsage {
  const BudgetUsage({
    required this.actualMinor,
    required this.projectedMinor,
    required this.missingActualCurrencies,
    required this.missingProjectedCurrencies,
  });

  final int? actualMinor;
  final int? projectedMinor;
  final Set<String> missingActualCurrencies;
  final Set<String> missingProjectedCurrencies;
}

class PlanningRepository {
  PlanningRepository(this.db);
  final AppDatabase db;
  String id() => const Uuid().v4();
  static String day(DateTime d) => d.toIso8601String().substring(0, 10);
  void positive(int n) {
    if (n <= 0) {
      throw ArgumentError('Pozitív összeg szükséges.');
    }
  }

  Future<void> addRule(
    String name,
    String account,
    String category,
    String type,
    int amount,
    DateTime start,
    String frequency,
  ) async {
    positive(amount);
    if (name.trim().isEmpty ||
        !['weekly', 'monthly', 'yearly'].contains(frequency)) {
      throw ArgumentError('Érvénytelen szabály.');
    }
    final a = await (db.select(
      db.accounts,
    )..where((a) => a.id.equals(account))).getSingle();
    final c = await (db.select(
      db.categories,
    )..where((c) => c.id.equals(category))).getSingle();
    if (a.archivedAt != null || c.type != type) {
      throw StateError('Érvénytelen számla vagy kategória.');
    }
    await db
        .into(db.recurringRules)
        .insert(
          RecurringRulesCompanion.insert(
            id: id(),
            name: name.trim(),
            accountId: account,
            categoryId: category,
            type: type,
            amountMinor: amount,
            startDate: day(start),
            frequency: frequency,
            active: true,
          ),
        );
  }

  // Existing occurrences retain their original amount and schedule.
  Future<void> editRule(String ruleId, String name, int amount) =>
      db.transaction(() async {
        positive(amount);
        if (name.trim().isEmpty) {
          throw ArgumentError('Név szükséges.');
        }
        final before = await (db.select(
          db.recurringRules,
        )..where((r) => r.id.equals(ruleId))).getSingle();
        if (before.type == 'expense' && before.amountMinor != amount) {
          await db
              .into(db.userSettings)
              .insert(
                UserSettingsCompanion.insert(
                  key: 'recurringFee:${day(DateTime.now())}:${id()}',
                  value: jsonEncode({
                    'rule': ruleId,
                    'before': before.amountMinor,
                    'after': amount,
                    'at': DateTime.now().millisecondsSinceEpoch,
                  }),
                ),
              );
        }
        await (db.update(
          db.recurringRules,
        )..where((r) => r.id.equals(ruleId))).write(
          RecurringRulesCompanion(
            name: Value(name.trim()),
            amountMinor: Value(amount),
          ),
        );
      });

  Future<Map<String, List<({DateTime date, int before, int after})>>>
  feeChanges() async {
    final rows = await (db.select(
      db.userSettings,
    )..where((row) => row.key.like('recurringFee:%'))).get();
    final result = <String, List<({DateTime date, int before, int after})>>{};
    for (final row in rows) {
      final data = jsonDecode(row.value) as Map<String, dynamic>;
      final rule = data['rule'] as String;
      result.putIfAbsent(rule, () => []).add((
        date: DateTime.fromMillisecondsSinceEpoch(data['at'] as int),
        before: data['before'] as int,
        after: data['after'] as int,
      ));
    }
    for (final changes in result.values) {
      changes.sort((a, b) => b.date.compareTo(a.date));
    }
    return result;
  }

  static int annualizedFee(int amount, String frequency) =>
      amount *
      (switch (frequency) {
        'weekly' => 52,
        'monthly' => 12,
        'yearly' => 1,
        _ => throw ArgumentError.value(frequency, 'frequency'),
      });

  Future<void> closeGoal(String goalId) => db.transaction(() async {
    final rows = await (db.select(
      db.goalAllocations,
    )..where((a) => a.goalId.equals(goalId))).get();
    final totals = <String, int>{};
    for (final a in rows) {
      totals.update(
        a.accountId,
        (n) => n + a.amountMinor,
        ifAbsent: () => a.amountMinor,
      );
    }
    final exchanges = await goalExchanges();
    for (final e in totals.entries) {
      if (e.value > 0) {
        await _releaseGoal(
          goalId,
          e.key,
          e.value,
          rows.where((row) => row.accountId == e.key).toList(),
          exchanges,
        );
      }
    }
    await db
        .into(db.userSettings)
        .insert(
          UserSettingsCompanion.insert(
            key: 'closedGoal:$goalId',
            value: 'true',
          ),
          mode: InsertMode.insertOrReplace,
        );
  });

  Future<Map<String, int>> monthlyGoalAmounts() async {
    const prefix = 'goalMonthly:';
    final rows = await (db.select(
      db.userSettings,
    )..where((row) => row.key.like('$prefix%'))).get();
    return {
      for (final row in rows)
        row.key.substring(prefix.length): int.tryParse(row.value) ?? 0,
    };
  }

  Future<void> saveMonthlyGoalAmount(String currency, int amount) async {
    if (!Money.currencies.containsKey(currency) || amount < 0) {
      throw ArgumentError('Érvénytelen havi összeg.');
    }
    await db
        .into(db.userSettings)
        .insert(
          UserSettingsCompanion.insert(
            key: 'goalMonthly:$currency',
            value: amount.toString(),
          ),
          mode: InsertMode.insertOrReplace,
        );
  }

  Future<bool> isGoalClosed(String goalId) async =>
      (await (db.select(db.userSettings)
                ..where((s) => s.key.equals('closedGoal:$goalId')))
              .getSingleOrNull())
          ?.value ==
      'true';

  Future<void> renewBudget(Budget b, {bool automatic = false}) async {
    final start = DateTime.parse(b.startDate);
    final end = DateTime.parse(b.endDate);
    final next = DateTime(end.year, end.month, end.day + 1);
    final length = DateTime.utc(
      end.year,
      end.month,
      end.day,
    ).difference(DateTime.utc(start.year, start.month, start.day)).inDays;
    final wholeMonth =
        start.day == 1 &&
        end.year == start.year &&
        end.month == start.month &&
        end.day == DateTime(end.year, end.month + 1, 0).day;
    final nextEnd = wholeMonth
        ? DateTime(next.year, next.month + 1, 0)
        : DateTime(next.year, next.month, next.day + length);
    await db.transaction(() async {
      final existing =
          await (db.select(db.budgets)..where(
                (r) =>
                    r.name.equals(b.name) &
                    r.categoryId.equals(b.categoryId) &
                    r.currencyCode.equals(b.currencyCode) &
                    r.startDate.equals(day(next)),
              ))
              .get();
      if (existing.isNotEmpty) {
        if (automatic) {
          return;
        }
        throw StateError('Ez az időszak már létezik.');
      }
      final opt = await options(b);
      await addBudget(
        b.name,
        b.categoryId,
        b.currencyCode,
        b.amountMinor,
        next,
        nextEnd,
        additionalCategories: await budgetCategoryIds(b),
        threshold: opt?.threshold ?? 80,
        autoRenew: opt?.autoRenew ?? false,
      );
    });
  }

  Future<void> deactivateRule(String id) async {
    await (db.update(db.recurringRules)..where((r) => r.id.equals(id))).write(
      const RecurringRulesCompanion(active: Value(false)),
    );
  }

  Future<void> editBudget(String id, String name, int amount) async {
    positive(amount);
    if (name.trim().isEmpty) {
      throw ArgumentError('Név szükséges.');
    }
    await (db.update(db.budgets)..where((b) => b.id.equals(id))).write(
      BudgetsCompanion(name: Value(name.trim()), amountMinor: Value(amount)),
    );
  }

  Future<void> editGoal(
    String id,
    String name,
    int amount,
    DateTime deadline,
  ) async {
    positive(amount);
    if (name.trim().isEmpty) {
      throw ArgumentError('Név szükséges.');
    }
    await (db.update(db.savingsGoals)..where((g) => g.id.equals(id))).write(
      SavingsGoalsCompanion(
        name: Value(name.trim()),
        targetMinor: Value(amount),
        deadline: Value(day(deadline)),
      ),
    );
  }

  Future<void> generate(DateTime until, {String? frequency}) =>
      db.transaction(() async {
        final rules =
            await (db.select(db.recurringRules)..where(
                  (r) => frequency == null
                      ? r.active.equals(true)
                      : r.active.equals(true) & r.frequency.equals(frequency),
                ))
                .get();
        final existing = (await db.select(db.recurringOccurrences).get())
            .map((o) => o.id)
            .toSet();
        for (final r in rules) {
          final start = DateTime.parse(r.startDate);
          for (var i = 0; i < 10000; i++) {
            final month = DateTime(
              start.year,
              start.month + i * (r.frequency == 'yearly' ? 12 : 1),
            );
            final last = DateTime(month.year, month.month + 1, 0).day;
            final due = r.frequency == 'weekly'
                ? DateTime(start.year, start.month, start.day + 7 * i)
                : DateTime(
                    month.year,
                    month.month,
                    start.day > last ? last : start.day,
                  );
            if (day(due).compareTo(day(until)) > 0) {
              break;
            }
            final key = '${r.id}:${day(due)}';
            if (existing.contains(key)) {
              continue;
            }
            await db
                .into(db.recurringOccurrences)
                .insert(
                  RecurringOccurrencesCompanion.insert(
                    id: key,
                    ruleId: r.id,
                    dueDate: day(due),
                    amountMinor: r.amountMinor,
                  ),
                  mode: InsertMode.insertOrIgnore,
                );
          }
        }
      });
  Future<bool> isSkipped(String occurrence) async =>
      (await (db.select(db.userSettings)
                ..where((s) => s.key.equals('skippedOccurrence:$occurrence')))
              .getSingleOrNull())
          ?.value ==
      'true';

  Future<void> setSkipped(String occurrence, bool skipped) =>
      db.transaction(() async {
        await (db.select(
          db.recurringOccurrences,
        )..where((o) => o.id.equals(occurrence))).getSingle();
        if (skipped && await paid(occurrence) != 0) {
          throw StateError('Teljesített esemény nem hagyható ki.');
        }
        await db
            .into(db.userSettings)
            .insert(
              UserSettingsCompanion.insert(
                key: 'skippedOccurrence:$occurrence',
                value: skipped.toString(),
              ),
              mode: InsertMode.insertOrReplace,
            );
      });

  Future<void> editOccurrence(String occurrence, int amount) => db.transaction(
    () async {
      positive(amount);
      if (amount < await paid(occurrence)) {
        throw StateError('Az összeg nem lehet kisebb a teljesített összegnél.');
      }
      await (db.update(db.recurringOccurrences)
            ..where((o) => o.id.equals(occurrence)))
          .write(RecurringOccurrencesCompanion(amountMinor: Value(amount)));
    },
  );

  Future<int> paid(String occurrence) async {
    final rows = await db
        .customSelect(
          'SELECT COALESCE(SUM(t.original_amount_minor),0) AS total FROM recurring_payments p JOIN transactions t ON t.id=p.transaction_id WHERE p.occurrence_id=? AND t.deleted_at IS NULL',
          variables: [Variable.withString(occurrence)],
          readsFrom: {db.recurringPayments, db.transactions},
        )
        .getSingle();
    return rows.read<int>('total');
  }

  Future<void> pay(String occurrence, int amount, DateTime date) =>
      db.transaction(() async {
        positive(amount);
        final o = await (db.select(
          db.recurringOccurrences,
        )..where((o) => o.id.equals(occurrence))).getSingle();
        final r = await (db.select(
          db.recurringRules,
        )..where((r) => r.id.equals(o.ruleId))).getSingle();
        if (!r.active || await isSkipped(occurrence)) {
          throw StateError('A szabály nem aktív.');
        }
        if (amount > o.amountMinor - await paid(occurrence)) {
          throw StateError('Az összeg meghaladja a fennmaradó tartozást.');
        }
        final before = (await db.select(db.transactions).get())
            .map((t) => t.id)
            .toSet();
        await TransactionRepository(db).save(
          type: r.type,
          accountId: r.accountId,
          categoryId: r.categoryId,
          amount: amount,
          description: r.name,
          date: day(date),
        );
        final created = (await db.select(db.transactions).get()).singleWhere(
          (t) => !before.contains(t.id),
        );
        await db
            .into(db.recurringPayments)
            .insert(
              RecurringPaymentsCompanion.insert(
                id: id(),
                occurrenceId: occurrence,
                transactionId: created.id,
                amountMinor: amount,
              ),
            );
      });
  Future<void> addBudget(
    String name,
    String category,
    String currency,
    int amount,
    DateTime start,
    DateTime end, {
    List<String> additionalCategories = const [],
    int threshold = 80,
    bool autoRenew = false,
  }) async {
    positive(amount);
    if (name.trim().isEmpty ||
        end.isBefore(start) ||
        !Money.currencies.containsKey(currency)) {
      throw ArgumentError('Érvénytelen keret.');
    }
    final c = await (db.select(
      db.categories,
    )..where((c) => c.id.equals(category))).getSingle();
    if (c.type != 'expense') {
      throw ArgumentError('Kiadási kategória szükséges.');
    }
    if (threshold < 1 || threshold > 100) {
      throw ArgumentError('A küszöb 1–100% lehet.');
    }
    final ids = {category, ...additionalCategories};
    for (final key in ids) {
      final row = await (db.select(
        db.categories,
      )..where((c) => c.id.equals(key))).getSingle();
      if (row.type != 'expense') {
        throw ArgumentError('Kiadási kategória szükséges.');
      }
    }
    final budgetId = id();
    await db.transaction(() async {
      await db
          .into(db.budgets)
          .insert(
            BudgetsCompanion.insert(
              id: budgetId,
              name: name.trim(),
              categoryId: category,
              currencyCode: currency,
              amountMinor: amount,
              startDate: day(start),
              endDate: day(end),
            ),
          );
      for (final key in ids) {
        await db
            .into(db.budgetCategories)
            .insert(
              BudgetCategoriesCompanion.insert(
                budgetId: budgetId,
                categoryId: key,
              ),
            );
      }
      await db
          .into(db.budgetOptions)
          .insert(
            BudgetOptionsCompanion.insert(
              budgetId: budgetId,
              threshold: threshold,
              autoRenew: autoRenew,
            ),
          );
    });
  }

  Future<List<String>> budgetCategoryIds(Budget b) async {
    final rows = await (db.select(
      db.budgetCategories,
    )..where((r) => r.budgetId.equals(b.id))).get();
    return {b.categoryId, ...rows.map((r) => r.categoryId)}.toList();
  }

  Future<BudgetOption?> options(Budget b) => (db.select(
    db.budgetOptions,
  )..where((r) => r.budgetId.equals(b.id))).getSingleOrNull();

  Future<void> renewDueBudgets(DateTime now) async {
    // Catch up missed periods, bounded to avoid unbounded startup work.
    for (var pass = 0; pass < 120; pass++) {
      final rows = await db.select(db.budgets).get();
      for (final b in rows) {
        if ((await options(b))?.autoRenew != true ||
            b.endDate.compareTo(day(now)) >= 0) {
          continue;
        }
        await renewBudget(b, automatic: true);
      }
      if ((await db.select(db.budgets).get()).length == rows.length) break;
    }
  }

  Future<int> spent(Budget b) async {
    final usage = await budgetUsage(b);
    final actual = usage.actualMinor;
    if (actual == null) {
      throw StateError(
        'Hiányzó árfolyam: ${usage.missingActualCurrencies.join(', ')}',
      );
    }
    return actual;
  }

  Future<List<({Budget budget, int? remaining})>> previewExpense({
    required String date,
    required String currency,
    required Map<String, int> portions,
    String? transactionId,
  }) => db.transaction(() async {
    final rows =
        await (db.select(db.budgets)..where(
              (row) =>
                  row.startDate.isSmallerOrEqualValue(date) &
                  row.endDate.isBiggerOrEqualValue(date),
            ))
            .get();
    final categories = await db.select(db.categories).get();
    final parents = {
      for (final category in categories) category.id: category.parentId,
    };
    final rates = ManualExchangeRates(db);
    final previews = <({Budget budget, int? remaining})>[];
    for (final budget in rows) {
      final ids = (await budgetCategoryIds(budget)).toSet();
      final relevant = portions.entries.fold<int>(
        0,
        (sum, portion) =>
            ids.contains(portion.key) || ids.contains(parents[portion.key])
            ? sum + portion.value
            : sum,
      );
      if (relevant <= 0) {
        continue;
      }
      final usage = await budgetUsage(
        budget,
        excludingTransactionId: transactionId,
      );
      final converted = await rates.converted(
        relevant,
        currency,
        budget.currencyCode,
      );
      final spent = usage.actualMinor;
      previews.add((
        budget: budget,
        remaining: spent == null || converted == null
            ? null
            : budget.amountMinor - spent - converted,
      ));
    }
    return previews;
  });

  Future<BudgetUsage> budgetUsage(
    Budget b, {
    DateTime? forecastFrom,
    String? excludingTransactionId,
  }) => db.transaction(() async {
    final forecastDay = forecastFrom == null ? null : day(forecastFrom);
    final forecastActive =
        forecastDay != null && forecastDay.compareTo(b.endDate) <= 0;
    if (forecastActive) {
      await generate(DateTime.parse(b.endDate));
    }

    final categories = await budgetCategoryIds(b);
    final placeholders = List.filled(categories.length, '?').join(',');
    final rows = await db
        .customSelect(
          """
          SELECT t.original_currency_code AS currency,
                 CASE WHEN t.type = 'refund' THEN -SUM(tc.amount_minor)
                      ELSE SUM(tc.amount_minor) END AS amount
          FROM transaction_categories tc
          JOIN transactions t ON t.id = tc.transaction_id
          JOIN categories c ON c.id = tc.category_id
          WHERE t.deleted_at IS NULL AND t.type IN ('expense', 'refund')
            AND (? = 0 OR t.id != ?)
            AND t.transaction_date BETWEEN ? AND ?
            AND (c.id IN ($placeholders) OR c.parent_id IN ($placeholders))
          GROUP BY t.id, t.original_currency_code, t.type
          """,
          variables: [
            Variable.withInt(excludingTransactionId == null ? 0 : 1),
            Variable.withString(excludingTransactionId ?? ''),
            Variable.withString(b.startDate),
            Variable.withString(b.endDate),
            ...categories.map(Variable.withString),
            ...categories.map(Variable.withString),
          ],
          readsFrom: {db.transactions, db.transactionCategories, db.categories},
        )
        .get();

    final rates = ManualExchangeRates(db);
    final missingActual = <String>{};
    var actual = 0;
    for (final row in rows) {
      final currency = row.read<String>('currency');
      final converted = await rates.converted(
        row.read<int>('amount'),
        currency,
        b.currencyCode,
      );
      if (converted == null) {
        missingActual.add(currency);
      } else {
        actual += converted;
      }
    }

    final missingProjected = {...missingActual};
    var projected = actual;
    if (forecastActive) {
      final occurrences = await db
          .customSelect(
            """
            SELECT o.id, o.amount_minor AS amount, a.currency_code AS currency
            FROM recurring_occurrences o
            JOIN recurring_rules r ON r.id = o.rule_id
            JOIN accounts a ON a.id = r.account_id
            JOIN categories c ON c.id = r.category_id
            WHERE r.active = 1 AND r.type = 'expense'
              AND o.due_date BETWEEN ? AND ?
              AND (c.id IN ($placeholders) OR c.parent_id IN ($placeholders))
            """,
            variables: [
              Variable.withString(b.startDate),
              Variable.withString(b.endDate),
              ...categories.map(Variable.withString),
              ...categories.map(Variable.withString),
            ],
            readsFrom: {
              db.recurringOccurrences,
              db.recurringRules,
              db.accounts,
              db.categories,
            },
          )
          .get();
      for (final row in occurrences) {
        final occurrenceId = row.read<String>('id');
        if (await isSkipped(occurrenceId)) {
          continue;
        }
        final remaining = row.read<int>('amount') - await paid(occurrenceId);
        if (remaining <= 0) {
          continue;
        }
        final currency = row.read<String>('currency');
        final converted = await rates.converted(
          remaining,
          currency,
          b.currencyCode,
        );
        if (converted == null) {
          missingProjected.add(currency);
        } else {
          projected += converted;
        }
      }
    }

    return BudgetUsage(
      actualMinor: missingActual.isEmpty ? actual : null,
      projectedMinor: forecastActive && missingProjected.isEmpty
          ? projected
          : null,
      missingActualCurrencies: missingActual,
      missingProjectedCurrencies: missingProjected,
    );
  });

  Future<void> addGoal(
    String name,
    String currency,
    int amount,
    DateTime deadline,
  ) async {
    positive(amount);
    if (name.trim().isEmpty || !Money.currencies.containsKey(currency)) {
      throw ArgumentError('Érvénytelen céladatok.');
    }
    await db
        .into(db.savingsGoals)
        .insert(
          SavingsGoalsCompanion.insert(
            id: id(),
            name: name.trim(),
            currencyCode: currency,
            targetMinor: amount,
            deadline: day(deadline),
          ),
        );
  }

  Future<Map<String, GoalExchange>> goalExchanges() async =>
      GoalExchange.fromSettings(
        await (db.select(
          db.userSettings,
        )..where((row) => row.key.like('${GoalExchange.prefix}%'))).get(),
      );

  Future<void> _writeAllocation(
    String key,
    String goal,
    String account,
    int amount, {
    GoalExchange? exchange,
  }) async {
    await db
        .into(db.goalAllocations)
        .insert(
          GoalAllocationsCompanion.insert(
            id: key,
            goalId: goal,
            accountId: account,
            amountMinor: amount,
          ),
        );
    if (exchange != null) {
      await db
          .into(db.userSettings)
          .insert(
            UserSettingsCompanion.insert(
              key: '${GoalExchange.prefix}$key',
              value: exchange.encode(),
            ),
          );
    }
  }

  Future<void> _releaseGoal(
    String goal,
    String account,
    int amount,
    List<GoalAllocation> rows,
    Map<String, GoalExchange> exchanges,
  ) async {
    final foreign = rows.where((row) => exchanges.containsKey(row.id)).toList();
    if (foreign.isEmpty) {
      await _writeAllocation(id(), goal, account, -amount);
      return;
    }
    if (foreign.length != rows.length) {
      throw StateError('Hiányos devizás hozzárendelési adatok.');
    }
    final lots = foreign.where((row) => row.amountMinor > 0).toList();
    // UUID order makes the choice deterministic on every device.
    lots.sort((a, b) => a.id.compareTo(b.id));
    var outstanding = amount;
    for (final lot in lots) {
      final original = exchanges[lot.id]!;
      final released = foreign.where(
        (row) => row.amountMinor < 0 && exchanges[row.id]!.lotId == lot.id,
      );
      final releasedSource = released.fold<int>(
        0,
        (sum, row) => sum - row.amountMinor,
      );
      final releasedTarget = released.fold<int>(
        0,
        (sum, row) => sum - exchanges[row.id]!.targetMinor,
      );
      final available = lot.amountMinor - releasedSource;
      if (available <= 0) {
        continue;
      }
      final part = outstanding < available ? outstanding : available;
      final numerator =
          BigInt.from(releasedSource + part) *
          BigInt.from(original.targetMinor);
      final denominator = BigInt.from(lot.amountMinor);
      final cumulativeTarget =
          ((numerator * BigInt.two + denominator) ~/ (denominator * BigInt.two))
              .toInt();
      await _writeAllocation(
        id(),
        goal,
        account,
        -part,
        exchange: original.release(cumulativeTarget - releasedTarget),
      );
      outstanding -= part;
      if (outstanding == 0) {
        return;
      }
    }
    throw StateError('A felszabadítandó összeghez hiányzik a foglalás.');
  }

  Future<void> allocate(String goal, String account, int amount) =>
      db.transaction(() async {
        if (await isGoalClosed(goal)) {
          throw StateError('A cél lezárt.');
        }
        if (amount == 0 ||
            amount > 9000000000000000 ||
            amount < -9000000000000000) {
          throw ArgumentError('Érvényes, nem nulla összeg szükséges.');
        }
        final g = await (db.select(
          db.savingsGoals,
        )..where((g) => g.id.equals(goal))).getSingle();
        final a = (await LocalAccountRepository(
          db,
        ).list()).firstWhere((a) => a.id == account);
        if (a.type == 'credit') {
          throw StateError('Nem megfelelő számla.');
        }
        final all = await (db.select(
          db.goalAllocations,
        )..where((a) => a.accountId.equals(account))).get();
        final reserved = all.fold<int>(0, (s, a) => s + a.amountMinor);
        final rows = all.where((a) => a.goalId == goal).toList();
        final current = rows.fold<int>(0, (s, a) => s + a.amountMinor);
        if ((amount > 0 && amount > a.balance - reserved) ||
            current + amount < 0) {
          throw StateError('Nincs elegendő szabad vagy lefoglalt összeg.');
        }
        if (amount < 0) {
          final exchanges = await goalExchanges();
          if (a.currency != g.currencyCode &&
              rows.any((row) => !exchanges.containsKey(row.id))) {
            throw StateError('Hiányos devizás hozzárendelési adatok.');
          }
          await _releaseGoal(goal, account, -amount, rows, exchanges);
          return;
        }

        final key = id();
        GoalExchange? exchange;
        if (a.currency != g.currencyCode) {
          final quote = await ManualExchangeRates(db)
              .find(a.currency, g.currencyCode);
          if (quote == null) {
            throw StateError(
              'Hiányzó árfolyam: ${a.currency} → ${g.currencyCode}.',
            );
          }
          final converted = ManualExchangeRates.convert(
            amount,
            a.currency,
            g.currencyCode,
            quote.rate,
            inverse: quote.inverse,
          );
          if (converted == 0) {
            throw StateError('A cél pénznemében az összeg nullára kerekül.');
          }
          exchange = GoalExchange(
            source: a.currency,
            target: g.currencyCode,
            rate: quote.rate,
            inverse: quote.inverse,
            targetMinor: converted,
            lotId: key,
          );
        }
        await _writeAllocation(key, goal, account, amount, exchange: exchange);
      });
}
