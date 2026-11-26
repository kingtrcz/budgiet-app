import 'package:budgiet/infrastructure/database/app_database.dart';
import 'package:budgiet/features/transactions/presentation/providers/transaction_providers.dart';
import 'package:budgiet/features/accounts/presentation/providers/account_providers.dart';
import 'package:budgiet/features/accounts/domain/account.dart';
import 'package:budgiet/app/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Budgiet starts and navigates between sections', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          transactionsProvider.overrideWith(
            (ref) => Stream.value(<Transaction>[]),
          ),
          categoriesProvider.overrideWith((ref) => Stream.value(<Category>[])),
          accountsProvider.overrideWith(
            (ref) => Stream.value(<FinancialAccount>[]),
          ),
        ],
        child: const BudgietApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Pénzügyi áttekintés'), findsOneWidget);
    for (final entry in const {
      'Számlák': 'Számláim',
      'Tranzakciók': 'Tranzakcióim',
      'Tervezés': 'Pénzügyi tervezés',
      'Elemzések': 'Pénzügyi elemzések',
      'Kezdőlap': 'Pénzügyi áttekintés',
    }.entries) {
      await tester.tap(find.text(entry.key));
      await tester.pumpAndSettle();
      expect(find.text(entry.value), findsOneWidget);
    }
    await tester.tap(find.byTooltip('Beállítások'));
    await tester.pumpAndSettle();
    expect(find.text('A beállítások fejlesztés alatt állnak.'), findsOneWidget);
  });
  testWidgets('Quick entry opens transaction screen', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          transactionsProvider.overrideWith(
            (ref) => Stream.value(<Transaction>[]),
          ),
          categoriesProvider.overrideWith((ref) => Stream.value(<Category>[])),
          accountsProvider.overrideWith(
            (ref) => Stream.value(<FinancialAccount>[]),
          ),
        ],
        child: const BudgietApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Új tranzakció'));
    await tester.pumpAndSettle();
    expect(find.text('Tranzakció rögzítése'), findsOneWidget);
  });
}
