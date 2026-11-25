import 'package:drift/drift.dart';
import 'package:clock/clock.dart';

import '../../../core/money/money.dart';
import '../../../infrastructure/database/app_database.dart';
import '../domain/account.dart';

class LocalAccountRepository implements AccountRepository {
  LocalAccountRepository(this.db);
  final AppDatabase db;
  @override
  Stream<List<FinancialAccount>> watch() =>
      (db.select(db.accounts)
            ..where((t) => t.archivedAt.isNull())
            ..orderBy([(t) => OrderingTerm.asc(t.name)]))
          .watch()
          .map(
            (rows) => rows
                .map(
                  (r) => FinancialAccount(
                    id: r.id,
                    name: r.name,
                    type: r.type,
                    currency: r.currencyCode,
                    balance: r.openingBalanceMinor,
                    creditLimit: r.creditLimitMinor,
                  ),
                )
                .toList(),
          );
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
            old.type != a.type ||
            old.openingBalanceMinor != a.balance) {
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

  @override
  Future<void> archive(String id) => db.transaction(() async {
    final row = await (db.select(
      db.accounts,
    )..where((t) => t.id.equals(id))).getSingle();
    if (row.openingBalanceMinor != 0) {
      throw StateError('Csak nulla egyenlegű számla archiválható.');
    }
    final now = clock.now().millisecondsSinceEpoch;
    await (db.update(db.accounts)..where((t) => t.id.equals(id))).write(
      AccountsCompanion(archivedAt: Value(now), updatedAt: Value(now)),
    );
  });
}
