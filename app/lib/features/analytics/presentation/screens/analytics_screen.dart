import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' show InsertMode;

import '../../../../infrastructure/database/app_database.dart';

import '../../../../core/money/money.dart';
import '../../../accounts/presentation/providers/account_providers.dart';
import '../../../planning/data/planning_repository.dart';
import '../../../transactions/presentation/providers/transaction_providers.dart';
import '../../data/insights.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});
  @override
  Widget build(BuildContext context) => const InsightsScreen();
}

class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key, this.dashboard = false});
  final bool dashboard;
  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  int days = 30;
  int monthOffset = 0;
  String currency = 'HUF';
  String change = '0';
  String scenarioName = '';
  final events = <int>[];
  Future<void> saveScenario() async {
    if (scenarioName.trim().isEmpty) {
      return;
    }
    await repo.db
        .into(repo.db.userSettings)
        .insert(
          UserSettingsCompanion.insert(
            key: 'scenario:$currency:${scenarioName.trim()}',
            value: events.join(','),
          ),
          mode: InsertMode.insertOrReplace,
        );
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Forgatókönyv mentve.')));
    }
  }

  Future<void> restoreScenario() async {
    final rows = await repo.db.select(repo.db.userSettings).get();
    final key = 'scenario:$currency:${scenarioName.trim()}';
    final matches = rows.where((r) => r.key == key);
    if (!mounted || matches.isEmpty) {
      return;
    }
    setState(() {
      events.clear();
      if (matches.first.value.isNotEmpty) {
        events.addAll(matches.first.value.split(',').map(int.parse));
      }
    });
  }

  late Future<Map<String, CurrencySummary>> data;
  late final InsightsRepository repo;
  @override
  void initState() {
    super.initState();
    repo = InsightsRepository(ref.read(databaseProvider));
    data = load();
  }

  Future<Map<String, CurrencySummary>> load() async {
    final now = DateTime.now();
    await PlanningRepository(repo.db)
        .generate(DateTime(now.year, now.month, now.day + days));
    final start = DateTime(now.year, now.month + monthOffset);
    final end = monthOffset == 0
        ? now
        : DateTime(start.year, start.month + 1, 0);
    return repo.load(now, days, periodStart: start, periodEnd: end);
  }

  void refresh() {
    if (mounted) {
      setState(() {
        data = load();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(accountsProvider, (_, next) {
      refresh();
    });
    ref.listen(transactionsProvider, (_, next) {
      refresh();
    });
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.dashboard ? 'Pénzügyi áttekintés' : 'Pénzügyi elemzések',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            IconButton(onPressed: refresh, icon: const Icon(Icons.refresh)),
          ],
        ),
        Text(
          'Pénznemenkénti összesítés • ${monthOffset == 0 ? 'aktuális hónap' : '${-monthOffset} hónappal korábban'}',
        ),
        if (!widget.dashboard)
          Wrap(
            children: [
              TextButton(
                onPressed: () {
                  monthOffset--;
                  refresh();
                },
                child: const Text('Előző hónap'),
              ),
              TextButton(
                onPressed: monthOffset == 0
                    ? null
                    : () {
                        monthOffset++;
                        refresh();
                      },
                child: const Text('Következő hónap'),
              ),
            ],
          ),
        if (!widget.dashboard)
          Wrap(
            spacing: 8,
            children: [
              for (final d in [30, 60, 90])
                ChoiceChip(
                  label: Text('$d nap'),
                  selected: days == d,
                  onSelected: (_) {
                    days = d;
                    refresh();
                  },
                ),
            ],
          ),
        FutureBuilder<Map<String, CurrencySummary>>(
          future: data,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Text('${snapshot.error}');
            }
            if (!snapshot.hasData) {
              return const Text('Betöltés…');
            }
            final values = snapshot.data!;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (values.isEmpty) const Text('Még nincs pénzügyi adat.'),
                for (final e in values.entries) summary(e.key, e.value),
                if (!widget.dashboard) ...[
                  const Divider(),
                  const Text('Mi történne, ha…?'),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final c in Money.currencies.keys)
                        ChoiceChip(
                          label: Text(c),
                          selected: currency == c,
                          onSelected: (_) => setState(() {
                            currency = c;
                            events.clear();
                          }),
                        ),
                    ],
                  ),
                  TextField(
                    decoration: const InputDecoration(
                      labelText: 'Egyszeri változás (+ bevétel / − kiadás)',
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    onChanged: (v) => setState(() => change = v),
                  ),
                  TextButton(
                    onPressed: () {
                      try {
                        final amount = Money.parse(change, currency);
                        setState(() {
                          events.add(amount);
                        });
                      } catch (_) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Érvénytelen összeg.')),
                        );
                      }
                    },
                    child: const Text('Esemény hozzáadása'),
                  ),
                  for (var i = 0; i < events.length; i++)
                    ListTile(
                      title: Text(
                        '${Money.format(events[i], currency)} $currency',
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete),
                        onPressed: () => setState(() {
                          events.removeAt(i);
                        }),
                      ),
                    ),
                  TextField(
                    decoration: const InputDecoration(
                      labelText: 'Forgatókönyv neve',
                    ),
                    onChanged: (v) => scenarioName = v,
                  ),
                  Wrap(
                    children: [
                      TextButton(
                        onPressed: saveScenario,
                        child: const Text('Mentés'),
                      ),
                      TextButton(
                        onPressed: restoreScenario,
                        child: const Text('Betöltés'),
                      ),
                    ],
                  ),
                  Text(simulation(values)),
                  const Text('A szimuláció nem módosítja a pénzügyi adatokat.'),
                ],
              ],
            );
          },
        ),
      ],
    );
  }

  String simulation(Map<String, CurrencySummary> values) {
    try {
      return 'Szimulált egyenleg: ${Money.format((values[currency] ?? CurrencySummary()).simulate(events.isEmpty ? Money.parse(change, currency) : events.fold<int>(0, (a, b) => a + b)), currency)} $currency';
    } catch (_) {
      return 'Adj meg érvényes összeget.';
    }
  }

  Widget summary(String c, CurrencySummary s) {
    String f(int n) => '${Money.format(n, c)} $c';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(c, style: Theme.of(context).textTheme.titleLarge),
            Text('Nettó egyenleg: ${f(s.balance)}'),
            Text('Bevétel: ${f(s.income)}'),
            Text('Nettó kiadás: ${f(s.expense)}'),
            Text('Időszaki eredmény: ${f(s.income - s.expense)}'),
            Text('Lefoglalt összeg: ${f(s.reserved)}'),
            Text('Szabad egyenleg: ${f(s.balance - s.reserved)}'),
            Text('Várható bevétel: ${f(s.expectedIncome)}'),
            Text('Várható kiadás: ${f(s.expectedExpense)}'),
            Text('$days napos előrejelzés: ${f(s.forecast)}'),
            if (s.forecast < 0)
              const Text('Figyelem: a tervezett egyenleg negatív.'),
            if (s.reserved > s.balance)
              const Text('Figyelem: a megtakarítási fedezet hiányos.'),
            if (s.expense > s.income)
              const Text('A havi kiadás meghaladja a bevételt.'),
            if (!widget.dashboard) ...[
              const Divider(),
              Text('Előző teljes hónap bevétele: ${f(s.previousIncome)}'),
              Text('Előző teljes hónap kiadása: ${f(s.previousExpense)}'),
              for (final e in s.categories.entries) ...[
                Text('${e.key}: ${f(e.value)}'),
                LinearProgressIndicator(
                  value: s.expense > 0
                      ? (e.value / s.expense).clamp(0.0, 1.0).toDouble()
                      : 0,
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
