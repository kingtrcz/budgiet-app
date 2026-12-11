import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:drift/drift.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';

import '../../features/reminders/reminder_schedule.dart'
    show deviceRemindersKey;
import 'app_database.dart';
import 'goal_exchange.dart';
import 'manual_exchange_rates.dart';
import 'reference_exchange_rates.dart' show referenceCacheKey;
import 'sync_decision.dart';

class SyncBackup {
  const SyncBackup(this.id, {required this.cloud, this.createdAt});

  final String id;
  final bool cloud;
  final DateTime? createdAt;
}

class SyncBackupList {
  const SyncBackupList(this.items, {required this.cloudAvailable});

  final List<SyncBackup> items;
  final bool cloudAvailable;
}

// A complete, atomic snapshot. Concurrent divergent changes are never merged
// implicitly: both copies remain intact until the conflict is resolved.
class CloudSync {
  CloudSync(this.db, this.uid);
  final AppDatabase db;
  final String uid;
  static const backupKey = '__cloud_sync_conflict_backup_v1';
  static const backupPrefix = '__cloud_sync_backup_v2:';
  static const restorePendingKey = '__cloud_sync_restore_pending_v1';
  static const baselineKey = '__cloud_sync_baseline_v1';
  static const tables = <String>[
    'currencies',
    'accounts',
    'categories',
    'transactions',
    'transaction_entries',
    'transaction_categories',
    'transaction_revisions',
    'recurring_rules',
    'recurring_occurrences',
    'recurring_payments',
    'budgets',
    'savings_goals',
    'goal_allocations',
    'user_settings',
    'budget_categories',
    'budget_options',
    'manual_rates',
    'simulation_scenarios',
    'simulation_events',
  ];
  final status = StreamController<String>.broadcast();
  String message = 'Szinkronizációra vár';
  Timer? timer;
  bool stopped = false;
  Future<void>? pending;

  void report(String value) {
    message = value;
    if (!stopped) status.add(value);
  }

  void start() {
    unawaited(sync());
    timer = Timer.periodic(
      const Duration(minutes: 2),
      (_) => unawaited(sync()),
    );
  }

  Future<void> stop() async {
    stopped = true;
    timer?.cancel();
    await pending;
    await status.close();
  }

  Future<void> sync() {
    if (stopped) return Future.value();
    return pending ??= _run().whenComplete(() {
      pending = null;
    });
  }

  Future<String> snapshot() async {
    final result = <String, Object>{};
    for (final table in tables) {
      final rows = await db.customSelect('SELECT * FROM "$table"').get();
      final encoded =
          rows
              .where(
                (r) =>
                    table != 'user_settings' ||
                    !_internalKey(r.data['key'] as String),
              )
              .map((r) {
                final keys = r.data.keys.toList()..sort();
                return jsonEncode({for (final key in keys) key: r.data[key]});
              })
              .toList()
            ..sort();
      result[table] = encoded.map((r) => jsonDecode(r)).toList();
    }
    return jsonEncode(result);
  }

  Future<String?> baseline() async {
    final row = await (db.select(
      db.userSettings,
    )..where((t) => t.key.equals(baselineKey))).getSingleOrNull();
    return row?.value;
  }

  Future<void> remember(String value) => db
      .into(db.userSettings)
      .insert(
        UserSettingsCompanion.insert(key: baselineKey, value: value),
        mode: InsertMode.insertOrReplace,
      )
      .then((_) {});

  static bool _isBackupKey(String key) =>
      key == backupKey || key.startsWith(backupPrefix);

  static bool _internalKey(String key) =>
      key == baselineKey ||
      key == restorePendingKey ||
      key == referenceCacheKey ||
      key == deviceRemindersKey ||
      _isBackupKey(key);

  Future<bool> _restorePending() async =>
      (await (db.select(db.userSettings)
            ..where((row) => row.key.equals(restorePendingKey)))
          .getSingleOrNull()) !=
      null;

