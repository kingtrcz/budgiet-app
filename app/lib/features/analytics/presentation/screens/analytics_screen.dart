import 'dart:async';

import '../../../../infrastructure/database/reference_exchange_rates.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/offline_tools.dart';
import '../../../../app/theme/app_theme.dart';

import '../../../../core/money/money.dart';
import '../../../accounts/presentation/providers/account_providers.dart';
import '../../../dashboard/presentation/widgets/onboarding_card.dart';
import '../../../demo/demo_data.dart' show demoScenarioName;
import '../../../planning/data/planning_repository.dart';
import '../../../transactions/presentation/providers/transaction_providers.dart';
import '../../data/insights.dart';
import '../../data/spending_estimate.dart';

final _reserveProvider = StreamProvider<Map<String, int>>((ref) {
  return OfflineTools(ref.watch(databaseProvider)).watchForecastReserves();
});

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
  bool showSimulation = false;
  bool hideBalance = false;
  int monthOffset = 0;
  String currency = 'HUF';
  String change = '0';
  String scenarioName = '';
  final events = <DatedChange>[];
  final protectedGoals = <String, Set<String>>{};
  int get reserve => ref.read(_reserveProvider).asData?.value[currency] ?? 0;
  Set<String> get selectedGoals => protectedGoals[currency] ?? const {};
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

  Future<void> compareSavedScenarios(CurrencySummary summary) async {
    final selectedCurrency = currency;
    final start = forecastStart;
    final horizon = days;
    final threshold = summary.protectedAmount(reserve, selectedGoals);
    try {
      final names = await tools.scenarioNames(selectedCurrency);
      if (!mounted || selectedCurrency != currency) {
        return;
      }
      if (names.length < 2) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ments két forgatókönyvet ebben a pénznemben.'),
          ),
        );
        return;
      }
      var first = names[0];
      var second = names[1];
      final selection = await showDialog<(String, String)>(
        context: context,
        builder: (dialog) => StatefulBuilder(
          builder: (dialog, update) => AlertDialog(
            title: const Text('Forgatókönyvek összehasonlítása'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final isFirst in [true, false])
                  DropdownButton<String>(
                    isExpanded: true,
                    value: isFirst ? first : second,
                    items: [
                      for (final name in names)
                        DropdownMenuItem(
                          value: name,
                          child: Text(name, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: (value) {
                      if (value == null) {
                        return;
                      }
                      update(() {
                        if (isFirst) {
                          first = value;
                        } else {
                          second = value;
                        }
                      });
                    },
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog),
                child: const Text('Mégse'),
              ),
              FilledButton(
                onPressed: first == second
                    ? null
                    : () => Navigator.pop(dialog, (first, second)),
                child: const Text('Összevetés'),
              ),
            ],
          ),
        ),
      );
      if (selection == null || !mounted) {
        return;
      }
      final results = <String, ForecastComparison>{};
      for (final name in [selection.$1, selection.$2]) {
        final scenario = await tools.restoreScenario(name, selectedCurrency);
        if (scenario == null) {
          throw StateError('A forgatókönyv már nem érhető el.');
        }
        results[name] = ForecastComparison(
          start: start,
          days: horizon,
          summary: summary,
          events: scenario,
        );
      }
      if (!mounted || selectedCurrency != currency) {
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text('Forgatókönyvek · $horizon nap'),
          content: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columns: [
                const DataColumn(label: Text('Mutató')),
                for (final name in results.keys) DataColumn(label: Text(name)),
              ],
              rows: [
                DataRow(
                  cells: [
                    const DataCell(Text('Záróegyenleg')),
                    for (final result in results.values)
                      DataCell(
                        Text(Money.display(result.simulated, selectedCurrency)),
                      ),
                  ],
                ),
                DataRow(
                  cells: [
                    const DataCell(Text('Legalacsonyabb egyenleg')),
                    for (final result in results.values)
                      DataCell(
                        Text(
                          Money.display(
                            result.lowest.simulated,
                            selectedCurrency,
                          ),
                        ),
                      ),
                  ],
                ),
                DataRow(
                  cells: [
                    DataCell(
                      Text(
                        'Napok ${Money.display(threshold, selectedCurrency)} alatt',
                      ),
                    ),
                    for (final result in results.values)
                      DataCell(Text(result.daysBelow(threshold).toString())),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Bezárás'),
            ),
          ],
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('A forgatókönyvek nem hasonlíthatók össze.'),
          ),
        );
      }
    }
  }

  late Future<Map<String, CurrencySummary>> data;
  Future<List<WealthPoint>>? wealth;
  Future<SpendingEstimate>? spendingEstimate;
  late final InsightsRepository repo;
  late DateTime forecastStart;
  @override
  void initState() {
    super.initState();
    repo = InsightsRepository(ref.read(databaseProvider));
    data = load();
    if (widget.dashboard) {
      unawaited(refreshReferenceOnOpen());
    }
  }

  Future<void> refreshReferenceOnOpen() async {
    final references = ReferenceExchangeRates(repo.db);
    try {
      if (await references.enabled &&
          mounted &&
          ref.read(demoControlsProvider) == null) {
        await references.refresh();
      }
    } catch (_) {
      // Cached or manual rates remain available if the feed cannot be reached.
    }
  }

  Future<Map<String, CurrencySummary>> load() async {
    final now = DateTime.now();
    forecastStart = now;
    if (!widget.dashboard) {
      wealth = repo.wealthHistory(now);
      spendingEstimate = estimateVariableSpending(repo.db, now);
    }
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

  Future<void> editSimulationEvent(int index) async {
    final original = events[index];
    final selectedCurrency = currency;
    var amount = Money.format(original.amount, selectedCurrency);
    var date = DateTime.parse(original.date);
    String? error;
    final today = DateUtils.dateOnly(DateTime.now());
    final lastDate = DateTime(today.year + 5, today.month, today.day);
    final result = await showDialog<DatedChange>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (dialog, update) => AlertDialog(
          title: const Text('Szimulált esemény szerkesztése'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: amount,
                  decoration: InputDecoration(
                    labelText: 'Összeg ($selectedCurrency)',
                    errorText: error,
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  onChanged: (value) => amount = value,
                ),
                TextButton(
                  onPressed: () async {
                    final initial = date.isBefore(today)
                        ? today
                        : date.isAfter(lastDate)
                        ? lastDate
                        : date;
                    final picked = await showDatePicker(
                      context: dialog,
                      initialDate: initial,
                      firstDate: today,
                      lastDate: lastDate,
                    );
                    if (dialog.mounted && picked != null) {
                      update(() => date = picked);
                    }
                  },
                  child: Text(PlanningRepository.day(date)),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Mégse'),
            ),
            FilledButton(
              onPressed: () {
                try {
                  final minor = Money.parse(amount, selectedCurrency);
                  Navigator.pop(
                    dialog,
                    DatedChange(PlanningRepository.day(date), minor),
                  );
                } on FormatException catch (exception) {
                  update(() => error = exception.message);
                }
              },
              child: const Text('Mentés'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || result == null || currency != selectedCurrency) {
      return;
    }
    final currentIndex = events.indexOf(original);
    if (currentIndex >= 0) {
      setState(() => events[currentIndex] = result);
    }
  }

  Future<void> editReserve() async {
    final selectedCurrency = currency;
    var value = Money.format(reserve, selectedCurrency);
    String? error;
    final result = await showDialog<int>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (dialog, update) => AlertDialog(
          title: const Text('Biztonsági tartalék'),
          content: TextFormField(
            initialValue: value,
            decoration: InputDecoration(
              labelText: 'Megőrzendő összeg ($selectedCurrency)',
              helperText: 'A 0 kikapcsolja a tartalékot.',
              errorText: error,
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (text) => value = text,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Mégse'),
            ),
            FilledButton(
              onPressed: () {
                try {
                  final amount = Money.parse(value, selectedCurrency);
                  if (amount < 0) {
                    throw const FormatException(
                      'A tartalék nem lehet negatív.',
                    );
                  }
                  Navigator.pop(dialog, amount);
                } on FormatException catch (exception) {
                  update(() => error = exception.message);
                }
              },
              child: const Text('Alkalmazás'),
            ),
          ],
        ),
      ),
    );
    if (mounted && result != null) {
      try {
        await tools.saveForecastReserve(selectedCurrency, result);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('A tartalék mentése sikertelen.')),
          );
        }
      }
    }
  }

  Future<void> suggestSimulationDate(int index, CurrencySummary summary) async {
    final original = events[index];
    final selectedCurrency = currency;
    final comparison = ForecastComparison(
      start: forecastStart,
      days: days,
      summary: summary,
      events: [
        for (var i = 0; i < events.length; i++)
          if (i != index) events[i],
      ],
    );
    final minimum = summary.protectedAmount(reserve, selectedGoals);
    final suggestion = comparison.earliestAffordableDate(
      -original.amount,
      reserve: minimum,
    );
    final requirement = minimum == 0
        ? 'a nap végi egyenleg legalább nulla'
        : 'megmarad a ${Money.display(minimum, selectedCurrency)} védett összeg';
    final apply = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Mikor fér bele?'),
        content: Text(
          suggestion == null
              ? 'A kiválasztott időszakban ezzel a kiadással nincs olyan '
                    'dátum, amellyel minden nap teljesül a feltétel, hogy $requirement.'
              : 'A legkorábbi javasolt dátum: $suggestion. '
                    'A rendszeres és a többi szimulált tétellel együtt '
                    'minden nap teljesül a feltétel, hogy $requirement.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Bezárás'),
          ),
          if (suggestion != null && suggestion != original.date)
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Dátum alkalmazása'),
            ),
        ],
      ),
    );
    if (!mounted ||
        apply != true ||
        suggestion == null ||
        currency != selectedCurrency) {
      return;
    }
    final currentIndex = events.indexOf(original);
    if (currentIndex >= 0) {
      setState(
        () => events[currentIndex] = DatedChange(suggestion, original.amount),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final demo = ref.watch(demoControlsProvider);
    if (!widget.dashboard) {
      ref.watch(_reserveProvider);
    }
    ref.listen(manualRatesProvider, (_, next) => refresh());
    ref.listen(referenceRateSettingsProvider, (_, next) => refresh());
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
            if (widget.dashboard)
              ExcludeSemantics(
                child: Image.asset(
                  'assets/brand/happy.png',
                  width: 48,
                  height: 48,
                  fit: BoxFit.contain,
                ),
              ),
            IconButton(
              tooltip: widget.dashboard
                  ? 'Áttekintés frissítése'
                  : 'Elemzések frissítése',
              onPressed: refresh,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Text(
            widget.dashboard
                ? 'Itt a pénzügyeid gyors áttekintése.'
                : 'Áttekintés és tervezés a rögzített adataid alapján.',
            style: const TextStyle(color: AppTheme.muted),
          ),
        ),
        Card(
          child: Row(
            children: [
              IconButton(
                tooltip: 'Előző hónap',
                onPressed: () {
                  monthOffset--;
                  refresh();
                },
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  monthLabel(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                tooltip: 'Következő hónap',
                onPressed: monthOffset == 0
                    ? null
                    : () {
                        monthOffset++;
                        refresh();
                      },
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Az egyenleg és az előrejelzés a jelenlegi állapotot mutatja.',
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
                if (widget.dashboard) ...[
                  dashboardBalance(values),
                  if (values.isEmpty) OnboardingCard(db: repo.db),
                  if (values.isNotEmpty) dashboardMonth(values),
                ] else ...[
                  if (values.isEmpty) const Text('Még nincs pénzügyi adat.'),
                  if (snapshot.connectionState == ConnectionState.done)
                    monthlyReview(values),
                  wealthCard(),
                  spendingEstimateCard(),
                  FutureBuilder<String>(
                    future: combined(values),
                    builder: (context, snap) => Text(
                      snap.hasError
                          ? 'Átváltási hiba'
                          : snap.data ?? 'Összesítés…',
                    ),
                  ),
                  if (values.isNotEmpty)
                    Card(
                      child: ExpansionTile(
                        title: const Text('Pénznemenkénti elemzés'),
                        children: [
                          for (final entry in values.entries)
                            summary(entry.key, entry.value),
                        ],
                      ),
                    ),
                ],
                if (widget.dashboard)
                  FutureBuilder<List<String>>(
                    future: tools.alerts(DateTime.now()),
                    builder: (context, snap) {
                      final messages = snap.data ?? const <String>[];
                      if (messages.isEmpty) {
                        return const SizedBox.shrink();
                      }
                      return Card(
                        color: AppTheme.note,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                              child: Text(
                                'Következő teendők',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            for (final message in messages)
                              ListTile(
                                title: Text(message),
                                leading: const Icon(
                                  Icons.notifications_outlined,
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                if (widget.dashboard)
                  FutureBuilder<List<Widget>>(
                    future: planningCards(),
                    builder: (context, snap) => snap.hasError
                        ? const Text('A tervezési adatok nem tölthetők be.')
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children:
                                snap.data ?? [const LinearProgressIndicator()],
                          ),
                  ),
                if (widget.dashboard && values.isNotEmpty)
                  Card(
                    child: ExpansionTile(
                      title: const Text('Pénzügyi részletek'),
                      children: [
                        for (final entry in values.entries)
                          summary(entry.key, entry.value),
                      ],
                    ),
                  ),
                if (!widget.dashboard) ...[
                  if (snapshot.connectionState == ConnectionState.done) ...[
                    accountForecastCard(values),
                  ],
                  const Divider(),
                  Card(
                    child: ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.auto_graph),
                      ),
                      title: const Text('Mi történne, ha…?'),
                      subtitle: const Text('Pénzügyi forgatókönyvek'),
                      trailing: Icon(
                        showSimulation ? Icons.expand_less : Icons.expand_more,
                      ),
                      onTap: () =>
                          setState(() => showSimulation = !showSimulation),
                    ),
                  ),
                  if (showSimulation) ...[
                    if (demo != null)
                      TextButton(
                        onPressed: () async {
                          final sample = await tools.restoreScenario(
                            demoScenarioName,
                            'HUF',
                          );
                          if (mounted && sample != null) {
                            setState(() {
                              currency = 'HUF';
                              events
                                ..clear()
                                ..addAll(sample);
                            });
                          }
                        },
                        child: const Text(
                          'Monitorvásárlás mintaterv betöltése',
                        ),
                      ),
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
                      child: Text(
                        'Kiválasztott dátum: ${PlanningRepository.day(eventDate)}',
                      ),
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
                            const SnackBar(
                              content: Text('Érvénytelen összeg.'),
                            ),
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
                        trailing: PopupMenuButton<String>(
                          tooltip: 'Esemény műveletei',
                          onSelected: (action) async {
                            switch (action) {
                              case 'edit':
                                await editSimulationEvent(i);
                              case 'suggest':
                                await suggestSimulationDate(
                                  i,
                                  values[currency] ?? CurrencySummary(),
                                );
                              case 'delete':
                                setState(() => events.removeAt(i));
                            }
                          },
                          itemBuilder: (_) => [
                            const PopupMenuItem(
                              value: 'edit',
                              child: Text('Szerkesztés'),
                            ),
                            if (events[i].amount < 0 &&
                                snapshot.connectionState ==
                                    ConnectionState.done)
                              const PopupMenuItem(
                                value: 'suggest',
                                child: Text('Mikor fér bele?'),
                              ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: Text('Törlés'),
                            ),
                          ],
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
                          onPressed:
                              snapshot.connectionState == ConnectionState.done
                              ? () => compareSavedScenarios(
                                  values[currency] ?? CurrencySummary(),
                                )
                              : null,
                          child: const Text('Mentett tervek összevetése'),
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
                    if (snapshot.connectionState == ConnectionState.done)
                      simulationCard(values[currency] ?? CurrencySummary())
                    else
                      const LinearProgressIndicator(),
                    const Text(
                      'A szimuláció nem módosítja a pénzügyi adatokat.',
                    ),
                  ],
                ],
              ],
            );
          },
        ),
      ],
    );
  }

  Widget dashboardBalance(Map<String, CurrencySummary> values) => Card(
    color: AppTheme.forest,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Aktuális egyenleg',
                  style: TextStyle(color: Colors.white70),
                ),
              ),
              IconButton(
                tooltip: hideBalance
                    ? 'Kártyaegyenleg mutatása'
                    : 'Kártyaegyenleg elrejtése',
                color: Colors.white,
                icon: Icon(
                  hideBalance
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
                onPressed: () => setState(() => hideBalance = !hideBalance),
              ),
            ],
          ),
          if (values.isEmpty)
            const Text(
              'Még nincs egyenleg',
              style: TextStyle(color: Colors.white),
            ),
          for (final entry in values.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                hideBalance
                    ? '${entry.key} ••••••'
                    : Money.display(entry.value.balance, entry.key),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: entry.key == values.keys.first ? 34 : 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          if (!hideBalance && values.length > 1)
            FutureBuilder<String>(
              future: combined(values),
              builder: (context, snapshot) => Text(
                snapshot.hasError
                    ? 'Átváltási hiba'
                    : snapshot.data ?? 'Összesítés…',
                style: const TextStyle(color: Colors.white70),
              ),
            ),
        ],
      ),
    ),
  );

  Widget dashboardMonth(Map<String, CurrencySummary> values) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(monthLabel(), style: Theme.of(context).textTheme.titleMedium),
          for (final entry in values.entries) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 20,
              runSpacing: 4,
              children: [
                Text(
                  '${Money.display(entry.value.income, entry.key)} bevétel',
                  style: const TextStyle(
                    color: AppTheme.income,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${Money.display(entry.value.expense, entry.key)} nettó kiadás',
                  style: const TextStyle(
                    color: AppTheme.expense,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    ),
  );

  Future<List<Widget>> planningCards() async {
    final planning = PlanningRepository(repo.db);
    final today = PlanningRepository.day(DateTime.now());
    final budgets = (await repo.db.select(repo.db.budgets).get()).where(
      (b) =>
          b.startDate.compareTo(today) <= 0 && b.endDate.compareTo(today) >= 0,
    );
    final goals = await repo.db.select(repo.db.savingsGoals).get();
    final allocations = await repo.db.select(repo.db.goalAllocations).get();
    final exchanges = await planning.goalExchanges();
    final budgetCards = <Widget>[];
    final goalCards = <Widget>[];
    for (final b in budgets) {
      final usage = await planning.budgetUsage(b);
      final spent = usage.actualMinor;
      budgetCards.add(
        spent == null
            ? ListTile(
                title: Text(b.name),
                subtitle: Text(
                  'Hiányzó árfolyam: ${usage.missingActualCurrencies.join(', ')} → ${b.currencyCode}',
                ),
              )
            : progressCard(
                b.name,
                spent,
                b.amountMinor,
                b.currencyCode,
                Icons.account_balance_wallet,
              ),
      );
    }
    for (final g in goals) {
      if (await planning.isGoalClosed(g.id)) {
        continue;
      }
      final saved = allocations
          .where((a) => a.goalId == g.id)
          .fold<int>(
            0,
            (sum, a) => sum + (exchanges[a.id]?.targetMinor ?? a.amountMinor),
          );
      goalCards.add(
        progressCard(g.name, saved, g.targetMinor, g.currencyCode, Icons.flag),
      );
    }
    return [
      const SizedBox(height: 16),
      const Text(
        'Költségkeretek',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
      if (budgetCards.isEmpty) const Text('Még nincs aktív költségkeret.'),
      ...budgetCards,
      const SizedBox(height: 16),
      const Text(
        'Megtakarítási célok',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
      if (goalCards.isEmpty) const Text('Még nincs aktív megtakarítási cél.'),
      ...goalCards,
    ];
  }

  Widget progressCard(
    String name,
    int actual,
    int target,
    String currency,
    IconData icon,
  ) {
    final ratio = target > 0 ? actual / target : 0.0;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: const Color(0xFFE4F0DC),
              child: Icon(icon, color: AppTheme.forest),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '${Money.format(actual, currency)} / ${Money.format(target, currency)} $currency',
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: ratio.clamp(0.0, 1.0).toDouble(),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text('${(ratio * 100).round()}%'),
          ],
        ),
      ),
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
    return 'Átváltott nettó egyenleg: ${Money.format(total, target)} $target';
  }

  Widget accountForecastCard(Map<String, CurrencySummary> values) {
    final accounts = [
      for (final summary in values.values) ...summary.accountForecasts.values,
    ];
    return Card(
      child: ExpansionTile(
        title: const Text('Számlaszintű előrejelzés'),
        subtitle: Text('$days nap · a rögzített rendszeres tételek alapján'),
        children: [
          for (final account in accounts)
            accountForecastRow(account, account.project(forecastStart, days)),
          if (accounts.isEmpty)
            const ListTile(title: Text('Nincs aktív számla.')),
          if (values.values.any(
            (summary) => summary.accountForecasts.length >= 2,
          ))
            TextButton(
              onPressed: () => previewAccountTransfer(accounts),
              child: const Text('Átvezetés kipróbálása'),
            ),
        ],
      ),
    );
  }

  Widget accountForecastRow(
    AccountForecast account,
    ForecastComparison forecast,
  ) {
    final shortfall = forecast.firstShortfall;
    return ListTile(
      title: Text(account.name),
      subtitle: Text(
        shortfall == null
            ? 'Legalacsonyabb nap végi egyenleg: '
                  '${Money.display(forecast.lowest.simulated, account.currency)}'
            : '${shortfall.date}: ${Money.display(-shortfall.simulated, account.currency)} hiány',
      ),
      trailing: Text(Money.display(forecast.simulated, account.currency)),
    );
  }

  Future<void> previewAccountTransfer(List<AccountForecast> accounts) async {
    final candidates = accounts
        .where(
          (account) => accounts.any(
            (other) =>
                other.id != account.id && other.currency == account.currency,
          ),
        )
        .toList();
    if (candidates.isEmpty) {
      return;
    }
    final start = DateUtils.dateOnly(forecastStart);
    final horizon = days;
    final end = DateTime(start.year, start.month, start.day + horizon);
    var source = candidates.first;
    var target = candidates.firstWhere(
      (a) => a.id != source.id && a.currency == source.currency,
    );
    var date = start;
    var amount = '';
    String? error;
    (ForecastComparison, ForecastComparison)? result;
    await showDialog<void>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (dialog, update) => AlertDialog(
          title: const Text('Átvezetés kipróbálása'),
          content: SingleChildScrollView(
            child: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButton<AccountForecast>(
                    isExpanded: true,
                    value: source,
                    items: [
                      for (final account in candidates)
                        DropdownMenuItem(
                          value: account,
                          child: Text('Forrás: ${account.name}'),
                        ),
                    ],
                    onChanged: (value) {
                      if (value == null) {
                        return;
                      }
                      update(() {
                        source = value;
                        target = candidates.firstWhere(
                          (a) =>
                              a.id != source.id &&
                              a.currency == source.currency,
                        );
                        result = null;
                      });
                    },
                  ),
                  DropdownButton<AccountForecast>(
                    isExpanded: true,
                    value: target,
                    items: [
                      for (final account in candidates)
                        if (account.id != source.id &&
                            account.currency == source.currency)
                          DropdownMenuItem(
                            value: account,
                            child: Text('Cél: ${account.name}'),
                          ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        update(() {
                          target = value;
                          result = null;
                        });
                      }
                    },
                  ),
                  TextField(
                    decoration: InputDecoration(
                      labelText: 'Összeg (${source.currency})',
                      errorText: error,
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (value) => update(() {
                      amount = value;
                      error = null;
                      result = null;
                    }),
                  ),
                  TextButton(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: dialog,
                        firstDate: start,
                        lastDate: end,
                        initialDate: date,
                      );
                      if (dialog.mounted && picked != null) {
                        update(() {
                          date = picked;
                          result = null;
                        });
                      }
                    },
                    child: Text(PlanningRepository.day(date)),
                  ),
                  if (result != null) ...[
                    const Text('Várható egyenlegek az átvezetés után'),
                    accountForecastRow(source, result!.$1),
                    accountForecastRow(target, result!.$2),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Bezárás'),
            ),
            FilledButton(
              onPressed: () {
                try {
                  final value = Money.parse(amount, source.currency);
                  if (value <= 0) {
                    throw const FormatException('Pozitív összeg szükséges.');
                  }
                  final day = PlanningRepository.day(date);
                  update(() {
                    error = null;
                    result = (
                      source.project(
                        start,
                        horizon,
                        transfer: DatedChange(day, -value),
                      ),
                      target.project(
                        start,
                        horizon,
                        transfer: DatedChange(day, value),
                      ),
                    );
                  });
                } on FormatException catch (exception) {
                  update(() => error = exception.message);
                }
              },
              child: const Text('Kiszámítás'),
            ),
          ],
        ),
      ),
    );
  }

  Widget monthlyReview(Map<String, CurrencySummary> values) => Card(
    child: ExpansionTile(
      title: Text('Havi pénzügyi áttekintés · ${monthLabel()}'),
      subtitle: const Text('Bevételek, nettó kiadások és havi változások'),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (values.isEmpty) const Text('Még nincs rögzített pénzügyi adat.'),
        for (final entry in values.entries) ...[
          const Divider(),
          Text(entry.key, style: Theme.of(context).textTheme.titleMedium),
          simulationAmount(
            'Bevétel',
            Money.display(entry.value.income, entry.key),
          ),
          simulationAmount(
            'Nettó kiadás',
            Money.display(entry.value.expense, entry.key),
          ),
          simulationAmount(
            'Nettó pénzforgalom',
            Money.display(entry.value.netCashFlow, entry.key),
          ),
          simulationAmount('Megtakarítási ráta', savingsRateLabel(entry.value)),
          if (monthOffset == 0)
            const Text(
              'A folyó hónap értékei a mai napig tartanak, az előző hónap teljes.',
            ),
          ...categoryChanges(entry.key, entry.value),
        ],
      ],
    ),
  );

  String savingsRateLabel(CurrencySummary summary) {
    final rate = summary.savingsRateBasisPoints;
    if (rate == null) {
      return '–';
    }
    final absolute = rate.abs();
    final decimals = (absolute % 100).toString().padLeft(2, '0');
    return '${rate < 0 ? '−' : ''}${absolute ~/ 100},$decimals%';
  }

  List<Widget> categoryChanges(String code, CurrencySummary summary) {
    final changes =
        {
            for (final name in {
              ...summary.categories.keys,
              ...summary.previousCategories.keys,
            })
              name:
                  (summary.categories[name] ?? 0) -
                  (summary.previousCategories[name] ?? 0),
          }.entries.where((entry) => entry.value != 0).toList()
          ..sort((a, b) => b.value.abs().compareTo(a.value.abs()));
    if (changes.isEmpty) {
      return [];
    }
    return [
      const SizedBox(height: 8),
      const Text('Legnagyobb kiadásváltozások az előző hónaphoz képest'),
      for (final entry in changes.take(3))
        simulationAmount(
          entry.key,
          '${entry.value > 0 ? '+' : ''}${Money.display(entry.value, code)}',
        ),
    ];
  }

  Widget spendingEstimateCard() => Card(
    child: ExpansionTile(
      title: const Text('Változó kiadások havi becslése'),
      subtitle: const Text('A következő hónap tervezéséhez'),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FutureBuilder<SpendingEstimate>(
          future: spendingEstimate,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Text('A költési becslés nem tölthető be.');
            }
            final estimate = snapshot.data;
            if (estimate == null) {
              return const LinearProgressIndicator();
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Felhasznált időszak: ${estimate.start} – ${estimate.end}',
                ),
                const Text(
                  'Három lezárt hónap átlaga, pénznemenként. '
                  'A rendszeres tételek külön szerepelnek az egyenleg-előrejelzésben.',
                ),
                if (estimate.byCurrency.isEmpty)
                  const Text(
                    'A becsléshez legalább három lezárt hónapnyi számlaelőzmény szükséges.',
                  ),
                if (estimate.byCurrency.isNotEmpty &&
                    estimate.insufficientHistory.isNotEmpty)
                  Text(
                    'Elégtelen előzmény: '
                    '${(estimate.insufficientHistory.toList()..sort()).join(', ')}.',
                  ),
                for (final currency in estimate.byCurrency.entries) ...[
                  const Divider(),
                  Text(
                    currency.key,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (currency.value.isEmpty)
                    Text(
                      'Rögzített változó költés: ${Money.display(0, currency.key)}',
                    ),
                  for (final category in currency.value.entries)
                    simulationAmount(
                      category.key,
                      Money.display(category.value, currency.key),
                    ),
                ],
              ],
            );
          },
        ),
      ],
    ),
  );

  Widget wealthCard() => Card(
    child: ExpansionTile(
      title: const Text('Nettó vagyon alakulása'),
      subtitle: const Text('Hat hónap · pénznemenként'),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'A rögzített tételekből számolt hónap végi egyenlegek. '
          'A folyó hónap a mai napig tart.',
        ),
        FutureBuilder<List<WealthPoint>>(
          future: wealth,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Text('A vagyon alakulása nem tölthető be.');
            }
            final points = snapshot.data;
            if (points == null) {
              return const LinearProgressIndicator();
            }
            if (points.every((point) => point.balances.isEmpty)) {
              return const Text('Még nincs megjeleníthető egyenleg.');
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final point in points.reversed)
                  if (point.balances.isNotEmpty) ...[
                    const Divider(),
                    Text(PlanningRepository.day(point.date)),
                    for (final entry in point.balances.entries)
                      simulationAmount(
                        entry.key,
                        Money.display(entry.value, entry.key),
                      ),
                  ],
              ],
            );
          },
        ),
      ],
    ),
  );

  Widget simulationCard(CurrencySummary summary) {
    final result = ForecastComparison(
      start: forecastStart,
      days: days,
      summary: summary,
      events: events,
    );
    final minimum = summary.protectedAmount(reserve, selectedGoals);
    final spendingLimit = result.maxAdditionalExpense(
      eventDate,
      reserve: minimum,
    );
    final protectedGoalAmount = summary.protectedGoalAmount(selectedGoals);
    final reserveGap = minimum - result.lowest.simulated;
    final firstShortfall = result.firstShortfall;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '$days napos előrejelzés · ${PlanningRepository.day(result.end)}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            simulationAmount(
              'Alap-előrejelzés',
              Money.display(result.baseline, currency),
            ),
            simulationAmount(
              'Szimulált egyenleg',
              Money.display(result.simulated, currency),
              color: result.simulated < 0 ? scheme.error : null,
            ),
            const Divider(),
            simulationAmount(
              'Különbség',
              signedSimulationAmount(result.difference),
            ),
            const Divider(),
            Text(
              'Mennyit költhetek ezen a napon?',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            simulationAmount(
              PlanningRepository.day(eventDate),
              spendingLimit == null
                  ? 'Időszakon kívül'
                  : Money.display(spendingLimit, currency),
            ),
            Text(
              spendingLimit == null
                  ? 'A fenti dátumválasztóval válassz napot az előrejelzési időszakban.'
                  : 'Ennyi további egyszeri kiadás fér bele a kiválasztott naptól '
                        'az időszak végéig, a nap végi egyenlegek alapján. '
                        'A már hozzáadott tételek szerepelnek a számításban.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Biztonsági tartalék'),
              subtitle: Text(Money.display(reserve, currency)),
              trailing: const Icon(Icons.edit_outlined),
              onTap: editReserve,
            ),
            if (summary.goalReservations.values.any((amount) => amount > 0))
              ExpansionTile(
                title: const Text('Megőrzendő megtakarítási foglalások'),
                subtitle: Text(Money.display(protectedGoalAmount, currency)),
                tilePadding: EdgeInsets.zero,
                children: [
                  for (final entry in summary.goalReservations.entries)
                    if (entry.value > 0)
                      CheckboxListTile(
                        title: Text(summary.goalNames[entry.key] ?? entry.key),
                        subtitle: Text(Money.display(entry.value, currency)),
                        value: selectedGoals.contains(entry.key),
                        onChanged: (checked) => setState(() {
                          final goals = protectedGoals.putIfAbsent(
                            currency,
                            () => {},
                          );
                          if (checked == true) {
                            goals.add(entry.key);
                          } else {
                            goals.remove(entry.key);
                          }
                        }),
                      ),
                ],
              ),
            if (minimum > 0) ...[
              simulationAmount(
                'Védett összeg',
                Money.display(minimum, currency),
              ),
              if (reserve > 0 && protectedGoalAmount > 0)
                const Text(
                  'A célfoglalások beleszámítanak a tartalékba. '
                  'A két összeg közül a nagyobb marad védve.',
                ),
            ],
            if (minimum > 0 && reserveGap > 0)
              Text(
                '${result.lowest.date}: a várható nap végi egyenleg '
                '${Money.display(reserveGap, currency)} összeggel a védett szint alatt van.',
                style: TextStyle(color: scheme.error),
              ),
            ExpansionTile(
              key: const PageStorageKey<String>(
                'simulation-forecast-breakdown',
              ),
              tilePadding: EdgeInsets.zero,
              title: const Text('Hogyan számoltuk?'),
              expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                simulationAmount(
                  'Jelenlegi egyenleg',
                  Money.display(summary.balance, currency),
                ),
                simulationAmount(
                  'Várható bevételek',
                  signedSimulationAmount(summary.expectedIncome),
                ),
                simulationAmount(
                  'Rendszeres kiadások fennmaradó összege',
                  signedSimulationAmount(-summary.expectedExpense),
                ),
                const Divider(),
                simulationAmount(
                  'Alap-előrejelzés',
                  Money.display(result.baseline, currency),
                ),
                simulationAmount(
                  'Szimulált események nettó hatása',
                  signedSimulationAmount(result.difference),
                ),
                simulationAmount(
                  'Szimulált egyenleg',
                  Money.display(result.simulated, currency),
                  color: result.simulated < 0 ? scheme.error : null,
                ),
              ],
            ),
            if (firstShortfall != null)
              Text(
                'Első várható nap végi hiány: ${firstShortfall.date} · '
                '${Money.display(-firstShortfall.simulated, currency)}',
                style: TextStyle(color: scheme.error),
              ),
            ExpansionTile(
              key: const PageStorageKey<String>('simulation-timeline'),
              tilePadding: EdgeInsets.zero,
              title: const Text('Várható egyenleg dátum szerint'),
              subtitle: Text(
                'Legalacsonyabb nap végi egyenleg: '
                '${Money.display(result.lowest.simulated, currency)} · '
                '${result.lowest.date}',
              ),
              expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Az aznapi tételek összevont, nap végi egyenlege látszik. '
                  'Azonos napi vásárlás előtt ellenőrizd, hogy a jóváírás már megérkezett-e.',
                ),
                for (final day in result.timeline)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(day.date),
                    subtitle: Text(
                      'Rendszeres tételek: ${signedSimulationAmount(day.planned)}\n'
                      'Szimulált tételek: ${signedSimulationAmount(day.hypothetical)}\n'
                      'Alap-egyenleg: ${Money.display(day.baseline, currency)}',
                    ),
                    isThreeLine: true,
                    trailing: Text(
                      Money.display(day.simulated, currency),
                      style: TextStyle(
                        color: day.simulated < 0 ? scheme.error : null,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            if (result.includedEvents < events.length) ...[
              const SizedBox(height: 8),
              Text(
                '${events.length - result.includedEvents} esemény az '
                'előrejelzési időszakon kívül esik.',
              ),
            ],
          ],
        ),
      ),
    );
  }

  String signedSimulationAmount(int amount) =>
      '${amount > 0 ? '+' : ''}${Money.display(amount, currency)}';

  Widget simulationAmount(String label, String amount, {Color? color}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Text(label)),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                amount,
                textAlign: TextAlign.end,
                style: TextStyle(fontWeight: FontWeight.bold, color: color),
              ),
            ),
          ],
        ),
      );

  Widget metric(String label, String value, Color color, Color background) =>
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              color == AppTheme.income
                  ? Icons.arrow_upward
                  : Icons.arrow_downward,
              color: color,
              size: 20,
            ),
            const SizedBox(height: 6),
            Text(label, style: TextStyle(color: color)),
            Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      );

  double chartRatio(int amount, CurrencySummary s) {
    final max = [
      s.income,
      s.expense,
      s.previousIncome,
      s.previousExpense,
    ].map((n) => n.abs()).fold<int>(0, (a, b) => a > b ? a : b);
    return max == 0 ? 0 : amount.abs() / max;
  }

  String monthLabel() {
    const months = [
      'január',
      'február',
      'március',
      'április',
      'május',
      'június',
      'július',
      'augusztus',
      'szeptember',
      'október',
      'november',
      'december',
    ];
    final now = DateTime.now();
    final date = DateTime(now.year, now.month + monthOffset);
    return '${date.year}. ${months[date.month - 1]}';
  }

  Widget summary(String c, CurrencySummary s) {
    String f(int n) => Money.display(n, c);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(c, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: metric(
                    'Bevétel',
                    f(s.income),
                    AppTheme.income,
                    const Color(0xFFEAF5EB),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: metric(
                    'Nettó kiadás',
                    f(s.expense),
                    AppTheme.expense,
                    const Color(0xFFFCEEEE),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (widget.dashboard)
              for (final entry in <String, int>{
                'Időszaki eredmény': s.income - s.expense,
                'Lefoglalt összeg': s.reserved,
                'Szabad egyenleg': s.balance - s.reserved,
                'Várható bevétel': s.expectedIncome,
                'Várható kiadás': s.expectedExpense,
                '$days napos előrejelzés': s.forecast,
              }.entries)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Expanded(child: Text(entry.key)),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          f(entry.value),
                          textAlign: TextAlign.end,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
            if (!widget.dashboard) ...[
              const SizedBox(height: 16),
              Text('Jelenlegi egyenleg: ${f(s.balance)}'),
              Text('$days napos várható egyenleg: ${f(s.forecast)}'),
              const SizedBox(height: 12),
              const Text(
                'Bevételek és kiadások összehasonlítása',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              for (final item in [
                ('Előző havi bevétel', s.previousIncome, AppTheme.income),
                ('Időszaki bevétel', s.income, AppTheme.income),
                (
                  'Előző havi nettó kiadás',
                  s.previousExpense,
                  AppTheme.expense,
                ),
                ('Időszaki nettó kiadás', s.expense, AppTheme.expense),
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${item.$1} · ${f(item.$2)}'),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        value: chartRatio(item.$2, s),
                        color: item.$3,
                        minHeight: 10,
                      ),
                    ],
                  ),
                ),
            ],
            if (s.forecast < 0 ||
                s.reserved > s.balance ||
                s.expense > s.income ||
                s.expectedExpense > s.balance - s.reserved + s.expectedIncome)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(top: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF6DE),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.asset(
                        'assets/brand/thinking.png',
                        width: 52,
                        height: 52,
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Budgiet tippjei',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          if (s.forecast < 0)
                            const Text(
                              'A tervezett egyenleg negatív. Ellenőrizd a közelgő kiadásokat.',
                            ),
                          if (s.reserved > s.balance)
                            const Text('A megtakarítási fedezet hiányos.'),
                          if (s.expense > s.income)
                            const Text(
                              'A havi kiadás meghaladja a bevételt. Vizsgáld át a legnagyobb kiadási kategóriákat.',
                            ),
                          if (s.expectedExpense >
                              s.balance - s.reserved + s.expectedIncome)
                            const Text(
                              'A várható kötelezettségek meghaladják a szabad fedezetet.',
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            if (!widget.dashboard) ...[
              const Divider(),
              const Text(
                'Kiadások kategóriánként',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              if (s.categories.values.any((v) => v > 0))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 130,
                        height: 130,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _CategoryRing(
                                  s.categories.values
                                      .where((v) => v > 0)
                                      .toList(),
                                ),
                              ),
                            ),
                            const Text(
                              'Kiadások',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final (i, e)
                                in s.categories.entries
                                    .where((e) => e.value > 0)
                                    .indexed)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 10,
                                      height: 10,
                                      decoration: BoxDecoration(
                                        color:
                                            _CategoryRing.colors[i %
                                                _CategoryRing.colors.length],
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        e.key,
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                    ),
                                    Text(
                                      '${(100 * e.value / s.categories.values.where((v) => v > 0).fold<int>(0, (a, b) => a + b)).round()}%',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              if (s.categories.values.any((v) => v < 0))
                const Text(
                  'A kördiagram csak a pozitív nettó kategóriaösszegeket mutatja.',
                ),
              const SizedBox(height: 12),
              const Text(
                'Egyenleg: jelenlegi és várható',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(
                height: 100,
                width: double.infinity,
                child: CustomPaint(
                  painter: _BalanceProjection(s.balance, s.forecast),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Most: ${f(s.balance)}'),
                  Flexible(
                    child: Text(
                      '$days nap: ${f(s.forecast)}',
                      textAlign: TextAlign.end,
                    ),
                  ),
                ],
              ),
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

class _CategoryRing extends CustomPainter {
  _CategoryRing(this.values);
  final List<int> values;
  static const colors = [
    AppTheme.forest,
    AppTheme.budgie,
    AppTheme.sky,
    AppTheme.feather,
    Color(0xFF64748B),
    Color(0xFF9C6ADE),
  ];
  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<int>(0, (a, b) => a + b);
    if (total <= 0) {
      return;
    }
    final rect = Rect.fromLTWH(14, 14, size.width - 28, size.height - 28);
    var start = -1.5707963267948966;
    for (var i = 0; i < values.length; i++) {
      final sweep = 6.283185307179586 * values[i] / total;
      canvas.drawArc(
        rect,
        start,
        sweep,
        false,
        Paint()
          ..color = colors[i % colors.length]
          ..style = PaintingStyle.stroke
          ..strokeWidth = 22,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _CategoryRing oldDelegate) => true;
}

class _BalanceProjection extends CustomPainter {
  _BalanceProjection(this.current, this.projected);
  final int current, projected;
  @override
  void paint(Canvas canvas, Size size) {
    final low = [0, current, projected].reduce((a, b) => a < b ? a : b);
    final high = [0, current, projected].reduce((a, b) => a > b ? a : b);
    final span = high == low ? 1 : high - low;
    double y(int n) => 12 + (high - n) / span * (size.height - 24);
    canvas.drawLine(
      Offset(8, y(0)),
      Offset(size.width - 8, y(0)),
      Paint()
        ..color = const Color(0xFFD5E0D9)
        ..strokeWidth = 1,
    );
    final a = Offset(12, y(current));
    final b = Offset(size.width - 12, y(projected));
    final paint = Paint()
      ..color = (projected < 0 ? AppTheme.expense : AppTheme.forest)
      ..strokeWidth = 3;
    canvas.drawLine(a, b, paint);
    canvas.drawCircle(a, 4, paint);
    canvas.drawCircle(b, 4, paint);
  }

  @override
  bool shouldRepaint(covariant _BalanceProjection oldDelegate) =>
      current != oldDelegate.current || projected != oldDelegate.projected;
}
