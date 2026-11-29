import 'package:drift/drift.dart';

import 'dated_change.dart';

import '../../../infrastructure/database/app_database.dart';
import '../../accounts/data/account_repository.dart';
import '../../planning/data/planning_repository.dart';

class CurrencySummary {
  int balance = 0,
      income = 0,
      expense = 0,
      previousIncome = 0,
      previousExpense = 0,
      expectedIncome = 0,
      expectedExpense = 0,
      reserved = 0;
  final categories = <String, int>{};
  final previousCategories = <String, int>{};

  int get netCashFlow => income - expense;

  int? get savingsRateBasisPoints => income > 0
      ? (BigInt.from(netCashFlow) * BigInt.from(10000) ~/ BigInt.from(income))
            .toInt()
      : null;
  final recurringForecast = <DatedChange>[];
  final accountForecasts = <String, AccountForecast>{};
  final goalReservations = <String, int>{};
  final goalNames = <String, String>{};

  int protectedGoalAmount(Set<String> goalIds) =>
      goalIds.fold(0, (sum, id) => sum + (goalReservations[id] ?? 0));

  int protectedAmount(int reserve, Set<String> goalIds) {
    final goals = protectedGoalAmount(goalIds);
    return goals > reserve ? goals : reserve;
  }

  int get forecast => balance + expectedIncome - expectedExpense;
  int simulate(int change) => forecast + change;
}

class AccountForecast {
  AccountForecast(this.id, this.name, this.currency, int balance)
    : summary = CurrencySummary()..balance = balance;

  final String id;
  final String name;
  final String currency;
  final CurrencySummary summary;

  void add(String date, int amount) {
    summary.recurringForecast.add(DatedChange(date, amount));
    if (amount >= 0) {
      summary.expectedIncome += amount;
    } else {
      summary.expectedExpense -= amount;
    }
  }

  ForecastComparison project(
    DateTime start,
    int days, {
    DatedChange? transfer,
  }) => ForecastComparison(
    start: start,
    days: days,
    summary: summary,
    events: [?transfer],
  );
}

class ForecastComparison {
  ForecastComparison({
    required DateTime start,
    required int days,
    required CurrencySummary summary,
    required Iterable<DatedChange> events,
  }) : baseline = summary.forecast,
       end = DateTime(start.year, start.month, start.day + days) {
    final firstDay = PlanningRepository.day(start);
    final lastDay = PlanningRepository.day(end);
    var total = 0;
    var count = 0;
    final simulatedEvents = <DatedChange>[];
    for (final event in events) {
      if (event.date.compareTo(firstDay) >= 0 &&
          event.date.compareTo(lastDay) <= 0) {
        total += event.amount;
        count++;
        simulatedEvents.add(event);
      }
    }
    difference = total;
    includedEvents = count;
    final changes = <String, (int, int)>{firstDay: (0, 0)};
    for (final event in summary.recurringForecast) {
      if (event.date.compareTo(lastDay) <= 0) {
        final day = event.date.compareTo(firstDay) < 0 ? firstDay : event.date;
        final previous = changes[day] ?? (0, 0);
        changes[day] = (previous.$1 + event.amount, previous.$2);
      }
    }
    for (final event in simulatedEvents) {
      final previous = changes[event.date] ?? (0, 0);
      changes[event.date] = (previous.$1, previous.$2 + event.amount);
    }
    var runningBaseline = summary.balance;
    var runningSimulation = summary.balance;
    final rows = <ForecastDay>[];
    for (final day in changes.keys.toList()..sort()) {
      final (planned, hypothetical) = changes[day]!;
      runningBaseline += planned;
      runningSimulation += planned + hypothetical;
      rows.add(
        ForecastDay(
          day,
          runningBaseline,
          runningSimulation,
          planned,
          hypothetical,
        ),
      );
    }
    timeline = List.unmodifiable(rows);
  }

  final DateTime end;
  final int baseline;
  late final int difference;
  late final int includedEvents;
  int get simulated => baseline + difference;
  late final List<ForecastDay> timeline;
  ForecastDay? get firstShortfall =>
      timeline.where((row) => row.simulated < 0).firstOrNull;
  // This forecast must exclude the purchase being evaluated.
  String? earliestAffordableDate(int cost, {int reserve = 0}) {
    if (cost <= 0) {
      throw ArgumentError.value(cost, 'cost', 'A kiadás legyen pozitív.');
    }
    if (timeline.any((row) => row.simulated < reserve)) {
      return null;
    }
    for (var i = timeline.length - 1; i >= 0; i--) {
      if (timeline[i].simulated - reserve < cost) {
        return i + 1 == timeline.length ? null : timeline[i + 1].date;
      }
    }
    return timeline.first.date;
  }

