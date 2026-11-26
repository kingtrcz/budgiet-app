import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' show InsertMode;

import '../../../core/money/money.dart';
import '../../../infrastructure/database/app_database.dart';
import '../../accounts/presentation/providers/account_providers.dart';
import '../../analytics/data/offline_tools.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(databaseProvider);
    final sync = ref.watch(cloudSyncProvider);
    final signOut = ref.watch(sessionSignOutProvider);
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
              if (signOut != null)
                ListTile(
                  title: const Text('Kijelentkezés'),
                  onTap: () async {
                    try {
                      await signOut();
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('A kijelentkezés sikertelen.'),
                          ),
                        );
                      }
                    }
                  },
                ),
              if (sync != null)
                StreamBuilder<String>(
                  stream: sync.status.stream,
                  initialData: sync.message,
                  builder: (context, state) => ListTile(
                    title: const Text('Felhőszinkronizáció'),
                    subtitle: Text(state.data ?? sync.message),
                    trailing: IconButton(
                      icon: const Icon(Icons.sync),
                      onPressed: () async {
                        await sync.sync();
                      },
                    ),
                  ),
                ),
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
              SwitchListTile(
                title: const Text('Pénzügyi figyelmeztetések'),
                value: values['alerts'] != 'off',
                onChanged: (v) => save('alerts', v ? 'on' : 'off'),
              ),
              const Text('Manuális árfolyamok'),
              RateEditor(db: db),
              const ListTile(
                title: Text('Adattárolás'),
                subtitle: Text('Helyi adatbázis'),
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

class RateEditor extends StatefulWidget {
  const RateEditor({super.key, required this.db});
  final AppDatabase db;
  @override
  State<RateEditor> createState() => _RateEditorState();
}

class _RateEditorState extends State<RateEditor> {
  String source = 'EUR', target = 'HUF', rate = '';
  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final isSource in [true, false])
        DropdownButton<String>(
          value: isSource ? source : target,
          items: [
            for (final c in Money.currencies.keys)
              DropdownMenuItem(value: c, child: Text(c)),
          ],
          onChanged: (v) {
            if (v != null) {
              setState(() {
                if (isSource) {
                  source = v;
                } else {
                  target = v;
                }
              });
            }
          },
        ),
      TextField(
        decoration: InputDecoration(labelText: '1 $source = ? $target'),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        onChanged: (v) => rate = v,
      ),
      TextButton(
        onPressed: () async {
          try {
            await OfflineTools(widget.db).saveRate(source, target, rate);
          } catch (e) {
            if (context.mounted) {
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text('$e')));
            }
          }
        },
        child: const Text('Árfolyam mentése'),
      ),
      StreamBuilder<List<ManualRate>>(
        stream: widget.db.select(widget.db.manualRates).watch(),
        builder: (context, snapshot) => Column(
          children: [
            for (final r in snapshot.data ?? <ManualRate>[])
              ListTile(
                title: Text('1 ${r.source} = ${r.rate} ${r.target}'),
                subtitle: Text(r.recordedAt.substring(0, 10)),
              ),
          ],
        ),
      ),
    ],
  );
}
