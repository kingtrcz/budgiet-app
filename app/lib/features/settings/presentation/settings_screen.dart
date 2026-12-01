import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' show InsertMode;

import '../../../core/money/money.dart';
import '../../../infrastructure/database/app_database.dart';
import '../../../infrastructure/database/cloud_sync.dart';
import '../../../infrastructure/database/reference_exchange_rates.dart';
import '../../accounts/presentation/providers/account_providers.dart';
import '../../analytics/data/offline_tools.dart';
import '../../reminders/device_reminders.dart';
import '../../reminders/reminder_schedule.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(databaseProvider);
    final deviceReminders = ref.watch(deviceRemindersProvider);
    final sync = ref.watch(cloudSyncProvider);
    final signOut = ref.watch(sessionSignOutProvider);
    final openDemo = ref.watch(openDemoProvider);
    final demo = ref.watch(demoControlsProvider);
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
              if (openDemo != null)
                ListTile(
                  leading: const Icon(Icons.play_circle_outline),
                  title: const Text('Kipróbálás mintaadatokkal'),
                  onTap: openDemo,
                ),
              if (demo != null) ...[
                const ListTile(
                  title: Text('Bemutató mód'),
                  subtitle: Text(
                    'A mintaadatok a bemutatóból kilépve törlődnek.',
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.restart_alt),
                  title: const Text('Mintaadatok visszaállítása'),
                  onTap: () async {
                    final reset = await showDialog<bool>(
                      context: context,
                      builder: (dialog) => AlertDialog(
                        title: const Text('Mintaadatok visszaállítása'),
                        content: const Text(
                          'A bemutatóban végzett módosítások elvesznek.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(dialog, false),
                            child: const Text('Mégse'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(dialog, true),
                            child: const Text('Visszaállítás'),
                          ),
                        ],
                      ),
                    );
                    if (context.mounted && reset == true) {
                      demo.reset();
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.logout),
                  title: const Text('Kilépés a bemutatóból'),
                  onTap: demo.exit,
                ),
              ],
              if (signOut != null)
                ListTile(
                  leading: const Icon(Icons.logout),
                  title: const Text('Kijelentkezés'),
                  subtitle: const Text(
                    'A fiók helyi adatai és felhőmentései megmaradnak.',
                  ),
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
                    leading: const Icon(Icons.cloud_outlined),
                    title: const Text('Felhőszinkronizáció'),
                    subtitle: Text(state.data ?? sync.message),
                    trailing: IconButton(
                      tooltip: 'Szinkronizálás indítása',
                      icon: const Icon(Icons.sync),
                      onPressed: () async {
                        await sync.sync();
                      },
                    ),
                  ),
                ),
              if (sync != null)
                StreamBuilder<String>(
                  stream: sync.status.stream,
                  initialData: sync.message,
                  builder: (context, state) {
                    if (!(state.data ?? '').startsWith(
                      'Szinkronizációs konfliktus:',
                    )) {
                      return const SizedBox.shrink();
                    }
                    return Column(
                      children: [
                        const Text(
                          'Eltérő helyi és felhőadatok. Válassz megtartandó példányt. A másik mentésként megmarad.',
                        ),
                        for (final keepLocal in [true, false])
                          TextButton(
                            onPressed: () async {
                              final ok = await showDialog<bool>(
                                context: context,
                                builder: (c) => AlertDialog(
                                  title: const Text('Konfliktus feloldása'),
                                  content: Text(
                                    keepLocal
                                        ? 'A helyi adatok kerülnek a felhőbe.'
                                        : 'A felhőadatok kerülnek erre az eszközre.',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(c, false),
                                      child: const Text('Mégse'),
                                    ),
                                    TextButton(
                                      onPressed: () => Navigator.pop(c, true),
                                      child: const Text('Megerősítés'),
                                    ),
                                  ],
                                ),
                              );
                              if (ok == true) {
                                await sync.resolveConflict(
                                  keepLocal: keepLocal,
                                );
                              }
                            },
                            child: Text(
                              keepLocal
                                  ? 'Helyi példány megtartása'
                                  : 'Felhőpéldány megtartása',
                            ),
                          ),
                      ],
                    );
                  },
                ),
              if (sync != null)
                ListTile(
                  leading: const Icon(Icons.restore),
                  title: const Text('Szinkronizációs mentések'),
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (_) => _SyncBackupsDialog(sync: sync),
                  ),
                ),
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: const Text('Megjelenítési név'),
                subtitle: Text(values['display_name'] ?? 'Nincs megadva'),
                onTap: () async {
                  var name = values['display_name'] ?? '';
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: const Text('Megjelenítési név'),
                      content: TextFormField(
                        initialValue: name,
                        maxLength: 80,
                        onChanged: (v) => name = v,
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(c, true),
                          child: const Text('Mentés'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true) {
                    await save('display_name', name.trim());
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.notifications_outlined),
                title: const Text('Értesítési központ'),
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (_) => _AlertsDialog(tools: OfflineTools(db)),
                ),
              ),
              const Divider(),
              const Text(
                'Pénznem és árfolyam',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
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
              if (deviceReminders != null)
                SwitchListTile(
                  title: const Text('Készülékértesítések'),
                  subtitle: const Text(
                    'Közelgő rendszeres kiadások és célhatáridők.',
                  ),
                  value: values[deviceRemindersKey] == 'on',
                  onChanged: (enabled) async {
                    try {
                      if (enabled && !await deviceReminders.enable()) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'A készülék nem engedélyezte az értesítéseket.',
                              ),
                            ),
                          );
                        }
                        return;
                      }
                      if (context.mounted) {
                        await save(deviceRemindersKey, enabled ? 'on' : 'off');
                      }
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Az értesítések beállítása sikertelen.',
                            ),
                          ),
                        );
                      }
                    }
                  },
                ),
              if (values['alerts'] != 'off')
                ExpansionTile(
                  title: const Text('Alkalmazáson belüli emlékeztetők'),
                  children: [
                    for (final (key, label, defaultsOn) in const [
                      (
                        'reminderPayments',
                        'Rendszeres kiadások esedékessége',
                        true,
                      ),
                      ('reminderBudgets', 'Költségkeret küszöbe', true),
                      ('reminderShortfall', 'Várható számlahiány', false),
                      ('reminderGoals', 'Megtakarítási cél határideje', false),
                    ])
                      SwitchListTile(
                        title: Text(label),
                        value:
                            (values[key] ?? (defaultsOn ? 'on' : 'off')) ==
                            'on',
                        onChanged: (enabled) =>
                            save(key, enabled ? 'on' : 'off'),
                      ),
                    ListTile(
                      title: const Text('Előretekintés'),
                      trailing: DropdownButton<String>(
                        value:
                            const [
                              '1',
                              '3',
                              '7',
                            ].contains(values['reminderLeadDays'])
                            ? values['reminderLeadDays']
                            : '7',
                        items: [
                          for (final days in ['1', '3', '7'])
                            DropdownMenuItem(
                              value: days,
                              child: Text('$days nap'),
                            ),
                        ],
                        onChanged: (days) {
                          if (days != null) {
                            save('reminderLeadDays', days);
                          }
                        },
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 16),
              const Text(
                'Manuális árfolyamok',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: RateEditor(db: db),
                ),
              ),
              const ListTile(
                leading: Icon(Icons.storage),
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

class _SyncBackupsDialog extends StatefulWidget {
  const _SyncBackupsDialog({required this.sync});

  final CloudSync sync;

  @override
  State<_SyncBackupsDialog> createState() => _SyncBackupsDialogState();
}

class _SyncBackupsDialogState extends State<_SyncBackupsDialog> {
  late Future<SyncBackupList> backups = widget.sync.listBackups();
  bool restoring = false;
  String? message;

  Future<void> restore(SyncBackup backup) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Mentés visszaállítása'),
        content: const Text(
          'A mentés adatai felülírják az eszköz jelenlegi Budgiet-adatait. '
          'A visszaállítás előtti állapot külön mentésként megmarad. '
          'A következő szinkronizáció a felhőpéldányt is frissítheti.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Mégse'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Visszaállítás'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) {
      return;
    }
    setState(() {
      restoring = true;
      message = null;
    });
    try {
      await widget.sync.restoreBackup(backup);
      if (mounted) {
        setState(() {
          message = 'A mentés visszaállt.';
          backups = widget.sync.listBackups();
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          message = error is StateError
              ? 'A visszaállítás sikertelen. ${error.message}'
              : 'A mentés nem tölthető be vagy sérült.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => restoring = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Szinkronizációs mentések'),
    content: SizedBox(
      width: 360,
      child: FutureBuilder<SyncBackupList>(
        future: backups,
        builder: (context, snapshot) {
          final result = snapshot.data;
          if (snapshot.hasError) {
            return const Text('A mentések nem tölthetők be.');
          }
          if (result == null) {
            return const LinearProgressIndicator();
          }
          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (message != null) Text(message!),
                if (!result.cloudAvailable)
                  const Text('A felhőmentések jelenleg nem érhetők el.'),
                if (result.items.isEmpty) const Text('Nincs elérhető mentés.'),
                for (final backup in result.items)
                  ListTile(
                    leading: Icon(
                      backup.cloud ? Icons.cloud_outlined : Icons.phone_android,
                    ),
                    title: Text(backup.cloud ? 'Felhőmentés' : 'Helyi mentés'),
                    subtitle: Text(
                      backup.createdAt?.toLocal().toString().substring(0, 19) ??
                          'Ismeretlen időpont',
                    ),
                    trailing: TextButton(
                      onPressed: restoring ? null : () => restore(backup),
                      child: const Text('Visszaállítás'),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    ),
    actions: [
      TextButton(
        onPressed: restoring ? null : () => Navigator.pop(context),
        child: const Text('Bezárás'),
      ),
    ],
  );
}

class _AlertsDialog extends StatefulWidget {
  const _AlertsDialog({required this.tools});

  final OfflineTools tools;

  @override
  State<_AlertsDialog> createState() => _AlertsDialogState();
}

class _AlertsDialogState extends State<_AlertsDialog> {
  late Future<List<FinancialAlert>> alerts;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    alerts = widget.tools.financialAlerts(DateTime.now());
  }

  Future<void> markRead(Iterable<FinancialAlert> selected) async {
    setState(() => saving = true);
    try {
      await widget.tools.markAlertsRead(selected);
      if (!mounted) {
        return;
      }
      setState(() => alerts = widget.tools.financialAlerts(DateTime.now()));
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Az olvasott állapot mentése sikertelen.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<FinancialAlert>>(
    future: alerts,
    builder: (context, snapshot) {
      final messages = snapshot.data ?? const <FinancialAlert>[];
      final unread = messages.where((message) => !message.isRead).length;
      return AlertDialog(
        title: Text(
          snapshot.hasData
              ? 'Pénzügyi értesítések ($unread olvasatlan)'
              : 'Pénzügyi értesítések',
        ),
        content: SizedBox(
          width: 350,
          child: snapshot.hasError
              ? const Text('Betöltési hiba.')
              : !snapshot.hasData
              ? const LinearProgressIndicator()
              : messages.isEmpty
              ? const Text('Nincs aktuális értesítés.')
              : SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final message in messages)
                        ListTile(
                          title: Text(message.message),
                          subtitle: Text(
                            message.isRead ? 'Olvasott' : 'Olvasatlan',
                          ),
                          trailing: message.isRead
                              ? null
                              : IconButton(
                                  tooltip: 'Megjelölés olvasottként',
                                  icon: const Icon(Icons.done),
                                  onPressed: saving
                                      ? null
                                      : () => markRead([message]),
                                ),
                        ),
                    ],
                  ),
                ),
        ),
        actions: [
          if (unread > 0)
            TextButton(
              onPressed: saving ? null : () => markRead(messages),
              child: const Text('Összes megjelölése olvasottként'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Bezárás'),
          ),
        ],
      );
    },
  );
}

class RateEditor extends StatefulWidget {
  const RateEditor({super.key, required this.db});
  final AppDatabase db;
  @override
  State<RateEditor> createState() => _RateEditorState();
}

class _RateEditorState extends State<RateEditor> {
  String source = 'EUR', target = 'HUF', rate = '';
  late final references = ReferenceExchangeRates(widget.db);
  late Future<ReferenceRates?> available = references.cached();
  bool updating = false;
  String? referenceMessage;

  Future<void> refreshReference({bool? enabled}) async {
    setState(() {
      updating = true;
      referenceMessage = null;
    });
    try {
      if (enabled != null) {
        await references.setEnabled(enabled);
      }
      if (enabled != false) {
        final latest = await references.refresh(force: enabled == null);
        if (mounted) {
          setState(() => available = Future.value(latest));
        }
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => referenceMessage = 'A frissítés sikertelen. A meglévő árfolyamok továbbra is elérhetők.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => updating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      FutureBuilder<bool>(
        future: references.enabled,
        builder: (context, snapshot) => SwitchListTile(
          title: const Text('EKB referenciaárfolyam'),
          subtitle: const Text(
            'A becslésekhez. Hiányzó párnál a kézi árfolyam érvényes.',
          ),
          value: snapshot.data ?? false,
          onChanged: updating || !snapshot.hasData
              ? null
              : (enabled) => refreshReference(enabled: enabled),
        ),
      ),
      FutureBuilder<ReferenceRates?>(
        future: available,
        builder: (context, snapshot) {
          final entry = snapshot.data;
          if (entry == null) {
            return const Text('Nincs mentett EKB-jegyzés.');
          }
          final date = entry.date.toIso8601String().substring(0, 10);
          final fetched = entry.fetchedAt
              .toLocal()
              .toIso8601String()
              .substring(0, 16)
              .replaceFirst('T', ' ');
          final sample = entry.convert(
            Money.parse('1', source),
            source,
            target,
          );
          return Text(
            'EKB · Jegyzés: $date · Letöltve: $fetched\n'
            '${sample == null ? '$source / $target: nincs EKB-jegyzés' : '1 $source ≈ ${Money.display(sample, target)}'}',
          );
        },
      ),
      TextButton.icon(
        onPressed: updating ? null : () => refreshReference(),
        icon: const Icon(Icons.refresh),
        label: const Text('EKB-árfolyam frissítése'),
      ),
      if (updating) const LinearProgressIndicator(),
      if (referenceMessage != null) Text(referenceMessage!),
      const Divider(),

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
