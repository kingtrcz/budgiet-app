import 'package:drift/drift.dart' show InsertMode;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/money/money.dart';
import '../../../../infrastructure/database/app_database.dart';

class OnboardingCard extends StatefulWidget {
  const OnboardingCard({super.key, required this.db});

  final AppDatabase db;

  @override
  State<OnboardingCard> createState() => _OnboardingCardState();
}

class _OnboardingCardState extends State<OnboardingCard> {
  late final state = widget.db
      .customSelect(
        '''
    SELECT EXISTS (SELECT id FROM accounts) AS has_accounts,
           EXISTS (SELECT key FROM user_settings WHERE key = 'skipOnboarding')
             AS skipped,
           (SELECT value FROM user_settings WHERE key = 'currency') AS currency
    ''',
        readsFrom: {widget.db.accounts, widget.db.userSettings},
      )
      .watch()
      .map((rows) => rows.single);
  String? currency;
  bool saving = false;
  String? error;

  Future<void> save({required bool skip, required String selected}) async {
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await widget.db
          .into(widget.db.userSettings)
          .insert(
            UserSettingsCompanion.insert(
              key: skip ? 'skipOnboarding' : 'currency',
              value: skip ? 'true' : selected,
            ),
            mode: InsertMode.insertOrReplace,
          );
      if (mounted && !skip) {
        context.go('/accounts');
      }
    } catch (_) {
      if (mounted) {
        setState(() => error = 'A beállítás mentése sikertelen.');
      }
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: state,
    builder: (context, snapshot) {
      final row = snapshot.data;
      if (row == null) {
        return const SizedBox.shrink();
      }
      if (row.read<int>('has_accounts') != 0 || row.read<int>('skipped') != 0) {
        return ListTile(
          title: const Text('Még nincs megjeleníthető pénzügyi adat.'),
          trailing: TextButton(
            onPressed: () => context.go('/accounts'),
            child: const Text('Számláim'),
          ),
        );
      }
      final saved = row.readNullable<String>('currency');
      final selected =
          currency ??
          (saved != null && Money.currencies.containsKey(saved)
              ? saved
              : 'HUF');
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Image.asset('assets/brand/welcome.png', height: 76),
              Text(
                'Üdv a Budgietben!',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const Text(
                'Kövesd a bevételeidet és kiadásaidat, tervezz költségkereteket és megtakarításokat.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              const Text('Alapértelmezett pénznem'),
              DropdownButton<String>(
                value: selected,
                items: [
                  for (final code in Money.currencies.keys)
                    DropdownMenuItem(value: code, child: Text(code)),
                ],
                onChanged: saving
                    ? null
                    : (value) => setState(() => currency = value),
              ),
              if (error != null) Text(error!),
              FilledButton(
                onPressed: saving
                    ? null
                    : () => save(skip: false, selected: selected),
                child: const Text('Első számlám létrehozása'),
              ),
              TextButton(
                onPressed: saving
                    ? null
                    : () => save(skip: true, selected: selected),
                child: const Text('Átugrom'),
              ),
            ],
          ),
        ),
      );
    },
  );
}
