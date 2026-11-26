import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:drift/drift.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'app_database.dart';

// A complete, atomic snapshot. Concurrent divergent changes are never merged
// implicitly: both copies remain intact until the conflict is resolved.
class CloudSync {
  CloudSync(this.db, this.uid);
  final AppDatabase db;
  final String uid;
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
                (r) => table != 'user_settings' || r.data['key'] != baselineKey,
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

  Future<void> replace(String payload) async {
    final data = jsonDecode(payload) as Map<String, dynamic>;
    if (data.length != tables.length || !tables.every(data.containsKey)) {
      throw StateError('Invalid snapshot schema');
    }
    await db.customStatement('PRAGMA defer_foreign_keys = ON');
    for (final table in tables.reversed) {
      await db.customStatement('DELETE FROM "$table"');
    }
    for (final table in tables) {
      final info = await db.customSelect('PRAGMA table_info("$table")').get();
      final columns = info.map((r) => r.data['name'] as String).toSet();
      for (final item in data[table] as List) {
        final row = item as Map<String, dynamic>;
        if (row.length != columns.length ||
            !columns.every(row.containsKey) ||
            (table == 'user_settings' && row['key'] == baselineKey)) {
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
    await remember(payload);
    db.notifyUpdates(
      db.allTables.map((t) => TableUpdate(t.actualTableName)).toSet(),
    );
  }

  Future<void> _run() async {
    report('Szinkronizálás…');
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null || user.uid != uid || !user.emailVerified) {
        throw StateError('Invalid session');
      }
      final local = await db.transaction(
        () async => (await snapshot(), await baseline()),
      );
      final doc = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('sync')
          .doc('snapshot');
      final remote = await doc
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 15));
      if (stopped) return;
      final data = remote.data();
      if (data != null && data['schema'] != 7) {
        throw StateError('Unsupported schema');
      }
      final cloud = data?['payload'] as String?;
      final base = local.$2;
      if (cloud == local.$1) {
        await remember(local.$1);
      } else if (cloud != null &&
          (local.$1 == base || (base == null && _empty(local.$1)))) {
        await db.transaction(() async {
          if (stopped || await snapshot() != local.$1) {
            throw StateError('Local changed');
          }
          await replace(cloud);
        });
      } else if (cloud == base) {
        if (utf8.encode(local.$1).length > 750000) {
          report(
            'A felhőmentés méretkorlátja elérve. A helyi adatok megmaradtak.',
          );
          return;
        }
        await FirebaseFirestore.instance.runTransaction((tx) async {
          final latest = await tx.get(doc);
          if (stopped ||
              latest.data()?['payload'] != cloud ||
              (latest.exists && latest.data()?['schema'] != 7)) {
            throw StateError('Cloud changed');
          }
          tx.set(doc, {
            'schema': 7,
            'payload': local.$1,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }, timeout: const Duration(seconds: 15));
        if (!stopped) await remember(local.$1);
      } else {
        report('Szinkronizációs konfliktus: mindkét példány megmaradt.');
        return;
      }
      report(
        'Utolsó sikeres szinkronizáció: ${DateTime.now().toLocal().toString().substring(0, 16)}',
      );
    } catch (_) {
      report('Szinkronizáció nem sikerült. A helyi adatok megmaradtak.');
    }
  }

  static bool _empty(String payload) {
    final data = jsonDecode(payload) as Map<String, dynamic>;
    // Only untouched seed data may be replaced on a new device.
    if ((data['categories'] as List).length != 6) return false;
    return tables
        .where((t) => t != 'currencies' && t != 'categories')
        .every((t) => (data[t] as List).isEmpty);
  }
}
