import 'package:drift/drift.dart';
import 'package:clock/clock.dart';

import '../../../core/money/money.dart';
import '../../../infrastructure/database/app_database.dart';
import '../domain/account.dart';

class LocalAccountRepository implements AccountRepository {
  LocalAccountRepository(this.db);
  final AppDatabase db;
  Selectable<QueryRow> _balances() => db.customSelect(
    'SELECT a.*, a.opening_balance_minor + COALESCE((SELECT SUM(e.amount_minor) FROM transaction_entries e JOIN transactions t ON t.id=e.transaction_id WHERE e.account_id=a.id AND t.deleted_at IS NULL),0) AS balance FROM accounts a WHERE a.archived_at IS NULL ORDER BY a.name',
    readsFrom: {db.accounts, db.transactions, db.transactionEntries},
  );

  @override
  Stream<List<FinancialAccount>> watch() => _balances().watch().map(_decode);

  Future<List<FinancialAccount>> list() async =>
      _decode(await _balances().get());

  List<FinancialAccount> _decode(List<QueryRow> rows) => rows
      .map(
        (r) => FinancialAccount(
          id: r.read<String>('id'),
          name: r.read<String>('name'),
          type: r.read<String>('type'),
          currency: r.read<String>('currency_code'),
          balance: r.read<int>('balance'),
          creditLimit: r.readNullable<int>('credit_limit_minor'),
        ),
      )
      .toList();
  @override
  Future<void> save(FinancialAccount a) async {
    if (a.name.trim().isEmpty ||
        a.name.trim().length > 100 ||
        !accountTypes.containsKey(a.type) ||
        !Money.currencies.containsKey(a.currency) ||
        (a.type == 'credit' &&
            (a.creditLimit == null || a.creditLimit! <= 0)) ||
        (a.type != 'credit' && a.creditLimit != null)) {
      throw ArgumentError('Érvénytelen számlaadatok.');
    }
    await db.transaction(() async {
      final old = await (db.select(
        db.accounts,
      )..where((t) => t.id.equals(a.id))).getSingleOrNull();
      final now = clock.now().millisecondsSinceEpoch;
      if (old == null) {
        await db
            .into(db.accounts)
            .insert(
              AccountsCompanion.insert(
                id: a.id,
                name: a.name.trim(),
                type: a.type,
                currencyCode: a.currency,
                openingBalanceMinor: a.balance,
                creditLimitMinor: Value(a.creditLimit),
                createdAt: now,
                updatedAt: now,
              ),
            );
      } else {
        if (old.archivedAt != null ||
            old.currencyCode != a.currency ||
            old.type != a.type) {
          throw StateError('A számla alapadatai nem módosíthatók.');
        }
        await (db.update(db.accounts)..where((t) => t.id.equals(a.id))).write(
          AccountsCompanion(
            name: Value(a.name.trim()),
            creditLimitMinor: Value(a.creditLimit),
            updatedAt: Value(now),
          ),
        );
      }
    });
  }

  Future<void> reactivate(String id) async {
    await (db.update(db.accounts)..where((a) => a.id.equals(id))).write(
      AccountsCompanion(
        archivedAt: const Value(null),
        updatedAt: Value(clock.now().millisecondsSinceEpoch),
      ),
    );
  }

  @override
  Future<void> archive(String id) => db.transaction(() async {
    final row = await (db.select(
      db.accounts,
    )..where((t) => t.id.equals(id))).getSingle();
    final balance = await db
        .customSelect(
          'SELECT ? + COALESCE(SUM(e.amount_minor),0) AS balance FROM transaction_entries e JOIN transactions t ON t.id=e.transaction_id WHERE e.account_id=? AND t.deleted_at IS NULL',
          variables: [
            Variable.withInt(row.openingBalanceMinor),
            Variable.withString(id),
          ],
          readsFrom: {db.transactionEntries, db.transactions},
        )
        .getSingle();
    if (balance.read<int>('balance') != 0) {
      throw StateError('Csak nulla egyenlegű számla archiválható.');
    }
    final rules = await (db.select(
      db.recurringRules,
    )..where((r) => r.accountId.equals(id) & r.active.equals(true))).get();
    final allocations = await (db.select(
      db.goalAllocations,
    )..where((a) => a.accountId.equals(id))).get();
    if (rules.isNotEmpty ||
        allocations.fold<int>(0, (sum, a) => sum + a.amountMinor) != 0) {
      throw StateError('Aktív tervezési kapcsolat miatt nem archiválható.');
    }
    final now = clock.now().millisecondsSinceEpoch;
    await (db.update(db.accounts)..where((t) => t.id.equals(id))).write(
      AccountsCompanion(archivedAt: Value(now), updatedAt: Value(now)),
    );
  });
}
