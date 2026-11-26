import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/money/money.dart';
import '../../../../infrastructure/database/app_database.dart';
import '../../../accounts/presentation/providers/account_providers.dart';
import '../../../accounts/data/account_repository.dart';
import '../../../transactions/presentation/providers/transaction_providers.dart';
import '../../data/planning_repository.dart';

class PlanningScreen extends ConsumerStatefulWidget {
  const PlanningScreen({super.key});
  @override
  ConsumerState<PlanningScreen> createState() => _PlanningScreenState();
}

class _PlanningScreenState extends ConsumerState<PlanningScreen> {
  late Future<List<Widget>> content;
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
    List<String> defaults,
  ) async {
    final controllers = defaults
        .map((v) => TextEditingController(text: v))
        .toList();
    final result = await showDialog<List<String>>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < labels.length; i++)
                TextField(
                  controller: controllers[i],
                  decoration: InputDecoration(labelText: labels[i]),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Mégse'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(
              c,
              controllers.map((v) => v.text.trim()).toList(),
            ),
            child: const Text('Mentés'),
          ),
        ],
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
    final hints = accounts.map((a) => '${a.name}: ${a.id}').join('\n');
    final cats = categories.map((c) => '${c.name}: ${c.id}').join('\n');
    if (kind == 'rule') {
      final v = await form(
        'Rendszeres esemény\n$hints\n$cats',
        [
          'Név',
          'Számla azonosító',
          'Kategória azonosító',
          'Típus (income/expense)',
          'Összeg',
          'Kezdőnap (ÉÉÉÉ-HH-NN)',
          'weekly/monthly/yearly',
        ],
        ['', a, 'food', 'expense', '', today, 'monthly'],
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
        'Költségkeret\n$cats',
        [
          'Név',
          'Kategória azonosító',
          'Pénznem',
          'Keret',
          'Kezdőnap',
          'Zárónap',
          'További kategóriaazonosítók (vesszővel)',
          'Figyelmeztetési küszöb (%)',
          'Automatikus megújítás (igen/nem)',
        ],
        [
          '',
          'food',
          'HUF',
          '',
          today,
          PlanningRepository.day(DateTime.now().add(const Duration(days: 30))),
          '',
          '80',
          'nem',
        ],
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

  Future<List<Widget>> load() async {
    await repo.generate(DateTime.now());
    await repo.renewDueBudgets(DateTime.now());
    final rules = await db.select(db.recurringRules).get();
    final occurrences = await db.select(db.recurringOccurrences).get();
    final accounts = await db.select(db.accounts).get();
    final budgets = await db.select(db.budgets).get();
    final goals = await db.select(db.savingsGoals).get();
    final allocations = await db.select(db.goalAllocations).get();
    final widgets = <Widget>[
      const Text('Rendszeres események'),
      TextButton(
        onPressed: () => run(() => create('rule')),
        child: const Text('Új rendszeres esemény'),
      ),
    ];
    for (final r in rules) {
      widgets.add(
        ListTile(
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
    for (final o in occurrences) {
      final r = rules.firstWhere((r) => r.id == o.ruleId);
      if (!r.active) {
        continue;
      }
      final currency = accounts
          .firstWhere((a) => a.id == r.accountId)
          .currencyCode;
      final remaining = o.amountMinor - await repo.paid(o.id);
      widgets.add(
        ListTile(
          title: Text('${r.name} – ${o.dueDate}'),
          subtitle: Text(
            'Hátralék: ${Money.format(remaining, currency)} $currency',
          ),
          trailing: remaining <= 0
              ? const Icon(Icons.check)
              : TextButton(
                  onPressed: () => run(() async {
                    final v = await form(
                      'Teljesítés',
                      ['Összeg'],
                      [Money.format(remaining, currency)],
                    );
                    if (v != null) {
                      await repo.pay(
                        o.id,
                        Money.parse(v[0], currency),
                        DateTime.now(),
                      );
                    }
                  }),
                  child: const Text('Teljesítés'),
                ),
        ),
      );
    }
    widgets.addAll([
      const Divider(),
      const Text('Költségkeretek'),
      TextButton(
        onPressed: () => run(() => create('budget')),
        child: const Text('Új költségkeret'),
      ),
    ]);
    for (final b in budgets) {
      final spent = await repo.spent(b);
      final threshold = (await repo.options(b))?.threshold ?? 80;
      widgets.add(
        ListTile(
          title: Text(b.name),
          trailing: IconButton(
            tooltip: 'Következő időszak',
            icon: const Icon(Icons.repeat),
            onPressed: () => run(() => repo.renewBudget(b)),
          ),
          subtitle: Text(
            '${b.startDate} – ${b.endDate}\n${Money.format(spent, b.currencyCode)} / ${Money.format(b.amountMinor, b.currencyCode)} ${b.currencyCode}${spent > b.amountMinor
                ? ' • Túllépés'
                : spent * 100 >= b.amountMinor * threshold
                ? ' • $threshold% felett'
                : ''}',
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
    widgets.addAll([
      const Divider(),
      const Text('Megtakarítási célok'),
      TextButton(
        onPressed: () => run(() => create('goal')),
        child: const Text('Új cél'),
      ),
    ]);
    for (final g in goals) {
      final closed = await repo.isGoalClosed(g.id);
      final reserved = allocations
          .where((a) => a.goalId == g.id)
          .fold<int>(0, (s, a) => s + a.amountMinor);
      widgets.add(
        ListTile(
          title: Text('${g.name}${closed ? " • Lezárt" : ""}'),
          onLongPress: closed
              ? null
              : () => run(() async {
                  final v = await form(
                    'Cél lezárása és foglalások feloldása',
                    ['Írd be: LEZÁR'],
                    [''],
                  );
                  if (v != null && v[0] == 'LEZÁR') await repo.closeGoal(g.id);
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
          subtitle: Text(
            '${Money.format(reserved, g.currencyCode)} / ${Money.format(g.targetMinor, g.currencyCode)} ${g.currencyCode} • ${g.deadline}',
          ),
          trailing: closed
              ? null
              : TextButton(
                  onPressed: () => run(() async {
                    final eligible = accounts
                        .where(
                          (a) =>
                              a.archivedAt == null &&
                              a.type != 'credit' &&
                              a.currencyCode == g.currencyCode,
                        )
                        .toList();
                    final v = await form(
                      'Allokáció\n${eligible.map((a) => '${a.name}: ${a.id}').join('\n')}',
                      ['Számla azonosító', 'Összeg (negatív: feloldás)'],
                      [eligible.isEmpty ? '' : eligible.first.id, ''],
                    );
                    if (v != null) {
                      await repo.allocate(
                        g.id,
                        v[0],
                        Money.parse(v[1], g.currencyCode),
                      );
                    }
                  }),
                  child: const Text('Allokáció'),
                ),
        ),
      );
    }
    return widgets;
  }

  @override
  Widget build(BuildContext context) {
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
            const Expanded(child: Text('Pénzügyi tervezés')),
            IconButton(onPressed: refresh, icon: const Icon(Icons.refresh)),
          ],
        ),
        Expanded(
          child: FutureBuilder<List<Widget>>(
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
                children: snapshot.data!,
              );
            },
          ),
        ),
      ],
    );
  }
}