  Future<void> _acknowledgeCloud(String payload) => db.transaction(() async {
    if (!_sessionActive) {
      return;
    }
    await remember(payload);
    await (db.delete(
      db.userSettings,
    )..where((row) => row.key.equals(restorePendingKey))).go();
    if (!_sessionActive) {
      throw StateError('A szinkronizációs munkamenet lezárult.');
    }
  });

  Future<List<UserSetting>> _localBackups() async =>
      (await db.select(db.userSettings).get())
          .where((row) => _isBackupKey(row.key))
          .toList();

  Future<void> _saveLocalBackup(String payload) async {
    final key =
        '$backupPrefix${DateTime.now().toUtc().toIso8601String()}|${const Uuid().v4()}';
    await db
        .into(db.userSettings)
        .insert(UserSettingsCompanion.insert(key: key, value: payload));
  }

  CollectionReference<Map<String, dynamic>> _userCloud() {
    final user = FirebaseAuth.instance.currentUser;
    if (stopped || user == null || user.uid != uid || !user.emailVerified) {
      throw StateError('Érvénytelen szinkronizációs munkamenet.');
    }
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('sync');
  }

  Future<SyncBackupList> listBackups() async {
    final items = [
      for (final row in await _localBackups())
        SyncBackup(
          row.key,
          cloud: false,
          createdAt: row.key == backupKey
              ? null
              : DateTime.tryParse(
                  row.key.substring(backupPrefix.length).split('|').first,
                ),
        ),
    ];
    var cloudAvailable = true;
    try {
      final result = await _userCloud()
          .where('kind', isEqualTo: 'conflict_backup')
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 15));
      for (final doc in result.docs) {
        final data = doc.data();
        if (data['schema'] == 7) {
          final timestamp = data['updatedAt'];
          items.add(
            SyncBackup(
              doc.id,
              cloud: true,
              createdAt: timestamp is Timestamp ? timestamp.toDate() : null,
            ),
          );
        }
      }
    } catch (_) {
      cloudAvailable = false;
    }
    items.sort(
      (a, b) => (b.createdAt?.millisecondsSinceEpoch ?? 0).compareTo(
        a.createdAt?.millisecondsSinceEpoch ?? 0,
      ),
    );
    return SyncBackupList(items, cloudAvailable: cloudAvailable);
  }

  Future<void> restoreBackup(SyncBackup backup) async {
    if (stopped || pending != null) {
      throw StateError('A szinkronizáció folyamatban van. Próbáld újra.');
    }
    final operation = _restoreBackup(backup).whenComplete(() {
      pending = null;
    });
    pending = operation;
    await operation;
  }

  Future<void> _restoreBackup(SyncBackup backup) async {
    String? cloudPayload;
    if (backup.cloud) {
      final doc = await _userCloud()
          .doc(backup.id)
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 15));
      final data = doc.data();
      if (data?['kind'] != 'conflict_backup' || data?['schema'] != 7) {
        throw StateError('Inkompatibilis felhőmentés.');
      }
      cloudPayload = data?['payload'] as String?;
      if (cloudPayload == null) {
        throw StateError('Hiányos felhőmentés.');
      }
    } else if (!_isBackupKey(backup.id)) {
      throw StateError('Ismeretlen mentés.');
    }

    await db.transaction(() async {
      if (stopped) {
        throw StateError('A szinkronizációs munkamenet lezárult.');
      }
      final payload =
          cloudPayload ??
          (await (db.select(
                db.userSettings,
              )..where((row) => row.key.equals(backup.id))).getSingleOrNull())
              ?.value;
      if (payload == null) {
        throw StateError('A mentés már nem érhető el.');
      }
      final current = await snapshot();
      if (stopped || (backup.cloud && !_sessionActive)) {
        throw StateError('A szinkronizációs munkamenet lezárult.');
      }
      if (current != payload) {
        await _saveLocalBackup(current);
        await replace(
          payload,
          updateBaseline: false,
          canCommit: () => !stopped && (!backup.cloud || _sessionActive),
        );
        await db
            .into(db.userSettings)
            .insert(
              UserSettingsCompanion.insert(
                key: restorePendingKey,
                value: 'true',
              ),
            );
        if (stopped || (backup.cloud && !_sessionActive)) {
          throw StateError('A szinkronizációs munkamenet lezárult.');
        }
      }
    });
    report('Mentés visszaállítva. A változás szinkronizálásra vár.');
  }

  Future<void> replace(
    String payload, {
    bool updateBaseline = true,
    bool Function()? canCommit,
  }) => db.transaction(() async {
    await _replace(payload, updateBaseline: updateBaseline);
    if (canCommit != null && !canCommit()) {
      throw StateError('A szinkronizációs munkamenet lezárult.');
    }
  });

  Future<void> _replace(String payload, {required bool updateBaseline}) async {
    final data = jsonDecode(payload) as Map<String, dynamic>;
    if (data.length != tables.length || !tables.every(data.containsKey)) {
      throw StateError('Invalid snapshot schema');
    }
    final backups = await _localBackups();
    final deviceSettings =
        await (db.select(db.userSettings)..where(
              (row) => row.key.isIn([referenceCacheKey, deviceRemindersKey]),
            ))
            .get();
    final previousBaseline = updateBaseline ? null : await baseline();
    await db.customStatement('PRAGMA defer_foreign_keys = ON');
    for (final table in tables.reversed) {
      await db.customStatement('DELETE FROM "$table"');
    }
    for (final table in tables) {
      final info = await db.customSelect('PRAGMA table_info("$table")').get();
      final columns = {
        for (final entry in info)
          entry.read<String>('name'): (
            type: entry.read<String>('type'),
            required:
                entry.read<int>('notnull') != 0 || entry.read<int>('pk') != 0,
          ),
      };
      for (final item in data[table] as List) {
        final row = item as Map<String, dynamic>;
        if (row.length != columns.length ||
            !columns.keys.every(row.containsKey) ||
            !columns.entries.every((column) {
              final value = row[column.key];
              if (value == null) {
                return !column.value.required;
              }
              return switch (column.value.type.toUpperCase()) {
                'TEXT' => value is String,
                'INTEGER' => value is int,
                'BOOLEAN' => value is int && (value == 0 || value == 1),
                _ => false,
              };
            }) ||
            (table == 'user_settings' && _internalKey(row['key'] as String))) {
          throw StateError('Invalid snapshot row');
        }
        final keys = row.keys.toList();
        await db.customStatement(
          'INSERT INTO "$table" (${keys.map((k) => '"$k"').join(',')}) VALUES (${keys.map((_) => '?').join(',')})',
          keys.map((k) => row[k]).toList(),
        );
      }
    }
    if ((await db.customSelect('PRAGMA foreign_key_check').get()).isNotEmpty) {
      throw StateError('Invalid references');
    }
    await _validateGoalExchanges();
    for (final backup in backups) {
      await db.into(db.userSettings).insert(backup);
    }
    for (final setting in deviceSettings) {
      await db.into(db.userSettings).insert(setting);
    }
    if (updateBaseline) {
      await remember(payload);
    } else if (previousBaseline != null) {
      await remember(previousBaseline);
    }
    db.notifyUpdates(
      db.allTables.map((t) => TableUpdate(t.actualTableName)).toSet(),
    );
  }

  Future<void> _validateGoalExchanges() async {
    final exchanges = GoalExchange.fromSettings(
      await db.select(db.userSettings).get(),
    );
    final rows = await db.customSelect("""
      SELECT ga.id, ga.goal_id, ga.account_id, ga.amount_minor,
             a.currency_code AS source, g.currency_code AS target
      FROM goal_allocations ga
      JOIN accounts a ON a.id = ga.account_id
      JOIN savings_goals g ON g.id = ga.goal_id
      WHERE a.currency_code != g.currency_code
      """).get();
    final byId = {for (final row in rows) row.read<String>('id'): row};
    if (byId.length != exchanges.length) {
      throw StateError('Hiányos vagy érvénytelen devizás foglalási adatok.');
    }
    final released = <String, (int, int)>{};
    for (final entry in byId.entries) {
      final row = entry.value;
      final exchange = exchanges[entry.key];
      final amount = row.read<int>('amount_minor');
      if (exchange == null ||
          exchange.source != row.read<String>('source') ||
          exchange.target != row.read<String>('target') ||
          amount == 0) {
        throw StateError('Érvénytelen devizás foglalás.');
      }
      if (amount > 0) {
        if (exchange.lotId != entry.key ||
            exchange.targetMinor <= 0 ||
            ManualExchangeRates.convert(
                  amount,
                  exchange.source,
                  exchange.target,
                  exchange.rate,
                  inverse: exchange.inverse,
                ) !=
                exchange.targetMinor) {
          throw StateError('Érvénytelen devizás foglalási árfolyam.');
        }
      } else {
        final lot = byId[exchange.lotId];
        final origin = exchanges[exchange.lotId];
        if (lot == null ||
            origin == null ||
            lot.read<int>('amount_minor') <= 0 ||
            lot.read<String>('goal_id') != row.read<String>('goal_id') ||
            lot.read<String>('account_id') != row.read<String>('account_id') ||
            exchange.rate != origin.rate ||
            exchange.inverse != origin.inverse ||
            exchange.targetMinor > 0) {
          throw StateError('Érvénytelen devizás foglalásfeloldás.');
        }
        final previous = released[exchange.lotId] ?? (0, 0);
        released[exchange.lotId] = (
          previous.$1 - amount,
          previous.$2 - exchange.targetMinor,
        );
      }
    }
    for (final entry in released.entries) {
      final source = byId[entry.key]!.read<int>('amount_minor');
      final target = exchanges[entry.key]!.targetMinor;
      final (releasedSource, releasedTarget) = entry.value;
      final numerator = BigInt.from(releasedSource) * BigInt.from(target);
      final denominator = BigInt.from(source);
      final expected =
          (numerator * BigInt.two + denominator) ~/ (denominator * BigInt.two);
      if (releasedSource > source || expected != BigInt.from(releasedTarget)) {
        throw StateError('A devizás foglalás feloldott összege érvénytelen.');
      }
    }
  }

  Future<void> resolveConflict({required bool keepLocal}) async {
    if (stopped || pending != null) {
      return;
    }
    pending = _resolve(keepLocal).whenComplete(() {
      pending = null;
    });
    await pending;
  }

  Future<void> _resolve(bool keepLocal) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null || user.uid != uid || !user.emailVerified) {
        throw StateError('Invalid session');
      }
      final local = await db.transaction(
        () async =>
            (await snapshot(), await baseline(), await _restorePending()),
      );
      final doc = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('sync')
          .doc('snapshot');
      final remote = await doc
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 15));
      final cloud = remote.data()?['payload'] as String?;
      if (!_sessionActive ||
          cloud == null ||
          remote.data()?['schema'] != 7 ||
          cloud == local.$1 ||
          cloud == local.$2 ||
          (local.$1 == local.$2 && !local.$3)) {
        throw StateError('No current conflict');
      }
      if (keepLocal) {
        if (!canUploadSnapshot(local.$1)) {
          throw StateError('Snapshot too large');
        }
        await FirebaseFirestore.instance.runTransaction((tx) async {
          final latest = await tx.get(doc);
          if (!_sessionActive ||
              latest.data()?['payload'] != cloud ||
              latest.data()?['schema'] != 7) {
            throw StateError('Cloud changed');
          }
          tx.set(doc.parent.doc(), {
            'schema': 7,
            'payload': cloud,
            'kind': 'conflict_backup',
            'updatedAt': FieldValue.serverTimestamp(),
          });
          tx.set(doc, {
            'schema': 7,
            'payload': local.$1,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }, timeout: const Duration(seconds: 15));
        if (_sessionActive) {
          await _acknowledgeCloud(local.$1);
        }
      } else {
        await db.transaction(() async {
          final current = await snapshot();
          if (!_sessionActive || current != local.$1) {
            throw StateError('Local changed');
          }
          await _saveLocalBackup(local.$1);
          await replace(cloud, canCommit: () => _sessionActive);
        });
      }
      report('Konfliktus feloldva; a másik példány mentése megmaradt.');
    } catch (_) {
      report(
        'A konfliktus feloldása sikertelen; ellenőrizd a kapcsolatot és a mentéseket.',
      );
    }
  }

  Future<void> _run() async {
    report('Szinkronizálás…');
    try {
      if (!_sessionActive) return;
      final local = await db.transaction(
        () async =>
            (await snapshot(), await baseline(), await _restorePending()),
      );
      if (!_sessionActive) return;
      final doc = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('sync')
          .doc('snapshot');
      final remote = await doc
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 15));
      if (!_sessionActive) return;
      final data = remote.data();
      if (data != null && data['schema'] != 7) {
        throw StateError('Unsupported schema');
      }
      final cloud = data?['payload'] as String?;
      switch (decideSnapshotSync(
        local: local.$1,
        cloud: cloud,
        baseline: local.$2,
        restorePending: local.$3,
        isPristine: () => isPristineSnapshot(local.$1),
      )) {
        case SyncDecision.acknowledge:
          await _acknowledgeCloud(local.$1);
        case SyncDecision.download:
          await db.transaction(() async {
            final current = await snapshot();
            if (!_sessionActive || current != local.$1) {
              throw StateError('Local snapshot or session changed');
            }
            await replace(cloud!, canCommit: () => _sessionActive);
          });
        case SyncDecision.upload:
          if (!canUploadSnapshot(local.$1)) {
            report(
              'A felhőmentés méretkorlátja elérve. A helyi adatok megmaradtak.',
            );
            return;
          }
          await FirebaseFirestore.instance.runTransaction((tx) async {
            final latest = await tx.get(doc);
            if (!_sessionActive ||
                latest.data()?['payload'] != cloud ||
                (latest.exists && latest.data()?['schema'] != 7)) {
              throw StateError('Cloud snapshot or session changed');
            }
            tx.set(doc, {
              'schema': 7,
              'payload': local.$1,
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }, timeout: const Duration(seconds: 15));
          if (!_sessionActive) return;
          await _acknowledgeCloud(local.$1);
        case SyncDecision.conflict:
          report('Szinkronizációs konfliktus: mindkét példány megmaradt.');
          return;
      }
      if (!_sessionActive) return;
      report(
        'Utolsó sikeres szinkronizáció: ${DateTime.now().toLocal().toString().substring(0, 16)}',
      );
    } catch (_) {
      report('Szinkronizáció nem sikerült. A helyi adatok megmaradtak.');
    }
  }

  bool get _sessionActive {
    final user = FirebaseAuth.instance.currentUser;
    return !stopped && user != null && user.uid == uid && user.emailVerified;
  }

  static bool isPristineSnapshot(String payload) {
    final data = jsonDecode(payload) as Map<String, dynamic>;
    final categories = data['categories'] as List;
    final remainingDefaults = Map.of(AppDatabase.defaultCategories);

    if (categories.length != remainingDefaults.length) return false;

    for (final row in categories) {
      final category = row as Map<String, dynamic>;
      final expected = remainingDefaults.remove(category['id']);
      if (expected == null ||
          category['name'] != expected.name ||
          category['type'] != expected.type ||
          category['parent_id'] != null) {
        return false;
      }
    }

    return tables
        .where((t) => t != 'currencies' && t != 'categories')
        .every((t) => (data[t] as List).isEmpty);
  }
}
