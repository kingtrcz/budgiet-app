import 'dart:convert';

import '../../../core/money/money.dart';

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
    Map<String, int>? splits,
    String? refundOf,
    required int amount,
    required String description,
    required String date,
  }) => db.transaction(() async {
    if (amount <= 0 ||
        amount > 9000000000000000 ||
        (type != 'refund' && refundOf != null) ||
        !['income', 'expense', 'transfer', 'refund'].contains(type) ||
        description.trim().isEmpty) {
      throw ArgumentError('Érvénytelen tranzakció.');
    }
    final account = await (db.select(
      db.accounts,
    )..where((a) => a.id.equals(accountId))).getSingle();
    if (account.archivedAt != null) {
      throw StateError('Archivált számla.');
    }
    String? rate;
    var allocations =
        splits ?? (categoryId == null ? <String, int>{} : {categoryId: amount});
    if (type == 'refund') {
      if (id != null || refundOf == null) {
        throw StateError('A visszatérítés csak újként rögzíthető.');
      }
      final original = await (db.select(
        db.transactions,
      )..where((t) => t.id.equals(refundOf))).getSingle();
      if (original.type != 'expense' ||
          original.deletedAt != null ||
          original.originalCurrencyCode != account.currencyCode) {
        throw StateError('Érvénytelen eredeti kiadás.');
      }
      final entries = await (db.select(
        db.transactionEntries,
      )..where((e) => e.transactionId.equals(refundOf))).get();
      if (!entries.any((e) => e.accountId == accountId)) {
        throw StateError('Az eredeti számlát válaszd.');
      }
      final refunds =
          await (db.select(db.transactions)..where(
                (t) => t.refundOf.equals(refundOf) & t.deletedAt.isNull(),
              ))
              .get();
      if (refunds.fold<int>(0, (sum, t) => sum + t.originalAmountMinor) +
              amount >
          original.originalAmountMinor) {
        throw StateError('A visszatérítés meghaladja a kiadást.');
      }
      final originalCats = await (db.select(
        db.transactionCategories,
      )..where((c) => c.transactionId.equals(refundOf))).get();
      if (originalCats.length != 1) {
        throw StateError(
          'Felosztott kiadás visszatérítése még nem támogatott.',
        );
      }
      allocations = {originalCats.single.categoryId: amount};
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
        final numerator =
            BigInt.from(targetAmount) *
            BigInt.from(10).pow(Money.currencies[account.currencyCode]! + 12);
        final denominator =
            BigInt.from(amount) *
            BigInt.from(10).pow(Money.currencies[target.currencyCode]!);
        final raw = ((numerator + denominator ~/ BigInt.from(2)) ~/ denominator)
            .toString()
            .padLeft(13, '0');
        rate =
            '${raw.substring(0, raw.length - 12)}.${raw.substring(raw.length - 12)}';
      } else if (targetAmount != null && targetAmount != amount) {
        throw StateError('Azonos pénznemnél az összegeknek egyezniük kell.');
      }
    } else {
      if (allocations.isEmpty ||
          allocations.values.any((v) => v <= 0) ||
          allocations.values.fold<int>(0, (a, b) => a + b) != amount) {
        throw StateError(
          'A kategóriaösszegek összege egyezzen a tranzakcióval.',
        );
      }
      for (final categoryKey in allocations.keys) {
        final category = await (db.select(
          db.categories,
        )..where((c) => c.id.equals(categoryKey))).getSingle();
        if (category.type != (type == 'refund' ? 'expense' : type)) {
          throw StateError('Nem megfelelő kategória.');
        }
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
              exchangeRate: Value(rate),
              refundOf: Value(refundOf),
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
      final payments = await (db.select(
        db.recurringPayments,
      )..where((p) => p.transactionId.equals(key))).get();
      if (payments.isNotEmpty) {
        throw StateError('Rendszeres teljesítés nem szerkeszthető.');
      }
      await ensureEditable(old);
      await snapshot(old);
      await (db.update(db.transactions)..where((t) => t.id.equals(key))).write(
        TransactionsCompanion(
          type: Value(type),
          description: Value(description.trim()),
          transactionDate: Value(date),
          originalAmountMinor: Value(amount),
          originalCurrencyCode: Value(account.currencyCode),
          exchangeRate: Value(rate),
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
            amountMinor: ['income', 'refund'].contains(type) ? amount : -amount,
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
      for (final allocation in allocations.entries) {
        await db
            .into(db.transactionCategories)
            .insert(
              TransactionCategoriesCompanion.insert(
                transactionId: key,
                categoryId: allocation.key,
                amountMinor: allocation.value,
              ),
            );
      }
    }
  });
  Future<void> ensureEditable(Transaction t) async {
    final linked = await (db.select(
      db.transactions,
    )..where((r) => r.refundOf.equals(t.id))).get();
    if (t.type == 'refund' || linked.isNotEmpty) {
      throw StateError(
        'Visszatérítéshez kapcsolódó tranzakció nem szerkeszthető.',
      );
    }
  }

  Future<void> snapshot(Transaction t) async {
    final entries = await (db.select(
      db.transactionEntries,
    )..where((e) => e.transactionId.equals(t.id))).get();
    final cats = await (db.select(
      db.transactionCategories,
    )..where((e) => e.transactionId.equals(t.id))).get();
    await db
        .into(db.transactionRevisions)
        .insert(
          TransactionRevisionsCompanion.insert(
            id: const Uuid().v4(),
            transactionId: t.id,
            snapshot: jsonEncode({
              'transaction': t.toJson(),
              'entries': entries.map((e) => e.toJson()).toList(),
              'categories': cats.map((e) => e.toJson()).toList(),
            }),
            createdAt: clock.now().millisecondsSinceEpoch,
          ),
        );
  }

  Future<void> setDeleted(String id, bool deleted) => db.transaction(() async {
    final old = await (db.select(
      db.transactions,
    )..where((t) => t.id.equals(id))).getSingle();
    if (deleted) {
      final linked = await (db.select(
        db.transactions,
      )..where((t) => t.refundOf.equals(id) & t.deletedAt.isNull())).get();
      if (linked.isNotEmpty) {
        throw StateError('Előbb töröld a kapcsolódó visszatérítéseket.');
      }
    } else if (old.refundOf != null) {
      final original = await (db.select(
        db.transactions,
      )..where((t) => t.id.equals(old.refundOf!))).getSingle();
      final linked =
          await (db.select(db.transactions)..where(
                (t) =>
                    t.refundOf.equals(original.id) &
                    t.deletedAt.isNull() &
                    t.id.equals(id).not(),
              ))
              .get();
      if (original.deletedAt != null ||
          linked.fold<int>(0, (sum, t) => sum + t.originalAmountMinor) +
                  old.originalAmountMinor >
              original.originalAmountMinor) {
        throw StateError('A visszatérítés nem állítható vissza.');
      }
    }
    await snapshot(old);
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
