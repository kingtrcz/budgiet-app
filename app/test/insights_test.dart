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
  test('Selected goal reservations count toward the reserve once', () {
    final summary = CurrencySummary()
      ..goalReservations.addAll({'travel': 30000, 'home': 10000});
    expect(summary.protectedAmount(20000, {'travel'}), 30000);
    expect(summary.protectedAmount(50000, {'travel', 'home'}), 50000);
    expect(summary.protectedAmount(20000, {}), 20000);
  });

  test('Forecast reserves persist independently by currency', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await OfflineTools(db).saveForecastReserve('HUF', 20000);
    await OfflineTools(db).saveForecastReserve('EUR', 3000);
    await OfflineTools(db).saveForecastReserve('HUF', 25000);
    expect(await OfflineTools(db).watchForecastReserves().first, {
      'HUF': 25000,
      'EUR': 3000,
    });
  });

  test('Reserve reduces spending room and can delay a purchase', () {
    final result = ForecastComparison(
      start: DateTime(2026, 12, 1),
      days: 30,
      summary: CurrencySummary()
        ..balance = 80000
        ..expectedExpense = 55000
        ..expectedIncome = 220000
        ..recurringForecast.addAll(const [
          DatedChange('2026-12-03', -55000),
          DatedChange('2026-12-05', 220000),
        ]),
      events: const [],
    );

    expect(
      result.maxAdditionalExpense(DateTime(2026, 12, 1), reserve: 20000),
      5000,
    );
    expect(
      result.maxAdditionalExpense(DateTime(2026, 12, 1), reserve: 30000),
      0,
    );
    expect(result.earliestAffordableDate(15000), '2026-12-01');
    expect(result.earliestAffordableDate(15000, reserve: 20000), '2026-12-05');
    expect(result.earliestAffordableDate(5000, reserve: 20000), '2026-12-01');
    expect(result.earliestAffordableDate(1000, reserve: 30000), isNull);
  });

  test(
    'Spending limit uses the lowest balance from the selected date onward',
    () {
      final summary = CurrencySummary()
        ..balance = 80000
        ..expectedExpense = 55000
        ..expectedIncome = 220000
        ..recurringForecast.addAll(const [
          DatedChange('2026-12-03', -55000),
          DatedChange('2026-12-05', 220000),
        ]);
      final result = ForecastComparison(
        start: DateTime(2026, 12, 1),
        days: 30,
        summary: summary,
        events: const [DatedChange('2026-12-10', -15000)],
      );
      expect(result.maxAdditionalExpense(DateTime(2026, 12, 3)), 25000);
      expect(result.maxAdditionalExpense(DateTime(2026, 12, 4)), 25000);
      expect(result.maxAdditionalExpense(DateTime(2026, 12, 5)), 230000);
      expect(result.maxAdditionalExpense(DateTime(2026, 12, 31)), 230000);
      expect(result.maxAdditionalExpense(DateTime(2026, 11, 30)), isNull);
      expect(result.maxAdditionalExpense(DateTime(2027, 1, 1)), isNull);

      final deficit = ForecastComparison(
        start: DateTime(2026, 12, 1),
        days: 30,
        summary: summary,
        events: const [DatedChange('2026-12-03', -26000)],
      );
      expect(deficit.maxAdditionalExpense(DateTime(2026, 12, 1)), 0);
      expect(deficit.maxAdditionalExpense(DateTime(2026, 12, 5)), 219000);
    },
  );

  test('Purchase timing accounts for future bills and existing shortfalls', () {
    final summary = CurrencySummary()
      ..balance = 80000
      ..recurringForecast.addAll(const [
        DatedChange('2026-12-03', -55000),
        DatedChange('2026-12-05', 220000),
      ]);
    ForecastComparison forecast(List<DatedChange> events) => ForecastComparison(
      start: DateTime(2026, 12, 1),
      days: 30,
      summary: summary,
      events: events,
    );
    expect(forecast([]).earliestAffordableDate(25000), '2026-12-01');
    expect(forecast([]).earliestAffordableDate(30000), '2026-12-05');
    expect(forecast([]).earliestAffordableDate(250000), isNull);
    expect(
      forecast([const DatedChange('2026-12-03', -26000)])
          .earliestAffordableDate(1000),
      isNull,
    );
  });

  test('Timeline catches temporary shortfalls and nets same-day events', () {
    final summary = CurrencySummary()
      ..balance = 80000
      ..expectedExpense = 95000
      ..expectedIncome = 220000
      ..recurringForecast.addAll(const [
        DatedChange('2026-12-03', -95000),
        DatedChange('2026-12-05', 220000),
      ]);
    final result = ForecastComparison(
      start: DateTime(2026, 12, 1),
      days: 30,
      summary: summary,
      events: const [
        DatedChange('2026-12-03', -5000),
        DatedChange('2026-12-03', 5000),
      ],
    );
    expect(result.firstShortfall?.date, '2026-12-03');
    expect(result.lowest.simulated, -15000);
    expect(result.daysBelow(0), 2);
    expect(result.daysBelow(80000), 2);
    expect(result.timeline.last.simulated, result.simulated);
    expect(result.simulated, 205000);
  });

  test('Forecast comparison includes both boundary days and leaves the baseline intact', () {
    final summary = CurrencySummary()
      ..balance = 10000
      ..expectedExpense = 2000;
    final comparison = ForecastComparison(
      start: DateTime(2026, 11, 29, 15),
      days: 30,
      summary: summary,
      events: const [
        DatedChange('2026-11-28', -99999),
        DatedChange('2026-11-29', -10000),
        DatedChange('2026-12-29', 1000),
        DatedChange('2026-12-30', 99999),
      ],
    );
    expect(comparison.end, DateTime(2026, 12, 29));
    expect(comparison.baseline, 8000);
    expect(comparison.simulated, -1000);
    expect(comparison.difference, -9000);
    expect(comparison.includedEvents, 2);
    expect(summary.forecast, 8000);
  });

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

    final occurrence = (await db.select(db.recurringOccurrences).get()).single;
    await p.pay(occurrence.id, 1000, DateTime(2026, 11, 15));
    final updated = (await InsightsRepository(db)
        .load(DateTime(2026, 11, 15), 30))['HUF']!;
    expect(updated.balance, 7000);
    expect(updated.recurringForecast.single.amount, -2000);
    expect(updated.recurringForecast.single.date, '2026-11-30');
    expect(updated.forecast, 5000);
  });
}
