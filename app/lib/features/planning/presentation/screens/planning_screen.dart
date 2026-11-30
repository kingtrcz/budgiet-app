import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/money/money.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../infrastructure/database/app_database.dart';
import '../../../accounts/presentation/providers/account_providers.dart';
import '../../../accounts/data/account_repository.dart';
import '../../../analytics/data/insights.dart';
import '../../../transactions/presentation/providers/transaction_providers.dart';
import '../../data/planning_repository.dart';
import '../../data/monthly_plan.dart';

enum PlanningSection {
  calendar('Naptár', Icons.calendar_month_outlined),
  budgets('Keretek', Icons.account_balance_wallet_outlined),
  goals('Célok', Icons.flag_outlined),
  recurring('Rendszeres', Icons.event_repeat);

  const PlanningSection(this.label, this.icon);
  final String label;
  final IconData icon;
}

class PlanningScreen extends ConsumerStatefulWidget {
  const PlanningScreen({super.key});
  @override
  ConsumerState<PlanningScreen> createState() => _PlanningScreenState();
}

class _PlanningScreenState extends ConsumerState<PlanningScreen> {
  late Future<Map<PlanningSection, List<Widget>>> content;
  PlanningSection section = PlanningSection.calendar;
  AppDatabase get db => ref.read(databaseProvider);
  PlanningRepository get repo => PlanningRepository(db);
  @override
  void initState() {
    super.initState();
    content = load();
  }

  void refresh() {
    if (mounted) {
      setState(() {
        content = load();
      });
    }
  }

