import 'dart:async';

import '../../../../infrastructure/database/cloud_sync.dart';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../infrastructure/database/app_database.dart';
import '../../../../infrastructure/database/reference_exchange_rates.dart';
import '../../data/account_repository.dart';
import '../../domain/account.dart';

final openDemoProvider = Provider<void Function()?>((ref) => null);
final demoControlsProvider =
    Provider<({void Function() exit, void Function() reset})?>((ref) => null);

final sessionUidProvider = Provider<String?>((ref) => null);
final sessionSignOutProvider = Provider<Future<void> Function()?>(
  (ref) => null,
);

final databaseProvider = Provider<AppDatabase>((ref) {
  final uid = ref.watch(sessionUidProvider);
  final db = uid == null ? AppDatabase() : AppDatabase.forUser(uid);
  ref.onDispose(() {
    final sync = uid == null ? null : syncInstances.remove(db);
    unawaited(() async {
      await sync?.stop();
      await db.close();
    }());
  });
  if (uid != null) {
    syncInstances[db] = CloudSync(db, uid)..start();
  }
  return db;
});
final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => LocalAccountRepository(ref.watch(databaseProvider)),
);
final accountsProvider = StreamProvider<List<FinancialAccount>>(
  (ref) => ref.watch(accountRepositoryProvider).watch(),
);

final manualRatesProvider = StreamProvider<List<ManualRate>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.select(db.manualRates).watch();
});

final referenceRateSettingsProvider = StreamProvider<List<UserSetting>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.userSettings)..where(
        (row) =>
            row.key.equals(referenceCacheKey) |
            row.key.equals(ReferenceExchangeRates.modeKey),
      ))
      .watch();
});

final syncInstances = <AppDatabase, CloudSync>{};
final cloudSyncProvider = Provider<CloudSync?>(
  (ref) => syncInstances[ref.watch(databaseProvider)],
);
