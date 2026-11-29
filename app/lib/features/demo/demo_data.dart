import '../../infrastructure/database/app_database.dart';
import '../accounts/data/account_repository.dart';
import '../accounts/domain/account.dart';
import '../analytics/data/offline_tools.dart';
import '../planning/data/planning_repository.dart';
import '../transactions/data/transaction_repository.dart';

const demoScenarioName = 'Monitorvásárlás';

Future<void> seedDemoData(AppDatabase db, DateTime now) =>
    db.transaction(() async {
      DateTime date(int offset) =>
          DateTime(now.year, now.month, now.day + offset);
      final accounts = LocalAccountRepository(db);
      final planning = PlanningRepository(db);
      final offline = OfflineTools(db);

      await accounts.save(
        const FinancialAccount(
          id: 'demo-huf',
          name: 'Mindennapi számla',
          type: 'bank',
          currency: 'HUF',
          balance: 8600000,
        ),
      );
      await accounts.save(
        const FinancialAccount(
          id: 'demo-eur',
          name: 'Utazási számla',
          type: 'bank',
          currency: 'EUR',
          balance: 25000,
        ),
      );
      await offline.saveRate('EUR', 'HUF', '400');
      await TransactionRepository(db).save(
        type: 'expense',
        accountId: 'demo-huf',
        categoryId: 'food',
        amount: 600000,
        description: 'Élelmiszer-vásárlás',
        date: PlanningRepository.day(date(0)),
      );
      await planning.addRule(
        'Lakbér',
        'demo-huf',
        'housing',
        'expense',
        5500000,
        date(4),
        'monthly',
      );
      await planning.addRule(
        'Fizetés',
        'demo-huf',
        'salary',
        'income',
        22000000,
        date(8),
        'monthly',
      );
      final monthStart = DateTime(now.year, now.month);
      await planning.addBudget(
        'Élelmiszerkeret',
        'food',
        'HUF',
        6500000,
        monthStart,
        DateTime(now.year, now.month + 1, 0),
      );
      await planning.addGoal('Utazás', 'EUR', 50000, date(120));
      final goal = (await db.select(db.savingsGoals).get()).single;
      await planning.allocate(goal.id, 'demo-eur', 15000);
      await offline.saveScenario(demoScenarioName, 'HUF', [
        DatedChange(PlanningRepository.day(date(2)), -3000000),
      ]);
      await offline.saveScenario('Monitor fizetés után', 'HUF', [
        DatedChange(PlanningRepository.day(date(8)), -3000000),
      ]);
    });
