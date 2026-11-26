import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  String currency = 'HUF';
  String change = '0';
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
    return repo.load(now, days);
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
        const Text('Pénznemenkénti összesítés • aktuális hónap'),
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
                          onSelected: (_) => setState(() => currency = c),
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
      return 'Szimulált egyenleg: ${Money.format((values[currency] ?? CurrencySummary()).simulate(Money.parse(change, currency)), currency)} $currency';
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
            Text('Havi eredmény: ${f(s.income - s.expense)}'),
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