  int? maxAdditionalExpense(DateTime date, {int reserve = 0}) {
    final day = PlanningRepository.day(date);
    if (day.compareTo(timeline.first.date) < 0 ||
        day.compareTo(PlanningRepository.day(end)) > 0) {
      return null;
    }

    // On days with no events, the previous day's projected balance carries over.
    var minimum = timeline.last.simulated;
    for (final row in timeline.reversed) {
      if (row.simulated < minimum) {
        minimum = row.simulated;
      }
      if (row.date.compareTo(day) <= 0) {
        break;
      }
    }
    return minimum > reserve ? minimum - reserve : 0;
  }

  int daysBelow(int threshold) {
    final last = DateTime.utc(end.year, end.month, end.day);
    var count = 0;
    for (var i = 0; i < timeline.length; i++) {
      if (timeline[i].simulated < threshold) {
        final next = i + 1 < timeline.length
            ? DateTime.parse('${timeline[i + 1].date}T00:00:00Z')
            : last.add(const Duration(days: 1));
        final current = DateTime.parse('${timeline[i].date}T00:00:00Z');
        count += next.difference(current).inDays;
      }
    }
    return count;
  }

  ForecastDay get lowest => timeline.reduce(
    (lowest, row) => row.simulated < lowest.simulated ? row : lowest,
  );
}

class ForecastDay {
  const ForecastDay(
    this.date,
    this.baseline,
    this.simulated,
    this.planned,
    this.hypothetical,
  );

  final String date;
  final int baseline;
  final int simulated;
  final int planned;
  final int hypothetical;
}

class WealthPoint {
  const WealthPoint(this.date, this.balances);

  final DateTime date;
  final Map<String, int> balances;
}

class InsightsRepository {
  InsightsRepository(this.db);
  final AppDatabase db;
  Stream<int> changes() => db
      .customSelect(
        'SELECT 1 AS tick',
        readsFrom: {
          db.accounts,
          db.transactions,
          db.transactionEntries,
          db.transactionCategories,
          db.categories,
          db.recurringRules,
          db.recurringOccurrences,
          db.recurringPayments,
          db.budgets,
          db.savingsGoals,
          db.goalAllocations,
          db.manualRates,
        },
      )
      .watch()
      .map((_) => 0);

  /// Reconstructs balances from today's ledger, including archived accounts.
  Future<List<WealthPoint>> wealthHistory(
    DateTime now, {
    int months = 6,
  }) => db.transaction(() async {
    final today = DateTime(now.year, now.month, now.day);
    final monthStarts = [
      for (var offset = months - 1; offset >= 0; offset--)
        DateTime(today.year, today.month - offset),
    ];
    final accounts = await db.select(db.accounts).get();
    final ledger = await db
        .customSelect(
          """
          SELECT a.currency_code AS currency, SUBSTR(t.transaction_date, 1, 7) AS month,
                 SUM(e.amount_minor) AS amount
          FROM transaction_entries e
          JOIN accounts a ON a.id = e.account_id
          JOIN transactions t ON t.id = e.transaction_id
          WHERE t.deleted_at IS NULL AND t.transaction_date <= ?
          GROUP BY a.currency_code, SUBSTR(t.transaction_date, 1, 7)
          """,
          variables: [Variable.withString(PlanningRepository.day(today))],
          readsFrom: {db.accounts, db.transactionEntries, db.transactions},
        )
        .get();
    return [
      for (final month in monthStarts)
        () {
          final cutoff = month.month == today.month && month.year == today.year
              ? today
              : DateTime(month.year, month.month + 1, 0);
          final nextDay = DateTime(cutoff.year, cutoff.month, cutoff.day + 1);
          final key = PlanningRepository.day(cutoff).substring(0, 7);
          final totals = <String, int>{};
          void add(String currency, int amount) {
            totals.update(
              currency,
              (value) => value + amount,
              ifAbsent: () => amount,
            );
          }

          for (final account in accounts) {
            if (DateTime.fromMillisecondsSinceEpoch(account.createdAt)
                .isBefore(nextDay)) {
              add(account.currencyCode, account.openingBalanceMinor);
            }
          }
          for (final row in ledger) {
            if (row.read<String>('month').compareTo(key) <= 0) {
              add(row.read<String>('currency'), row.read<int>('amount'));
            }
          }
          return WealthPoint(cutoff, totals);
        }(),
    ];
  });

