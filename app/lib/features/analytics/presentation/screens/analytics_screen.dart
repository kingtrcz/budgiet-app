import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/offline_tools.dart';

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
  final events = <DatedChange>[];
  DateTime eventDate = DateTime.now();
  late final tools = OfflineTools(repo.db);
  Future<void> saveScenario() async {
    if (scenarioName.trim().isEmpty) {
      return;
    }
    await tools.saveScenario(scenarioName, currency, events);
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Forgatókönyv mentve.')));
    }
  }

  Future<void> restoreScenario() async {
    final restored = await tools.restoreScenario(scenarioName, currency);
    if (!mounted || restored == null) {
      return;
    }
    setState(() {
      events.clear();
      events.addAll(restored);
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
                FutureBuilder<String>(
                  future: combined(values),
                  builder: (context, snap) => Text(
                    snap.hasError
                        ? 'Átváltási hiba'
                        : snap.data ?? 'Összesítés…',
                  ),
                ),
                if (widget.dashboard)
                  FutureBuilder<List<String>>(
                    future: tools.alerts(DateTime.now()),
                    builder: (context, snap) => Column(
                      children: [
                        for (final message in snap.data ?? <String>[])
                          ListTile(
                            title: Text(message),
                            leading: const Icon(Icons.warning),
                          ),
                      ],
                    ),
                  ),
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
                    onPressed: () async {
                      final now = DateTime.now();
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: eventDate,
                        firstDate: DateTime(now.year, now.month, now.day),
                        lastDate: DateTime(now.year + 5),
                      );
                      if (mounted && picked != null) {
                        setState(() {
                          eventDate = picked;
                        });
                      }
                    },
                    child: Text('Dátum: ${PlanningRepository.day(eventDate)}'),
                  ),
                  TextButton(
                    onPressed: () {
                      try {
                        final amount = Money.parse(change, currency);
                        setState(() {
                          events.add(
                            DatedChange(
                              PlanningRepository.day(eventDate),
                              amount,
                            ),
                          );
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
                        '${events[i].date}: ${Money.format(events[i].amount, currency)} $currency',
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
                      TextButton(
                        onPressed: () async {
                          await tools.deleteScenario(scenarioName, currency);
                          if (mounted) {
                            setState(events.clear);
                          }
                        },
                        child: const Text('Törlés'),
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

  Future<String> combined(Map<String, CurrencySummary> values) async {
    final settings = await repo.db.select(repo.db.userSettings).get();
    final target =
        settings.where((r) => r.key == 'currency').firstOrNull?.value ?? 'HUF';
    var total = 0;
    for (final e in values.entries) {
      final amount = await tools.converted(e.value.balance, e.key, target);
      if (amount == null) {
        return 'Egységes összesítés: hiányzó ${e.key}/$target árfolyam.';
      }
      total += amount;
    }
    return 'Átváltott nettó egyenleg (manuális árfolyam): ${Money.format(total, target)} $target';
  }

  String simulation(Map<String, CurrencySummary> values) {
    try {
      return 'Szimulált egyenleg: ${Money.format((values[currency] ?? CurrencySummary()).simulate(events.where((e) => e.date.compareTo(PlanningRepository.day(DateTime.now().add(Duration(days: days)))) <= 0 && e.date.compareTo(PlanningRepository.day(DateTime.now())) >= 0).fold<int>(0, (a, b) => a + b.amount)), currency)} $currency';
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
              const Text(
                'A havi kiadás meghaladja a bevételt. Vizsgáld át a legnagyobb kiadási kategóriákat.',
              ),
            if (s.expectedExpense > s.balance - s.reserved + s.expectedIncome)
              const Text(
                'A várható kötelezettségek meghaladják a szabad fedezetet.',
              ),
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
