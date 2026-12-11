import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../core/money/money.dart';
part 'app_database.g.dart';

class Currencies extends Table {
  TextColumn get code => text()();
  TextColumn get name => text()();
  TextColumn get symbol => text()();
  IntColumn get minorUnits => integer()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  @override
  Set<Column> get primaryKey => {code};
}

class Accounts extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  TextColumn get type => text()();
  TextColumn get currencyCode => text().references(Currencies, #code)();
  IntColumn get openingBalanceMinor => integer()();
  IntColumn get creditLimitMinor => integer().nullable()();
  TextColumn get color => text().nullable()();
  TextColumn get icon => text().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get archivedAt => integer().nullable()();
  @override
  Set<Column> get primaryKey => {id};
}

class Categories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get type => text()();
  TextColumn get parentId => text().nullable().references(Categories, #id)();
  @override
  Set<Column> get primaryKey => {id};
}

class Transactions extends Table {
  TextColumn get id => text()();
  TextColumn get type => text()();
  TextColumn get description => text()();
  TextColumn get transactionDate => text()();
  IntColumn get originalAmountMinor => integer()();
  TextColumn get originalCurrencyCode => text().references(Currencies, #code)();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  TextColumn get exchangeRate => text().nullable()();
  TextColumn get refundOf => text().nullable().references(Transactions, #id)();
  IntColumn get deletedAt => integer().nullable()();
  @override
  Set<Column> get primaryKey => {id};
}

class TransactionEntries extends Table {
  TextColumn get id => text()();
  TextColumn get transactionId => text().references(Transactions, #id)();
  TextColumn get accountId => text().references(Accounts, #id)();
  IntColumn get amountMinor => integer()();
  @override
  Set<Column> get primaryKey => {id};
}

class TransactionCategories extends Table {
  TextColumn get transactionId => text().references(Transactions, #id)();
  TextColumn get categoryId => text().references(Categories, #id)();
  IntColumn get amountMinor => integer()();
  @override
  Set<Column> get primaryKey => {transactionId, categoryId};
}

class TransactionRevisions extends Table {
  TextColumn get id => text()();
  TextColumn get transactionId => text().references(Transactions, #id)();
  TextColumn get snapshot => text()();
  IntColumn get createdAt => integer()();
  @override
  Set<Column> get primaryKey => {id};
}

class RecurringRules extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get accountId => text().references(Accounts, #id)();
  TextColumn get categoryId => text().references(Categories, #id)();
  TextColumn get type => text()();
  IntColumn get amountMinor => integer()();
  TextColumn get startDate => text()();
  TextColumn get frequency => text()();
  BoolColumn get active => boolean()();
  @override
  Set<Column> get primaryKey => {id};
}

class RecurringOccurrences extends Table {
  TextColumn get id => text()();
  TextColumn get ruleId => text().references(RecurringRules, #id)();
  TextColumn get dueDate => text()();
  IntColumn get amountMinor => integer()();
  @override
  Set<Column> get primaryKey => {id};
}

class RecurringPayments extends Table {
  TextColumn get id => text()();
  TextColumn get occurrenceId => text().references(RecurringOccurrences, #id)();
  TextColumn get transactionId => text().references(Transactions, #id)();
  IntColumn get amountMinor => integer()();
  @override
  Set<Column> get primaryKey => {id};
}

class Budgets extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get categoryId => text().references(Categories, #id)();
  TextColumn get currencyCode => text()();
  IntColumn get amountMinor => integer()();
  TextColumn get startDate => text()();
  TextColumn get endDate => text()();
  @override
  Set<Column> get primaryKey => {id};
}

class SavingsGoals extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get currencyCode => text()();
  IntColumn get targetMinor => integer()();
  TextColumn get deadline => text()();
  @override
  Set<Column> get primaryKey => {id};
}

class GoalAllocations extends Table {
  TextColumn get id => text()();
  TextColumn get goalId => text().references(SavingsGoals, #id)();
  TextColumn get accountId => text().references(Accounts, #id)();
  IntColumn get amountMinor => integer()();
  @override
  Set<Column> get primaryKey => {id};
}

class UserSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  @override
  Set<Column> get primaryKey => {key};
}

class BudgetCategories extends Table {
  TextColumn get budgetId => text().references(Budgets, #id)();
  TextColumn get categoryId => text().references(Categories, #id)();
  @override
  Set<Column> get primaryKey => {budgetId, categoryId};
}

class BudgetOptions extends Table {
  TextColumn get budgetId => text().references(Budgets, #id)();
  IntColumn get threshold => integer()();
  BoolColumn get autoRenew => boolean()();
  @override
  Set<Column> get primaryKey => {budgetId};
}

class ManualRates extends Table {
  TextColumn get source => text()();
  TextColumn get target => text()();
  TextColumn get rate => text()();
  TextColumn get recordedAt => text()();
  @override
  Set<Column> get primaryKey => {source, target};
}

class SimulationScenarios extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get currency => text()();
  @override
  Set<Column> get primaryKey => {id};
}

class SimulationEvents extends Table {
  TextColumn get id => text()();
  TextColumn get scenarioId => text().references(SimulationScenarios, #id)();
  TextColumn get eventDate => text()();
  IntColumn get amountMinor => integer()();
  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(
  tables: [
    Currencies,
    Accounts,
    Categories,
    Transactions,
    TransactionEntries,
    TransactionCategories,
    TransactionRevisions,
    RecurringRules,
    RecurringOccurrences,
    RecurringPayments,
    Budgets,
    SavingsGoals,
    GoalAllocations,
    UserSettings,
    BudgetCategories,
    BudgetOptions,
    ManualRates,
    SimulationScenarios,
    SimulationEvents,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'budgiet_dev_only'));
  AppDatabase.forUser(String uid)
    : super(driftDatabase(name: 'budgiet_user_${Uri.encodeComponent(uid)}'));
  AppDatabase.forTesting(super.executor);
  static const defaultCategories = <String, ({String name, String type})>{
    'salary': (name: 'Fizetés', type: 'income'),
    'other_income': (name: 'Egyéb bevétel', type: 'income'),
    'food': (name: 'Élelmiszer', type: 'expense'),
    'housing': (name: 'Lakhatás', type: 'expense'),
    'transport': (name: 'Közlekedés', type: 'expense'),
    'other_expense': (name: 'Egyéb kiadás', type: 'expense'),
  };

  Future<void> seedCategories() async {
    for (final entry in defaultCategories.entries) {
      await into(categories).insert(
        CategoriesCompanion.insert(
          id: entry.key,
          name: entry.value.name,
          type: entry.value.type,
        ),
      );
    }
  }

  @override
  int get schemaVersion => 7;
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      for (final c in Money.currencies.entries) {
        await into(currencies).insert(
          CurrenciesCompanion.insert(
            code: c.key,
            name: c.key,
            symbol: c.key,
            minorUnits: c.value,
          ),
        );
      }
      await seedCategories();
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await transaction(() async {
          await m.createTable(categories);
          await m.createTable(transactions);
          await m.createTable(transactionEntries);
          await m.createTable(transactionCategories);
          await seedCategories();
        });
      }
      if (from < 3) {
        await transaction(() async {
          if (from >= 2) {
            await m.addColumn(transactions, transactions.exchangeRate);
            await m.addColumn(transactions, transactions.refundOf);
          }
          await m.createTable(transactionRevisions);
        });
      }
      if (from < 4) {
        await transaction(() async {
          await m.createTable(recurringRules);
          await m.createTable(recurringOccurrences);
          await m.createTable(recurringPayments);
          await m.createTable(budgets);
          await m.createTable(savingsGoals);
          await m.createTable(goalAllocations);
        });
      }
      if (from < 5) {
        await m.createTable(userSettings);
      }
      if (from < 6) {
        await m.createTable(budgetCategories);
        await m.createTable(budgetOptions);
      }
      if (from < 7) {
        await m.createTable(manualRates);
        await m.createTable(simulationScenarios);
        await m.createTable(simulationEvents);
      }
    },
    beforeOpen: (_) async => customStatement('PRAGMA foreign_keys = ON'),
  );
}
