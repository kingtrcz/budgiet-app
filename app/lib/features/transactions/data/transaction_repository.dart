import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import 'package:clock/clock.dart';

import '../../../infrastructure/database/app_database.dart';

class TransactionRepository {
  TransactionRepository(this.db);
  final AppDatabase db;
  Stream<List<Transaction>> watch() =>
      (db.select(db.transactions)
            ..where((t) => t.deletedAt.isNull())
            ..orderBy([
              (t) => OrderingTerm.desc(t.transactionDate),
              (t) => OrderingTerm.desc(t.createdAt),
            ]))
          .watch();
  Stream<List<Category>> watchCategories() => db.select(db.categories).watch();
  Future<void> addCategory(String name, String type, {String? parentId}) async {
    if (name.trim().isEmpty || !['income', 'expense'].contains(type)) {
      throw ArgumentError('Érvénytelen kategória.');
    }
    if (parentId != null) {
      final parent = await (db.select(
        db.categories,
      )..where((c) => c.id.equals(parentId))).getSingle();
      if (parent.parentId != null || parent.type != type) {
        throw StateError('Érvénytelen szülőkategória.');
      }
    }
    await db
        .into(db.categories)
        .insert(
          CategoriesCompanion.insert(
            id: const Uuid().v4(),
            name: name.trim(),
            type: type,
            parentId: Value(parentId),
          ),
        );
  }

  Future<void> save({
    String? id,
    required String type,
    required String accountId,
    String? targetId,
    int? targetAmount,
    String? categoryId,
    required int amount,
    required String description,
    required String date,
  }) => db.transaction(() async {
    if (amount <= 0 ||
        !['income', 'expense', 'transfer'].contains(type) ||
        description.trim().isEmpty) {
      throw ArgumentError('Érvénytelen tranzakció.');
    }
    final account = await (db.select(
      db.accounts,
    )..where((a) => a.id.equals(accountId))).getSingle();
    if (account.archivedAt != null) {
      throw StateError('Archivált számla.');
    }
    if (type == 'transfer') {
      if (targetId == null || targetId == accountId) {
        throw StateError('Válassz két külön számlát.');
      }
      final target = await (db.select(
        db.accounts,
      )..where((a) => a.id.equals(targetId))).getSingle();
      if (target.archivedAt != null) {
        throw StateError('Archivált célszámla.');
      }
      if (target.currencyCode != account.currencyCode) {
        if (targetAmount == null ||
            targetAmount <= 0 ||
            targetAmount > 9000000000000000) {
          throw StateError('Add meg a jóváírt devizaösszeget.');
        }
      } else if (targetAmount != null && targetAmount != amount) {
        throw StateError('Azonos pénznemnél az összegeknek egyezniük kell.');
      }
    } else {
      if (categoryId == null) {
        throw StateError('Válassz kategóriát.');
      }
      final category = await (db.select(
        db.categories,
      )..where((c) => c.id.equals(categoryId))).getSingle();
      if (category.type != type) {
        throw StateError('Nem megfelelő kategória.');
      }
    }
    final key = id ?? const Uuid().v4();
    final now = clock.now().millisecondsSinceEpoch;
    if (id == null) {
      await db
          .into(db.transactions)
          .insert(
            TransactionsCompanion.insert(
              id: key,
              type: type,
              description: description.trim(),
              transactionDate: date,
              originalAmountMinor: amount,
              originalCurrencyCode: account.currencyCode,
              createdAt: now,
              updatedAt: now,
            ),
          );
    } else {
      final old = await (db.select(
        db.transactions,
      )..where((t) => t.id.equals(key))).getSingle();
      if (old.deletedAt != null) {
        throw StateError('Törölt tranzakció.');
      }
      await (db.update(db.transactions)..where((t) => t.id.equals(key))).write(
        TransactionsCompanion(
          type: Value(type),
          description: Value(description.trim()),
          transactionDate: Value(date),
          originalAmountMinor: Value(amount),
          originalCurrencyCode: Value(account.currencyCode),
          updatedAt: Value(now),
        ),
      );
      await (db.delete(
        db.transactionEntries,
      )..where((e) => e.transactionId.equals(key))).go();
      await (db.delete(
        db.transactionCategories,
      )..where((e) => e.transactionId.equals(key))).go();
    }
    await db
        .into(db.transactionEntries)
        .insert(
          TransactionEntriesCompanion.insert(
            id: const Uuid().v4(),
            transactionId: key,
            accountId: accountId,
            amountMinor: type == 'income' ? amount : -amount,
          ),
        );
    if (type == 'transfer') {
      await db
          .into(db.transactionEntries)
          .insert(
            TransactionEntriesCompanion.insert(
              id: const Uuid().v4(),
              transactionId: key,
              accountId: targetId!,
              amountMinor: targetAmount ?? amount,
            ),
          );
    } else {
      await db
          .into(db.transactionCategories)
          .insert(
            TransactionCategoriesCompanion.insert(
              transactionId: key,
              categoryId: categoryId!,
              amountMinor: amount,
            ),
          );
    }
  });
  Future<void> setDeleted(String id, bool deleted) => db.transaction(() async {
    if (!deleted) {
      final rows = await db
          .customSelect(
            'SELECT a.id FROM accounts a JOIN transaction_entries e ON e.account_id=a.id WHERE e.transaction_id=? AND a.archived_at IS NOT NULL',
            variables: [Variable.withString(id)],
            readsFrom: {db.accounts, db.transactionEntries},
          )
          .get();
      if (rows.isNotEmpty) {
        throw StateError('Archivált számlához nem állítható vissza.');
      }
    }
    await (db.update(db.transactions)..where((t) => t.id.equals(id))).write(
      TransactionsCompanion(
        deletedAt: Value(deleted ? clock.now().millisecondsSinceEpoch : null),
      ),
    );
  });
}