  Future<Map<String, CurrencySummary>> load(
    DateTime now,
    int days, {
    DateTime? periodStart,
    DateTime? periodEnd,
  }) async {
    final planning = PlanningRepository(db);
    final end = DateTime(now.year, now.month, now.day + days);
    await planning.generate(end);
    final result = <String, CurrencySummary>{};
    CurrencySummary get(String c) => result.putIfAbsent(c, CurrencySummary.new);
    final start = PlanningRepository.day(
      periodStart ?? DateTime(now.year, now.month),
    );
    final anchor = periodStart ?? DateTime(now.year, now.month);
    final previous = PlanningRepository.day(
      DateTime(anchor.year, anchor.month - 1),
    );
    final today = PlanningRepository.day(periodEnd ?? now);
    final accounts = await LocalAccountRepository(db).list();
    for (final a in accounts) {
      final summary = get(a.currency);
      summary.balance += a.balance;
      summary.accountForecasts[a.id] = AccountForecast(
        a.id,
        a.name,
        a.currency,
        a.balance,
      );
    }
    final rows = await (db.select(
      db.transactions,
    )..where((t) => t.deletedAt.isNull())).get();
    final reportExpenses = <String, Transaction>{};
    for (final t in rows) {
      if (t.transactionDate.compareTo(previous) < 0 ||
          t.transactionDate.compareTo(today) > 0 ||
          !['income', 'expense', 'refund'].contains(t.type)) {
        continue;
      }
      final s = get(t.originalCurrencyCode);
      final current = t.transactionDate.compareTo(start) >= 0;
      final n = t.originalAmountMinor;
      if (t.type == 'income') {
        if (current) {
          s.income += n;
        } else {
          s.previousIncome += n;
        }
      }
      if (t.type == 'expense' || t.type == 'refund') {
        final signed = t.type == 'refund' ? -n : n;
        reportExpenses[t.id] = t;
        if (current) {
          s.expense += signed;
        } else {
          s.previousExpense += signed;
        }
      }
    }
    final names = {
      for (final c in await db.select(db.categories).get()) c.id: c.name,
    };
    for (final c in await db.select(db.transactionCategories).get()) {
      final t = reportExpenses[c.transactionId];
      if (t == null) {
        continue;
      }
      final s = get(t.originalCurrencyCode);
      final name = names[c.categoryId] ?? c.categoryId;
      final totals = t.transactionDate.compareTo(start) >= 0
          ? s.categories
          : s.previousCategories;
      totals.update(
        name,
        (n) => n + (t.type == 'refund' ? -c.amountMinor : c.amountMinor),
        ifAbsent: () => t.type == 'refund' ? -c.amountMinor : c.amountMinor,
      );
    }
    final rules = {
      for (final r in await db.select(db.recurringRules).get()) r.id: r,
    };
    final currencies = {for (final a in accounts) a.id: a.currency};
    for (final o in await db.select(db.recurringOccurrences).get()) {
      final r = rules[o.ruleId];
      if (r == null ||
          !r.active ||
          await planning.isSkipped(o.id) ||
          o.dueDate.compareTo(PlanningRepository.day(end)) > 0) {
        continue;
      }
      final currency = currencies[r.accountId];
      if (currency == null) {
        continue;
      }
      final remaining = o.amountMinor - await planning.paid(o.id);
      if (remaining <= 0) {
        continue;
      }
      final summary = get(currency);
      final income = r.type == 'income';
      final change = income ? remaining : -remaining;
      summary.recurringForecast.add(DatedChange(o.dueDate, change));
      summary.accountForecasts[r.accountId]!.add(o.dueDate, change);
      if (income) {
        summary.expectedIncome += remaining;
      } else {
        summary.expectedExpense += remaining;
      }
    }
    final goalNames = {
      for (final goal in await db.select(db.savingsGoals).get())
        goal.id: goal.name,
    };
    for (final a in await db.select(db.goalAllocations).get()) {
      final currency = currencies[a.accountId];
      if (currency != null) {
        final summary = get(currency);
        summary.reserved += a.amountMinor;
        summary.goalReservations.update(
          a.goalId,
          (amount) => amount + a.amountMinor,
          ifAbsent: () => a.amountMinor,
        );
        summary.goalNames[a.goalId] = goalNames[a.goalId] ?? a.goalId;
      }
    }
    return result;
  }
}
