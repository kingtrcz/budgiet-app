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

  Future<void> renameCategory(String id, String name) async {
    final clean = name.trim();
    if (clean.isEmpty || clean.length > 100) {
      throw ArgumentError('Érvénytelen kategórianév.');
    }
    await (db.update(db.categories)..where((c) => c.id.equals(id))).write(
      CategoriesCompanion(name: Value(clean)),
    );
  }

  String _categoryRuleKey(String description, String type) =>
      'categoryRule:$type:${description.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ')}';

  Future<Category?> suggestedCategory(String description, String type) async {
    if (description.trim().isEmpty || !['income', 'expense'].contains(type)) {
      return null;
    }
    final setting =
        await (db.select(db.userSettings)..where(
              (row) => row.key.equals(_categoryRuleKey(description, type)),
            ))
            .getSingleOrNull();
    if (setting == null) {
      return null;
    }
    return (db.select(
          db.categories,
        )..where((row) => row.id.equals(setting.value) & row.type.equals(type)))
        .getSingleOrNull();
  }

  Future<void> saveCategoryRule(
    String description,
    String type,
    String categoryId,
  ) async {
    if (description.trim().isEmpty || !['income', 'expense'].contains(type)) {
      throw ArgumentError('Érvénytelen kategorizálási szabály.');
    }
    final category =
        await (db.select(db.categories)..where(
              (row) => row.id.equals(categoryId) & row.type.equals(type),
            ))
            .getSingleOrNull();
    if (category == null) {
      throw StateError('A kategória már nem választható.');
    }
    await db
        .into(db.userSettings)
        .insert(
          UserSettingsCompanion.insert(
            key: _categoryRuleKey(description, type),
            value: categoryId,
          ),
          mode: InsertMode.insertOrReplace,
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
    final parsedDate = DateTime.tryParse(date);
    if (parsedDate == null ||
        date.length != 10 ||
        parsedDate.toIso8601String().substring(0, 10) != date) {
      throw ArgumentError('Érvénytelen dátum.');
    }
    final correction = type == 'adjustment';
    if ((correction ? amount == 0 : amount <= 0) ||
        amount > 9000000000000000 ||
        amount < -9000000000000000 ||
        (correction &&
            (id != null ||
                categoryId != null ||
                splits != null ||
                targetId != null ||
                targetAmount != null)) ||
        (type != 'refund' && refundOf != null) ||
        ![
          'income',
          'expense',
          'transfer',
          'refund',
          'adjustment',
        ].contains(type) ||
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
      final remaining = await _refundCapacity(refundOf);
      final total = remaining.values.fold<int>(0, (sum, value) => sum + value);
      if (amount > total || remaining.values.any((value) => value < 0)) {
        throw StateError('A visszatérítés meghaladja a fennmaradó kiadást.');
      }
      final denominator = BigInt.from(total);
      final parts = [
        for (final entry in remaining.entries)
          if (entry.value > 0)
            (
              category: entry.key,
              product: BigInt.from(entry.value) * BigInt.from(amount),
            ),
      ];
      parts.sort((a, b) {
        final remainder = (b.product % denominator).compareTo(
          a.product % denominator,
        );
        return remainder == 0 ? a.category.compareTo(b.category) : remainder;
      });
      allocations = {
        for (final part in parts)
          part.category: (part.product ~/ denominator).toInt(),
      };
      final roundingUnits =
          amount - allocations.values.fold<int>(0, (sum, value) => sum + value);
      for (final part in parts.take(roundingUnits)) {
        allocations[part.category] = allocations[part.category]! + 1;
      }
      allocations.removeWhere((_, value) => value == 0);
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
    } else if (!correction) {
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
            amountMinor: ['income', 'refund', 'adjustment'].contains(type)
                ? amount
                : -amount,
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
  Future<Map<String, int>> _refundCapacity(String originalId) async {
    final rows = await db
        .customSelect(
          """
      SELECT original.category_id,
             original.amount_minor - COALESCE((
               SELECT SUM(refund_category.amount_minor)
               FROM transaction_categories refund_category
               JOIN transactions refund ON refund.id = refund_category.transaction_id
               WHERE refund.refund_of = original.transaction_id
                 AND refund.deleted_at IS NULL
                 AND refund_category.category_id = original.category_id
             ), 0) AS remaining
      FROM transaction_categories original
      WHERE original.transaction_id = ?
      """,
          variables: [Variable.withString(originalId)],
          readsFrom: {db.transactions, db.transactionCategories},
        )
        .get();
    return {
      for (final row in rows)
        row.read<String>('category_id'): row.read<int>('remaining'),
    };
  }

  Future<void> ensureEditable(Transaction t) async {
    if (t.type == 'adjustment') {
      throw StateError('A rögzített egyenlegkorrekció nem szerkeszthető.');
    }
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
    if ((old.deletedAt != null) == deleted) return;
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
      final remaining = await _refundCapacity(original.id);
      final categories = await (db.select(
        db.transactionCategories,
      )..where((row) => row.transactionId.equals(id))).get();
      if (original.deletedAt != null ||
          categories.isEmpty ||
          categories.any(
            (row) => row.amountMinor > (remaining[row.categoryId] ?? 0),
          )) {
        throw StateError('A visszatérítés nem állítható vissza.');
      }
    }
    if (!deleted) {
      final payments = await (db.select(
        db.recurringPayments,
      )..where((p) => p.transactionId.equals(id))).get();
      for (final payment in payments) {
        final occurrence = await (db.select(
          db.recurringOccurrences,
        )..where((o) => o.id.equals(payment.occurrenceId))).getSingle();
        final total = await db
            .customSelect(
              'SELECT COALESCE(SUM(t.original_amount_minor),0) AS total FROM recurring_payments p JOIN transactions t ON t.id=p.transaction_id WHERE p.occurrence_id=? AND t.deleted_at IS NULL',
              variables: [Variable.withString(occurrence.id)],
            )
            .getSingle();
        if (total.read<int>('total') + old.originalAmountMinor >
            occurrence.amountMinor) {
          throw StateError('A visszaállítás túlfizetést okozna.');
        }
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
