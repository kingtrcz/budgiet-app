import 'package:budgiet/infrastructure/database/app_database.dart';
import 'package:budgiet/features/transactions/presentation/providers/transaction_providers.dart';
import 'package:budgiet/features/accounts/presentation/providers/account_providers.dart';
import 'package:budgiet/features/accounts/domain/account.dart';
import 'package:budgiet/app/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show SizedBox;
import 'package:drift/native.dart';

// Drift performs asynchronous database work outside the fake widget clock.
Future<void> settleDatabase(WidgetTester tester) async {
  for (var i = 0; i < 100; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await tester.pump(const Duration(milliseconds: 50));
    if (find.text('Betöltés…').evaluate().isEmpty &&
        !tester.binding.hasScheduledFrame &&
        i >= 5) {
      return;
    }
  }
  fail('A felület vagy az adatbetöltés nem stabilizálódott.');
}

void main() {
  testWidgets('Budgiet starts and navigates between sections', (tester) async {
    await tester.runAsync(() async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      try {
        await db.select(db.accounts).get();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              databaseProvider.overrideWithValue(db),
              transactionsProvider.overrideWith(
                (ref) => Stream.value(<Transaction>[]),
              ),
              categoriesProvider.overrideWith(
                (ref) => Stream.value(<Category>[]),
              ),
              accountsProvider.overrideWith(
                (ref) => Stream.value(<FinancialAccount>[]),
              ),
            ],
            child: const BudgietApp(),
          ),
        );
        await settleDatabase(tester);
        expect(find.text('Pénzügyi áttekintés'), findsOneWidget);
        for (final entry in const {
          'Számlák': 'Számláim',
          'Tranzakciók': 'Tranzakcióim',
          'Tervezés': 'Pénzügyi tervezés',
          'Elemzések': 'Pénzügyi elemzések',
          'Kezdőlap': 'Pénzügyi áttekintés',
        }.entries) {
          await tester.tap(find.text(entry.key));
          await settleDatabase(tester);
          expect(find.text(entry.value), findsOneWidget);
        }
        await tester.tap(find.byTooltip('Beállítások'));
        await settleDatabase(tester);
        expect(find.text('Alapértelmezett pénznem'), findsOneWidget);
      } finally {
        await tester.pumpWidget(const ProviderScope(child: SizedBox.shrink()));
        await tester.pump();
        await db.close().timeout(const Duration(seconds: 5));
      }
    });
  });
  testWidgets('Quick entry opens transaction screen', (tester) async {
    await tester.runAsync(() async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      try {
        await db.select(db.accounts).get();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              databaseProvider.overrideWithValue(db),
              transactionsProvider.overrideWith(
                (ref) => Stream.value(<Transaction>[]),
              ),
              categoriesProvider.overrideWith(
                (ref) => Stream.value(<Category>[]),
              ),
              accountsProvider.overrideWith(
                (ref) => Stream.value(<FinancialAccount>[]),
              ),
            ],
            child: const BudgietApp(),
          ),
        );
        await settleDatabase(tester);
        await tester.tap(find.byTooltip('Új tranzakció'));
        await settleDatabase(tester);
        expect(find.text('Tranzakció rögzítése'), findsOneWidget);
      } finally {
        await tester.pumpWidget(const ProviderScope(child: SizedBox.shrink()));
        await tester.pump();
        await db.close().timeout(const Duration(seconds: 5));
      }
    });
  });
}