  Future<void> run(Future<void> Function() action) async {
    try {
      await action();
      refresh();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  Future<List<String>?> form(
    String title,
    List<String> labels,
    List<String> defaults, {
    Map<int, Map<String, String>> choices = const {},
    Map<int, Map<String, String>> categoryChoices = const {},
    Set<int> dates = const {},
    Map<String, String> multiple = const {},
    int? multipleIndex,
  }) async {
    final controllers = defaults
        .map((v) => TextEditingController(text: v))
        .toList();
    final result = await showDialog<List<String>>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, update) {
          final selected = controllers.map((v) => v.text).toList();
          return AlertDialog(
            title: Text(title),
            content: SizedBox(
              width: 420,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < labels.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child:
                            choices.containsKey(i) ||
                                categoryChoices.containsKey(i)
                            ? InputDecorator(
                                decoration: InputDecoration(
                                  labelText: labels[i],
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    isExpanded: true,
                                    value:
                                        (choices[i] ?? categoryChoices[i] ?? {})
                                            .containsKey(selected[i])
                                        ? selected[i]
                                        : null,
                                    items:
                                        (choices[i] ?? categoryChoices[i] ?? {})
                                            .entries
                                            .map(
                                              (e) => DropdownMenuItem(
                                                value: e.key,
                                                child: Text(
                                                  e.value,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                            )
                                            .toList(),
                                    onChanged: (v) => update(() {
                                      controllers[i].text = v ?? '';
                                    }),
                                  ),
                                ),
                              )
                            : i == multipleIndex
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(labels[i]),
                                  for (final e in multiple.entries)
                                    CheckboxListTile(
                                      title: Text(e.value),
                                      value: selected[i]
                                          .split(',')
                                          .contains(e.key),
                                      onChanged: (v) => update(() {
                                        final ids = selected[i]
                                            .split(',')
                                            .where((x) => x.isNotEmpty)
                                            .toSet();
                                        if (v == true) {
                                          ids.add(e.key);
                                        } else {
                                          ids.remove(e.key);
                                        }
                                        controllers[i].text = ids.join(',');
                                      }),
                                    ),
                                ],
                              )
                            : dates.contains(i)
                            ? OutlinedButton.icon(
                                icon: const Icon(Icons.calendar_today),
                                label: Text('${labels[i]}: ${selected[i]}'),
                                onPressed: () async {
                                  final date = await showDatePicker(
                                    context: c,
                                    initialDate:
                                        DateTime.tryParse(selected[i]) ??
                                        DateTime.now(),
                                    firstDate: DateTime(1900),
                                    lastDate: DateTime(2200),
                                  );
                                  if (date != null && c.mounted) {
                                    update(() {
                                      controllers[i].text =
                                          PlanningRepository.day(date);
                                    });
                                  }
                                },
                              )
                            : TextField(
                                controller: controllers[i],
                                decoration: InputDecoration(
                                  labelText: labels[i],
                                ),
                                keyboardType:
                                    labels[i].contains('összeg') ||
                                        labels[i].contains('Összeg') ||
                                        labels[i].contains('Keret') ||
                                        labels[i].contains('%')
                                    ? const TextInputType.numberWithOptions(
                                        decimal: true,
                                        signed: true,
                                      )
                                    : TextInputType.text,
                              ),
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: const Text('Mégse'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(
                  c,
                  controllers.map((v) => v.text.trim()).toList(),
                ),
                child: const Text('Mentés'),
              ),
            ],
          );
        },
      ),
    );
    for (final c in controllers) {
      c.dispose();
    }
    return result;
  }

  Future<void> create(String kind) async {
    final accounts = await LocalAccountRepository(db).list();
    final categories = await db.select(db.categories).get();
    if (!mounted) {
      return;
    }
    final today = PlanningRepository.day(DateTime.now());
    final a = accounts.isEmpty ? '' : accounts.first.id;
    final accountChoices = {
      for (final a in accounts) a.id: '${a.name} (${a.currency})',
    };
    final expenseChoices = {
      for (final c in categories.where((c) => c.type == 'expense'))
        c.id: c.name,
    };
    final allCategories = {
      for (final c in categories)
        c.id: '${c.name} (${c.type == 'income' ? 'bevétel' : 'kiadás'})',
    };
    final currencies = {for (final c in Money.currencies.keys) c: c};
    if (kind == 'rule') {
      if (accounts.isEmpty) {
        throw StateError('Először hozz létre egy számlát.');
      }
      final v = await form(
        'Rendszeres esemény',
        [
          'Név',
          'Számla',
          'Kategória',
          'Típus',
          'Összeg',
          'Kezdőnap (ÉÉÉÉ-HH-NN)',
          'Gyakoriság',
        ],
        [
          '',
          a,
          expenseChoices.keys.firstOrNull ?? '',
          'expense',
          '',
          today,
          'monthly',
        ],
        choices: {
          1: accountChoices,
          2: allCategories,
          3: {'income': 'Bevétel', 'expense': 'Kiadás'},
          6: {'weekly': 'Hetente', 'monthly': 'Havonta', 'yearly': 'Évente'},
        },
        dates: {5},
      );
      if (v == null) {
        return;
      }
      await repo.addRule(
        v[0],
        v[1],
        v[2],
        v[3],
        Money.parse(v[4], accounts.firstWhere((a) => a.id == v[1]).currency),
        DateTime.parse(v[5]),
        v[6],
      );
    } else if (kind == 'budget') {
      final v = await form(
        'Költségkeret',
        [
          'Név',
          'Kategória',
          'Pénznem',
          'Keret',
          'Kezdőnap',
          'Zárónap',
          'További kategóriák',
          'Figyelmeztetési küszöb (%)',
          'Automatikus megújítás',
        ],
        [
          '',
          expenseChoices.keys.firstOrNull ?? '',
          'HUF',
          '',
          today,
          PlanningRepository.day(DateTime.now().add(const Duration(days: 30))),
          '',
          '80',
          'nem',
        ],
        choices: {
          1: expenseChoices,
          2: currencies,
          8: {'igen': 'Igen', 'nem': 'Nem'},
        },
        dates: {4, 5},
        multiple: expenseChoices,
        multipleIndex: 6,
      );
      if (v == null) {
        return;
      }
      await repo.addBudget(
        v[0],
        v[1],
        v[2],
        Money.parse(v[3], v[2]),
        DateTime.parse(v[4]),
        DateTime.parse(v[5]),
        additionalCategories: v[6]
            .split(',')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toList(),
        threshold: int.parse(v[7]),
        autoRenew: v[8].toLowerCase() == 'igen',
      );
    } else {
      final v = await form(
        'Megtakarítási cél',
        ['Név', 'Pénznem', 'Célösszeg', 'Határidő'],
        ['', 'HUF', '', today],
        choices: {1: currencies},
        dates: {3},
      );
      if (v == null) {
        return;
      }
      await repo.addGoal(
        v[0],
        v[1],
        Money.parse(v[2], v[1]),
        DateTime.parse(v[3]),
      );
    }
  }

  Future<Map<PlanningSection, List<Widget>>> load() async {
    final now = DateTime.now();
    const horizon = 30;
    final today = PlanningRepository.day(now);
    final lastDay = PlanningRepository.day(
      DateTime(now.year, now.month, now.day + horizon),
    );
    final forecasts = await InsightsRepository(db).load(now, horizon);
    final shortfalls = <String, List<String>>{};
    for (final entry in forecasts.entries) {
      final currency = entry.key;
      final result = ForecastComparison(
        start: now,
        days: horizon,
        summary: entry.value,
        events: const [],
      );
      final shortfall = result.firstShortfall;
      if (shortfall != null) {
        shortfalls
            .putIfAbsent(shortfall.date, () => [])
            .add(Money.display(-shortfall.baseline, currency));
      }
    }
    await repo.renewDueBudgets(now);
    final rules = await db.select(db.recurringRules).get();
    final coverageEnd = installmentDate(now, 12);
    final coverageEndDay = PlanningRepository.day(coverageEnd);
    final annualRules = {
      for (final rule in rules)
        if (rule.active && rule.type == 'expense' && rule.frequency == 'yearly')
          rule.id: rule,
    };
    if (annualRules.isNotEmpty) {
      await repo.generate(coverageEnd, frequency: 'yearly');
    }
    final occurrences = await db.select(db.recurringOccurrences).get();
    final accounts = await db.select(db.accounts).get();
    final budgets = await db.select(db.budgets).get();
    final goals = await db.select(db.savingsGoals).get();
    final allocations = await db.select(db.goalAllocations).get();
    final exchanges = await repo.goalExchanges();
    final widgets = <Widget>[
      sectionCard(
        'Rendszeres események',
        Icons.calendar_month,
        rules.where((r) => r.active).length,
        'Új rendszeres esemény',
        () => run(() => create('rule')),
      ),
    ];
    for (final r in rules) {
      widgets.add(
        ListTile(
          leading: const CircleAvatar(child: Icon(Icons.event_repeat)),
          title: Text(r.name),
          onTap: !r.active
              ? null
              : () => run(() async {
                  final currency = accounts
                      .firstWhere((a) => a.id == r.accountId)
                      .currencyCode;
                  final v = await form(
                    'Szabály szerkesztése (új esedékességek)',
                    ['Név', 'Összeg'],
                    [r.name, Money.format(r.amountMinor, currency)],
                  );
                  if (v != null) {
                    await repo.editRule(
                      r.id,
                      v[0],
                      Money.parse(v[1], currency),
                    );
                  }
                }),
          subtitle: Text(
            '${r.frequency} • ${r.startDate} • ${r.active ? "Aktív" : "Leállítva"}',
          ),
          trailing: r.active
              ? TextButton(
                  onPressed: () => run(() => repo.deactivateRule(r.id)),
                  child: const Text('Leállítás'),
                )
              : null,
        ),
      );
    }
    final expenses = rules
        .where((rule) => rule.active && rule.type == 'expense')
        .toList();
    if (expenses.isNotEmpty) {
      final changes = await repo.feeChanges();
      final accountCurrencies = {
        for (final account in accounts) account.id: account.currencyCode,
      };
      final totals = <String, int>{};
      for (final rule in expenses) {
        final currency = accountCurrencies[rule.accountId]!;
        final annual = PlanningRepository.annualizedFee(
          rule.amountMinor,
          rule.frequency,
        );
        totals.update(
          currency,
          (current) => current + annual,
          ifAbsent: () => annual,
        );
      }
      widgets.add(
        Card(
          child: ExpansionTile(
            title: const Text('Ismétlődő díjak és árváltozások'),
            subtitle: const Text(
              'Évesített becslés a jelenlegi szabályok alapján',
            ),
            children: [
              for (final total in totals.entries)
                ListTile(
                  title: Text('${total.key} · évesített összeg'),
                  subtitle: Text(
                    'Havi átlag: ${Money.display((total.value + 6) ~/ 12, total.key)}',
                  ),
                  trailing: Text(Money.display(total.value, total.key)),
                ),
              for (final rule in expenses)
                ExpansionTile(
                  title: Text(rule.name),
                  subtitle: Text(
                    'Egy alkalom: ${Money.display(rule.amountMinor, accountCurrencies[rule.accountId]!)}',
                  ),
                  children: [
                    if (changes[rule.id] == null)
                      const ListTile(
                        title: Text('Még nincs rögzített díjváltozás.'),
                      ),
                    for (final change in changes[rule.id] ?? [])
                      ListTile(
                        title: Text(
                          '${Money.display(change.before, accountCurrencies[rule.accountId]!)}'
                          ' → ${Money.display(change.after, accountCurrencies[rule.accountId]!)}',
                        ),
                        subtitle: Text(PlanningRepository.day(change.date)),
                      ),
                  ],
                ),
            ],
          ),
        ),
      );
    }
    final calendar = <String, List<Widget>>{};
    final history = <Widget>[];
    occurrences.sort((a, b) => a.dueDate.compareTo(b.dueDate));
    for (final o in occurrences) {
      final r = rules.firstWhere((r) => r.id == o.ruleId);
      if (!r.active || o.dueDate.compareTo(lastDay) > 0) {
        continue;
      }
      final currency = accounts
          .firstWhere((a) => a.id == r.accountId)
          .currencyCode;
      final remaining = o.amountMinor - await repo.paid(o.id);
      final skipped = await repo.isSkipped(o.id);
      final overdue = o.dueDate.compareTo(today) < 0;
      final partial = remaining > 0 && remaining < o.amountMinor;
      final status = [
        if (skipped)
          'Kihagyva'
        else if (remaining <= 0)
          'Teljesítve'
        else ...[
          if (overdue)
            'Lejárt'
          else if (o.dueDate == today)
            'Ma esedékes'
          else
            'Esedékes',
          if (partial) 'Részben teljesítve',
        ],
      ].join(' • ');
      final income = r.type == 'income';
      final tile = ListTile(
        leading: Icon(income ? Icons.arrow_downward : Icons.arrow_upward),
        title: Text(r.name),
        subtitle: Text(
          '${income ? 'Bevétel' : 'Kiadás'} • $status'
          '${skipped || remaining <= 0 ? '' : '\nFennmaradó összeg: ${Money.display(remaining, currency)}'}',
        ),
        onTap: () => run(() async {
          final v = await form(
            'Előfordulás szerkesztése',
            ['Összeg'],
            [Money.format(o.amountMinor, currency)],
          );
          if (v != null) {
            await repo.editOccurrence(o.id, Money.parse(v[0], currency));
          }
        }),
        onLongPress: () => run(() => repo.setSkipped(o.id, !skipped)),
        trailing: skipped
            ? TextButton(
                onPressed: () => run(() => repo.setSkipped(o.id, false)),
                child: const Text('Visszaállítás'),
              )
            : remaining <= 0
            ? const Icon(Icons.check)
            : TextButton(
                onPressed: () => run(() async {
                  final v = await form(
                    'Teljesítés',
                    ['Összeg', 'Teljesítés dátuma'],
                    [
                      Money.format(remaining, currency),
                      PlanningRepository.day(DateTime.now()),
                    ],
                    dates: {1},
                  );
                  if (v != null) {
                    await repo.pay(
                      o.id,
                      Money.parse(v[0], currency),
                      DateTime.parse(v[1]),
                    );
                  }
                }),
                child: const Text('Teljesítés'),
              ),
      );
      if (skipped || remaining <= 0) {
        history.add(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [Text(o.dueDate), tile],
          ),
        );
      } else {
        calendar.putIfAbsent(o.dueDate, () => []).add(tile);
      }
    }
    final dates = {...calendar.keys, ...shortfalls.keys}.toList()..sort();
    final calendarStart = widgets.length;
    widgets.add(
      Card(
        child: ExpansionTile(
          key: const PageStorageKey<String>('payment-calendar'),
          title: const Text('Fizetési naptár'),
          subtitle: const Text('Következő 30 nap és lejárt tételek'),
          initiallyExpanded: true,
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (dates.isEmpty)
              const ListTile(title: Text('Nincs nyitott rendszeres tétel.')),
            for (final date in dates) ...[
              ListTile(
                title: Text(
                  date,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: shortfalls[date] == null
                    ? null
                    : Text(
                        'Első várható nap végi hiány: '
                        '${shortfalls[date]!.join(' · ')}',
                        style: TextStyle(color: AppTheme.expense),
                      ),
              ),
              ...?calendar[date],
            ],
          ],
        ),
      ),
    );
    if (history.isNotEmpty) {
      widgets.add(
        ExpansionTile(
          key: const PageStorageKey<String>('payment-calendar-history'),
          title: const Text('Teljesített és kihagyott tételek'),
          children: history.reversed.toList(),
        ),
      );
    }
    if (annualRules.isNotEmpty) {
      final coverage = <Widget>[];
      final coveredRules = <String>{};
      for (final event in occurrences) {
        final rule = annualRules[event.ruleId];
        if (rule == null ||
            coveredRules.contains(rule.id) ||
            event.dueDate.compareTo(coverageEndDay) > 0 ||
            await repo.isSkipped(event.id)) {
          continue;
        }
        final outstanding = event.amountMinor - await repo.paid(event.id);
        if (outstanding <= 0) {
          continue;
        }
        coveredRules.add(rule.id);
        final currency = accounts
            .firstWhere((a) => a.id == rule.accountId)
            .currencyCode;
        final monthly = monthlyCoverage(
          outstanding,
          now,
          DateTime.parse(event.dueDate),
        );
        coverage.add(
          ListTile(
            title: Text(rule.name),
            subtitle: Text(
              '${event.dueDate} · Hátralévő: ${Money.display(outstanding, currency)}',
            ),
            trailing: Text(
              event.dueDate.compareTo(today) <= 0
                  ? 'Most esedékes'
                  : '${Money.display(monthly, currency)}/hó',
            ),
          ),
        );
      }
      if (coverage.isNotEmpty) {
        widgets.add(
          Card(
            child: ExpansionTile(
              title: const Text('Éves kiadások havi fedezete'),
              subtitle: const Text('A következő rendezetlen tétel alapján'),
              children: [
                ...coverage,
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Az első félretétellel már ebben a hónapban számolunk.',
                  ),
                ),
              ],
            ),
          ),
        );
      }
    }
    final budgetsStart = widgets.length;
    widgets.addAll([
      sectionCard(
        'Költségkeretek',
        Icons.track_changes,
        budgets.length,
        'Új költségkeret',
        () => run(() => create('budget')),
      ),
    ]);
    for (final b in budgets) {
      final usage = await repo.budgetUsage(b, forecastFrom: now);
      final spent = usage.actualMinor;
      final projected = usage.projectedMinor;
      final limit = Money.display(b.amountMinor, b.currencyCode);
      final threshold = (await repo.options(b))?.threshold ?? 80;
      widgets.add(
        ListTile(
          leading: const Icon(Icons.account_balance_wallet_outlined),
          title: Text(b.name),
          trailing: IconButton(
            tooltip: 'Következő időszak',
            icon: const Icon(Icons.repeat),
            onPressed: () => run(() => repo.renewBudget(b)),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${b.startDate} – ${b.endDate}'),
              if (spent == null)
                Text(
                  'Tényleges felhasználás: hiányzó árfolyam '
                  '(${usage.missingActualCurrencies.join(', ')} → ${b.currencyCode})',
                )
              else ...[
                Text(
                  'Tényleges felhasználás: ${Money.display(spent, b.currencyCode)} / $limit'
                  '${spent > b.amountMinor
                      ? ' • Túllépés'
                      : spent * 100 >= b.amountMinor * threshold
                      ? ' • A $threshold%-os küszöb elérve'
                      : ''}',
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: (spent / b.amountMinor).clamp(0.0, 1.0).toDouble(),
                  color: spent > b.amountMinor
                      ? AppTheme.expense
                      : AppTheme.forest,
                  minHeight: 8,
                ),
              ],
              if (projected != null && projected > b.amountMinor)
                Text(
                  'Várható túllépés: ${Money.display(projected - b.amountMinor, b.currencyCode)}. '
                  'A Naptárban ellenőrizheted a közelgő rendszeres kiadásokat.',
                  style: const TextStyle(color: AppTheme.expense),
                ),
              if (projected != null)
                Text(
                  'Várható felhasználás: ${Money.display(projected, b.currencyCode)} / $limit',
                )
              else if (b.endDate.compareTo(PlanningRepository.day(now)) >= 0)
                Text(
                  'Várható felhasználás: hiányzó árfolyam '
                  '(${usage.missingProjectedCurrencies.join(', ')} → ${b.currencyCode})',
                ),
            ],
          ),
          onTap: () => run(() async {
            final v = await form(
              'Keret szerkesztése',
              ['Név', 'Összeg'],
              [b.name, Money.format(b.amountMinor, b.currencyCode)],
            );
            if (v != null) {
              await repo.editBudget(
                b.id,
                v[0],
                Money.parse(v[1], b.currencyCode),
              );
            }
          }),
        ),
      );
    }
    final goalsStart = widgets.length;
    widgets.addAll([
      sectionCard(
        'Megtakarítási célok',
        Icons.savings_outlined,
        goals.length,
        'Új cél',
        () => run(() => create('goal')),
      ),
    ]);
    final monthly = await repo.monthlyGoalAmounts();
    final closedGoals = <String>{};
    final saved = <String, int>{};
    for (final goal in goals) {
      if (await repo.isGoalClosed(goal.id)) {
        closedGoals.add(goal.id);
      }
      saved[goal.id] = allocations
          .where((row) => row.goalId == goal.id)
          .fold(
            0,
            (sum, row) =>
                sum + (exchanges[row.id]?.targetMinor ?? row.amountMinor),
          );
    }
    final plannedGoalDates = <String, DateTime?>{};
    final goalCurrencies = {
      for (final goal in goals)
        if (!closedGoals.contains(goal.id)) goal.currencyCode,
    };
    for (final currency in goalCurrencies) {
      final ordered =
          goals
              .where(
                (goal) =>
                    goal.currencyCode == currency &&
                    !closedGoals.contains(goal.id),
              )
              .toList()
            ..sort((a, b) {
              final date = a.deadline.compareTo(b.deadline);
              return date == 0 ? a.id.compareTo(b.id) : date;
            });
      final amount = monthly[currency] ?? 0;
      final planned = scheduleGoals(
        ordered.map((goal) => goal.targetMinor - saved[goal.id]!),
        amount,
        now,
      );
      for (var i = 0; i < ordered.length; i++) {
        plannedGoalDates[ordered[i].id] = planned[i];
      }
      widgets.add(
        ListTile(
          leading: const Icon(Icons.calendar_today),
          title: Text('Havi megtakarítási terv ($currency)'),
          subtitle: Text(
            '${Money.display(amount, currency)}/hó · Első befizetés egy hónap múlva. A közelebbi határidő az első.',
          ),
          trailing: const Icon(Icons.edit_outlined),
          onTap: () => run(() async {
            final input = await form(
              'Közös havi keret a célokra',
              ['Havi összeg ($currency)'],
              [Money.format(amount, currency)],
            );
            if (input != null) {
              await repo.saveMonthlyGoalAmount(
                currency,
                Money.parse(input[0], currency),
              );
            }
          }),
        ),
      );
    }
    for (final g in goals) {
      final closed = closedGoals.contains(g.id);
      final reserved = saved[g.id]!;
      final due = DateTime.parse(g.deadline);
      final planned = plannedGoalDates[g.id];
      widgets.add(
        ListTile(
          leading: const Icon(Icons.flag_outlined),
          title: Text('${g.name}${closed ? " • Lezárt" : ""}'),
          onLongPress: closed
              ? null
              : () => run(() async {
                  final v = await form(
                    'Cél lezárása és foglalások feloldása',
                    ['Írd be: LEZÁR'],
                    [''],
                  );
                  if (v != null && v[0] == 'LEZÁR') {
                    await repo.closeGoal(g.id);
                  }
                }),
          onTap: closed
              ? null
              : () => run(() async {
                  final v = await form(
                    'Cél szerkesztése',
                    ['Név', 'Célösszeg', 'Határidő'],
                    [
                      g.name,
                      Money.format(g.targetMinor, g.currencyCode),
                      g.deadline,
                    ],
                  );
                  if (v != null) {
                    await repo.editGoal(
                      g.id,
                      v[0],
                      Money.parse(v[1], g.currencyCode),
                      DateTime.parse(v[2]),
                    );
                  }
                }),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${Money.display(reserved, g.currencyCode)} / ${Money.display(g.targetMinor, g.currencyCode)}',
              ),
              Text('Határidő: ${g.deadline}'),
              Text(
                'Hátralévő: ${Money.display((g.targetMinor - reserved).clamp(0, g.targetMinor).toInt(), g.currencyCode)}',
              ),
              if (!closed && reserved >= g.targetMinor)
                const Text('Elérted a megtakarítási célodat!')
              else if (!closed &&
                  reserved > 0 &&
                  reserved >= (g.targetMinor + 1) ~/ 2)
                const Text('A megtakarítási cél felét már elérted.'),
              if (!closed && reserved < g.targetMinor) ...[
                Text(
                  g.deadline.compareTo(today) <= 0
                      ? 'A határidő elérkezett vagy lejárt'
                      : 'Havi szükséges összeg önállóan: '
                            '${Money.display(monthlyCoverage(g.targetMinor - reserved, now, due, includeToday: false), g.currencyCode)}',
                ),
                if (planned != null)
                  Text(
                    'Becsült teljesülés: ${PlanningRepository.day(planned)}'
                    '${PlanningRepository.day(planned).compareTo(g.deadline) > 0 ? ' • határidő után' : ''}',
                  ),
              ],
              if (allocations.any((a) => a.goalId == g.id))
                ExpansionTile(
                  title: const Text('Hozzárendelési történet'),
                  children: [
                    for (final a in allocations.where((a) => a.goalId == g.id))
                      ListTile(
                        title: Text(
                          accounts
                              .firstWhere((row) => row.id == a.accountId)
                              .name,
                        ),
                        subtitle: exchanges[a.id] == null
                            ? null
                            : Text(
                                '${Money.display(a.amountMinor, exchanges[a.id]!.source)}'
                                ' • Árfolyam: ${exchanges[a.id]!.inverse ? '1 ÷ ' : ''}${exchanges[a.id]!.rate}',
                              ),
                        trailing: Text(
                          Money.display(
                            exchanges[a.id]?.targetMinor ?? a.amountMinor,
                            g.currencyCode,
                          ),
                        ),
                      ),
                  ],
                ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: g.targetMinor > 0
                    ? (reserved / g.targetMinor).clamp(0.0, 1.0).toDouble()
                    : 0,
                minHeight: 8,
              ),
            ],
          ),
          trailing: closed
              ? null
              : TextButton(
                  onPressed: () => run(() async {
                    final eligible = accounts
                        .where(
                          (a) => a.archivedAt == null && a.type != 'credit',
                        )
                        .toList();
                    if (eligible.isEmpty) {
                      throw StateError('Nincs megfelelő aktív számla.');
                    }
                    final v = await form(
                      'Megtakarítás hozzáadása vagy feloldása',
                      [
                        'Számla',
                        'Összeg a számla pénznemében (negatív: feloldás)',
                      ],
                      [eligible.first.id, ''],
                      choices: {
                        0: {
                          for (final a in eligible)
                            a.id: '${a.name} (${a.currencyCode})',
                        },
                      },
                    );
                    if (v != null) {
                      await repo.allocate(
                        g.id,
                        v[0],
                        Money.parse(
                          v[1],
                          eligible.firstWhere((a) => a.id == v[0]).currencyCode,
                        ),
                      );
                    }
                  }),
                  child: const Text('Allokáció'),
                ),
        ),
      );
    }
    return {
      PlanningSection.recurring: widgets.sublist(0, calendarStart),
      PlanningSection.calendar: widgets.sublist(calendarStart, budgetsStart),
      PlanningSection.budgets: widgets.sublist(budgetsStart, goalsStart),
      PlanningSection.goals: widgets.sublist(goalsStart),
    };
  }

  Widget sectionCard(
    String title,
    IconData icon,
    int count,
    String action,
    VoidCallback onAdd,
  ) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: const Color(0xFFE4F0DC),
                child: Icon(icon, color: AppTheme.forest),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '$count rögzített elem',
                      style: const TextStyle(color: Color(0xFF52645A)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add),
            label: Text(action),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    ref.listen(manualRatesProvider, (_, next) => refresh());
    ref.listen(referenceRateSettingsProvider, (_, next) => refresh());
    ref.listen(accountsProvider, (_, next) {
      refresh();
    });
    ref.listen(transactionsProvider, (_, next) {
      refresh();
    });
    return Column(
      children: [
        Row(
          children: [
            const Expanded(
              child: Padding(
                padding: EdgeInsets.only(left: 16),
                child: Text(
                  'Pénzügyi tervezés',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Pénzügyi terv frissítése',
              onPressed: refresh,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        Expanded(
          child: FutureBuilder<Map<PlanningSection, List<Widget>>>(
            future: content,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text('${snapshot.error}'));
              }
              if (!snapshot.hasData) {
                return const Center(child: Text('Betöltés…'));
              }
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                children: [
                  const Text(
                    'Közelgő fizetések, költségkeretek és célok egy helyen.',
                    style: TextStyle(color: AppTheme.muted),
                  ),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, constraints) => Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final destination in PlanningSection.values)
                          SizedBox(
                            width: (constraints.maxWidth - 8) / 2,
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                alignment: Alignment.centerLeft,
                                minimumSize: const Size(0, 64),
                                backgroundColor: destination == section
                                    ? AppTheme.mint
                                    : Colors.white,
                              ),
                              onPressed: () =>
                                  setState(() => section = destination),
                              icon: Icon(destination.icon),
                              label: Text(destination.label),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  for (final item in snapshot.data![section]!)
                    if (item is ListTile) Card(child: item) else item,
                  const SizedBox(height: 16),
                  Card(
                    color: AppTheme.mint,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: Image.asset(
                              'assets/brand/encouraging.png',
                              width: 80,
                              height: 80,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'Minden apró lépés számít. Állíts be kereteket és célokat a saját tempódban.',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
