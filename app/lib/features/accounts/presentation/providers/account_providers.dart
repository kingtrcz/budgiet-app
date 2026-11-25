import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../infrastructure/database/app_database.dart';
import '../../data/account_repository.dart';
import '../../domain/account.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() {
    db.close();
  });
  return db;
});
final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => LocalAccountRepository(ref.watch(databaseProvider)),
);
final accountsProvider = StreamProvider<List<FinancialAccount>>(
  (ref) => ref.watch(accountRepositoryProvider).watch(),
);
