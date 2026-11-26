import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../infrastructure/database/app_database.dart';
import '../../../accounts/presentation/providers/account_providers.dart';
import '../../data/transaction_repository.dart';

final transactionRepositoryProvider = Provider<TransactionRepository>(
  (ref) => TransactionRepository(ref.watch(databaseProvider)),
);
final transactionsProvider = StreamProvider<List<Transaction>>(
  (ref) => ref.watch(transactionRepositoryProvider).watch(),
);
final categoriesProvider = StreamProvider<List<Category>>(
  (ref) => ref.watch(transactionRepositoryProvider).watchCategories(),
);
