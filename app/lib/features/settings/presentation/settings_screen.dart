import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' show InsertMode;

import '../../../core/money/money.dart';
import '../../../infrastructure/database/app_database.dart';
import '../../accounts/presentation/providers/account_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(databaseProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Beállítások')),
      body: StreamBuilder<List<UserSetting>>(
        stream: db.select(db.userSettings).watch(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Text('${snapshot.error}');
          }
          final values = {
            for (final s in snapshot.data ?? <UserSetting>[]) s.key: s.value,
          };
          Future<void> save(String key, String value) async {
            await db
                .into(db.userSettings)
                .insert(
                  UserSettingsCompanion.insert(key: key, value: value),
                  mode: InsertMode.insertOrReplace,
                );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text('Alapértelmezett pénznem'),
              Wrap(
                spacing: 8,
                children: [
                  for (final c in Money.currencies.keys)
                    ChoiceChip(
                      label: Text(c),
                      selected: (values['currency'] ?? 'HUF') == c,
                      onSelected: (_) => save('currency', c),
                    ),
                ],
              ),
              const ListTile(
                title: Text('Adattárolás'),
                subtitle: Text('Helyi adatbázis • fejlesztői mód'),
              ),
              const Text(
                'A pénznem beállítása nem váltja át a meglévő összegeket.',
              ),
            ],
          );
        },
      ),
    );
  }
}
