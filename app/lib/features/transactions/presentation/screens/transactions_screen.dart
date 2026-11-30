import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/money/money.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../infrastructure/database/app_database.dart';
import '../../../accounts/presentation/providers/account_providers.dart';
import '../providers/transaction_providers.dart';
import '../../../planning/data/planning_repository.dart';

const types = {
  'income': 'Bevétel',
  'expense': 'Kiadás',
  'transfer': 'Átvezetés',
  'refund': 'Visszatérítés',
  'adjustment': 'Egyenlegkorrekció',
};

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});
  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  String query = '';
  String? type, currencyFilter;
  DateTimeRange? dateFilter;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Expanded(
              child: Text(
                'Tranzakcióim',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
              ),
            ),
            TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => const CategoryDialog(),
              ),
              child: const Text('Kategóriák'),
            ),
            const SizedBox(width: 4),
            IconButton.filled(
              tooltip: 'Új tranzakció',
              onPressed: () => context.push('/transactions/new'),
              icon: const Icon(Icons.add),
            ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: TextField(
          onChanged: (value) => setState(() {
            query = value.trim().toLowerCase();
          }),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            labelText: 'Keresés a tranzakciók között',
          ),
        ),
      ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            for (final entry in <String?, String>{
              null: 'Összes',
              ...types,
            }.entries)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(entry.value),
                  selected: type == entry.key,
                  onSelected: (_) => setState(() {
                    type = entry.key;
                  }),
                ),
              ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Expanded(
              child: DropdownButton<String>(
                isExpanded: true,
                value: currencyFilter,
                hint: const Text('Minden pénznem'),
                items: [
                  const DropdownMenuItem<String>(
                    value: null,
                    child: Text('Minden pénznem'),
                  ),
                  for (final c in Money.currencies.keys)
                    DropdownMenuItem(value: c, child: Text(c)),
                ],
                onChanged: (v) => setState(() => currencyFilter = v),
              ),
            ),
            TextButton(
              onPressed: () async {
                final range = await showDateRangePicker(
                  context: context,
                  firstDate: DateTime(1900),
                  lastDate: DateTime(2100),
                  initialDateRange: dateFilter,
                );
                if (mounted && range != null) {
                  setState(() => dateFilter = range);
                }
              },
              child: Text(dateFilter == null ? 'Időszak' : 'Időszak beállítva'),
            ),
            if (dateFilter != null)
              IconButton(
                tooltip: 'Dátumszűrő törlése',
                onPressed: () => setState(() => dateFilter = null),
                icon: const Icon(Icons.clear),
              ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      Expanded(
        child: ref
            .watch(transactionsProvider)
            .when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, s) => const Center(child: Text('Betöltési hiba.')),
              data: (allRows) {
                final rows = allRows
                    .where(
                      (t) =>
                          (type == null || t.type == type) &&
                          (currencyFilter == null ||
                              t.originalCurrencyCode == currencyFilter) &&
                          (dateFilter == null ||
                              (t.transactionDate.compareTo(
                                        dateFilter!.start
                                            .toIso8601String()
                                            .substring(0, 10),
                                      ) >=
                                      0 &&
                                  t.transactionDate.compareTo(
                                        dateFilter!.end
                                            .toIso8601String()
                                            .substring(0, 10),
                                      ) <=
                                      0)) &&
                          (query.isEmpty ||
                              '${t.description} ${t.transactionDate} ${t.originalCurrencyCode} ${types[t.type]}'
                                  .toLowerCase()
                                  .contains(query)),
                    )
                    .toList();
                if (rows.isEmpty && allRows.isNotEmpty) {
                  return const Center(
                    child: Text('Nincs a keresésnek megfelelő tranzakció.'),
                  );
                }
                return rows.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.receipt_long,
                              size: 48,
                              color: AppTheme.forest,
                            ),
                            const SizedBox(height: 12),
                            const Text('Még nincs tranzakció.'),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 90),
                        itemCount: rows.length,
                        itemBuilder: (context, i) {
                          final t = rows[i];
                          Future<void> remove() async {
                            final yes = await showDialog<bool>(
                              context: context,
                              builder: (c) => AlertDialog(
                                title: const Text('Törlöd a tranzakciót?'),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(c, false),
                                    child: const Text('Mégse'),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.pop(c, true),
                                    child: const Text('Törlés'),
                                  ),
                                ],
                              ),
                            );
                            if (yes != true || !context.mounted) {
                              return;
                            }
                            final repo = ref.read(
                              transactionRepositoryProvider,
                            );
                            try {
                              await repo.setDeleted(t.id, true);
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(e.toString())),
                                );
                              }
                              return;
                            }
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: const Text('Tranzakció törölve'),
                                  action: SnackBarAction(
                                    label: 'Visszavonás',
                                    onPressed: () async {
                                      try {
                                        await repo.setDeleted(t.id, false);
                                      } catch (e) {
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                                SnackBar(
                                                  content: Text(e.toString()),
                                                ),
                                              );
                                        }
                                      }
                                    },
                                  ),
                                ),
                              );
                            }
                          }

                          final isAdjustment = t.type == 'adjustment';
                          final decreasesBalance =
                              t.type == 'expense' ||
                              (isAdjustment && t.originalAmountMinor < 0);
                          final canEdit = t.type != 'refund' && !isAdjustment;
                          final color = decreasesBalance
                              ? AppTheme.expense
                              : t.type == 'transfer'
                              ? AppTheme.forest
                              : AppTheme.income;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (i == 0 ||
                                  rows[i - 1].transactionDate !=
                                      t.transactionDate)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    8,
                                    14,
                                    8,
                                    4,
                                  ),
                                  child: Text(
                                    t.transactionDate,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              Card(
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: decreasesBalance
                                        ? const Color(0xFFFCEEEE)
                                        : const Color(0xFFEAF5EB),
                                    child: Icon(
                                      decreasesBalance
                                          ? Icons.arrow_downward
                                          : t.type == 'transfer'
                                          ? Icons.swap_horiz
                                          : Icons.arrow_upward,
                                      color: color,
                                    ),
                                  ),
                                  title: Text(
                                    t.description,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  subtitle: Text(
                                    '${types[t.type]} · ${t.transactionDate}',
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '${decreasesBalance
                                            ? '−'
                                            : t.type == 'transfer'
                                            ? ''
                                            : '+'}${Money.display(t.originalAmountMinor.abs(), t.originalCurrencyCode)}',
                                        style: TextStyle(
                                          color: color,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      PopupMenuButton<String>(
                                        onSelected: (value) async {
                                          if (value == 'edit') {
                                            context.push(
                                              '/transactions/new',
                                              extra: t,
                                            );
                                          }
                                          if (value == 'delete') {
                                            await remove();
                                          }
                                          if (value == 'refund') {
                                            if (!context.mounted) {
                                              return;
                                            }

                                            final controller =
                                                TextEditingController();
                                            final result =
                                                await showDialog<String>(
                                                  context: context,
                                                  builder: (c) => AlertDialog(
                                                    title: const Text(
                                                      'Visszatérítés',
                                                    ),
                                                    content: TextField(
                                                      controller: controller,
                                                      decoration:
                                                          const InputDecoration(
                                                            labelText: 'Összeg',
                                                          ),
                                                    ),
                                                    actions: [
                                                      TextButton(
                                                        onPressed: () =>
                                                            Navigator.pop(c),
                                                        child: const Text(
                                                          'Mégse',
                                                        ),
                                                      ),
                                                      TextButton(
                                                        onPressed: () =>
                                                            Navigator.pop(
                                                              c,
                                                              controller.text,
                                                            ),
                                                        child: const Text(
                                                          'Mentés',
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                );
                                            controller.dispose();
                                            if (result == null ||
                                                !context.mounted) {
                                              return;
                                            }
                                            try {
                                              final repo = ref.read(
                                                transactionRepositoryProvider,
                                              );
                                              final db = repo.db;
                                              final entries = await db
                                                  .select(db.transactionEntries)
                                                  .get();
                                              final source = entries.firstWhere(
                                                (e) => e.transactionId == t.id,
                                              );
                                              await repo.save(
                                                type: 'refund',
                                                accountId: source.accountId,
                                                refundOf: t.id,
                                                amount: Money.parse(
                                                  result,
                                                  t.originalCurrencyCode,
                                                ),
                                                description:
                                                    'Visszatérítés: ${t.description}',
                                                date: DateTime.now()
                                                    .toIso8601String()
                                                    .substring(0, 10),
                                              );
                                            } catch (e) {
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(
                                                  context,
                                                ).showSnackBar(
                                                  SnackBar(
                                                    content: Text(e.toString()),
                                                  ),
                                                );
                                              }
                                            }
                                          }
                                          if (value == 'history') {
                                            final db = ref.read(
                                              databaseProvider,
                                            );
                                            final revisions =
                                                (await db
                                                        .select(
                                                          db.transactionRevisions,
                                                        )
                                                        .get())
                                                    .where(
                                                      (r) =>
                                                          r.transactionId ==
                                                          t.id,
                                                    )
                                                    .toList();
                                            if (context.mounted) {
                                              await showDialog<void>(
                                                context: context,
                                                builder: (c) => AlertDialog(
                                                  title: const Text(
                                                    'Módosítási előzmények',
                                                  ),
                                                  content: SingleChildScrollView(
                                                    child: Text(
                                                      revisions.isEmpty
                                                          ? 'Nincs előzmény.'
                                                          : revisions
                                                                .map(
                                                                  (r) =>
                                                                      '${DateTime.fromMillisecondsSinceEpoch(r.createdAt)}\n${r.snapshot}',
                                                                )
                                                                .join('\n\n'),
                                                    ),
                                                  ),
                                                  actions: [
                                                    TextButton(
                                                      onPressed: () =>
                                                          Navigator.pop(c),
                                                      child: const Text(
                                                        'Bezárás',
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              );
                                            }
                                          }
                                        },
                                        itemBuilder: (_) => [
                                          if (canEdit)
                                            const PopupMenuItem(
                                              value: 'edit',
                                              child: Text('Szerkesztés'),
                                            ),
                                          const PopupMenuItem(
                                            value: 'delete',
                                            child: Text('Törlés'),
                                          ),
                                          if (t.type == 'expense')
                                            const PopupMenuItem(
                                              value: 'refund',
                                              child: Text('Visszatérítés'),
                                            ),
                                          const PopupMenuItem(
                                            value: 'history',
                                            child: Text('Előzmények'),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  onTap: !canEdit
                                      ? null
                                      : () => context.push(
                                          '/transactions/new',
                                          extra: t,
                                        ),
                                  onLongPress: remove,
                                ),
                              ),
                            ],
                          );
                        },
                      );
              },
            ),
      ),
    ],
  );
}

class CategoryDialog extends ConsumerStatefulWidget {
  const CategoryDialog({super.key});
  @override
  ConsumerState<CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends ConsumerState<CategoryDialog> {
  final name = TextEditingController();
  String type = 'expense';
  String? parentId;
  String? error;
  bool busy = false;
  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Kategóriák'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ...ref
              .watch(categoriesProvider)
              .when(
                data: (rows) => rows
                    .map(
                      (c) => ListTile(
                        title: Text(c.name),
                        subtitle: Text(types[c.type] ?? c.type),
                        trailing: IconButton(
                          icon: const Icon(Icons.edit),
                          tooltip: 'Átnevezés',
                          onPressed: () async {
                            var newName = c.name;
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('Kategória átnevezése'),
                                content: TextFormField(
                                  initialValue: c.name,
                                  onChanged: (v) => newName = v,
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx, true),
                                    child: const Text('Mentés'),
                                  ),
                                ],
                              ),
                            );
                            if (confirmed != true || !mounted) {
                              return;
                            }
                            try {
                              await ref
                                  .read(transactionRepositoryProvider)
                                  .renameCategory(c.id, newName);
                            } catch (e) {
                              if (mounted) {
                                setState(() => error = '$e');
                              }
                            }
                          },
                        ),
                      ),
                    )
                    .toList(),
                loading: () => [const CircularProgressIndicator()],
                error: (e, s) => [const Text('Betöltési hiba')],
              ),
          TextField(
            controller: name,
            decoration: const InputDecoration(labelText: 'Új kategória neve'),
          ),
          DropdownButton<String>(
            value: type,
            items: ['income', 'expense']
                .map((t) => DropdownMenuItem(value: t, child: Text(types[t]!)))
                .toList(),
            onChanged: busy
                ? null
                : (v) => setState(() {
                    type = v!;
                    parentId = null;
                  }),
          ),
          DropdownButton<String>(
            value: parentId,
            isExpanded: true,
            hint: const Text('Főkategória (opcionális)'),
            items: [
              const DropdownMenuItem<String>(
                value: null,
                child: Text('Nincs szülő'),
              ),
              ...(ref.watch(categoriesProvider).asData?.value ?? <Category>[])
                  .where((c) => c.type == type && c.parentId == null)
                  .map(
                    (c) => DropdownMenuItem(value: c.id, child: Text(c.name)),
                  ),
            ],
            onChanged: busy ? null : (v) => setState(() => parentId = v),
          ),
          if (error != null) Text(error!),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Bezárás'),
      ),
      FilledButton(
        onPressed: busy
            ? null
            : () async {
                setState(() => busy = true);
                try {
                  await ref
                      .read(transactionRepositoryProvider)
                      .addCategory(name.text, type, parentId: parentId);
                  name.clear();
                } catch (e) {
                  error = e.toString();
                } finally {
                  if (mounted) {
                    setState(() => busy = false);
                  }
                }
              },
        child: const Text('Hozzáadás'),
      ),
    ],
  );
}

class TransactionForm extends ConsumerStatefulWidget {
  const TransactionForm({super.key, this.existing});
  final Transaction? existing;
  @override
  ConsumerState<TransactionForm> createState() => _TransactionFormState();
}

class _TransactionFormState extends ConsumerState<TransactionForm> {
  final description = TextEditingController();
  final amount = TextEditingController();
  final received = TextEditingController();
  final splitAmount = TextEditingController();
  String? secondCategory;
  bool rememberCategory = false;
  String type = 'expense';
  String? account, target, category, error;
  bool busy = false;
  bool ready = false;
  late String date;
  Future<void> suggestCategory() async {
    final name = description.text;
    final transactionType = type;
    try {
      final suggestion = await ref
          .read(transactionRepositoryProvider)
          .suggestedCategory(name, transactionType);
      if (!mounted || description.text != name || type != transactionType) {
        return;
      }
      if (suggestion == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ehhez a megnevezéshez nincs mentett szabály.'),
          ),
        );
        return;
      }
      final accepted = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const Text('Kategóriajavaslat'),
          content: Text('Javasolt kategória: ${suggestion.name}'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Mégse'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Alkalmazás'),
            ),
          ],
        ),
      );
      if (mounted && accepted == true && type == transactionType) {
        setState(() {
          category = suggestion.id;
          if (secondCategory == category) {
            secondCategory = null;
          }
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('A javaslat betöltése sikertelen.')),
        );
      }
    }
  }

  Future<bool> confirmBudgetImpact(
    String currency,
    Map<String, int> portions,
  ) async {
    final previews = await PlanningRepository(ref.read(databaseProvider))
        .previewExpense(
          date: date,
          currency: currency,
          portions: portions,
          transactionId: widget.existing?.id,
        );
    if (!mounted || previews.isEmpty) {
      return mounted;
    }
    return await showDialog<bool>(
          context: context,
          builder: (dialog) => AlertDialog(
            title: const Text('Költségkeretek mentés után'),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final preview in previews)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        '${preview.budget.name}: ${preview.remaining == null
                            ? 'hiányzó árfolyam'
                            : preview.remaining! < 0
                            ? '${Money.display(-preview.remaining!, preview.budget.currencyCode)} túllépés'
                            : '${Money.display(preview.remaining!, preview.budget.currencyCode)} marad'}',
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog, false),
                child: const Text('Vissza a szerkesztéshez'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialog, true),
                child: const Text('Mentés'),
              ),
            ],
          ),
        ) ==
        true;
  }

  @override
  void initState() {
    super.initState();
    final t = widget.existing;
    date =
        t?.transactionDate ?? DateTime.now().toIso8601String().substring(0, 10);
    if (t == null) {
      ready = true;
    } else {
      type = t.type;
      description.text = t.description;
      amount.text = Money.format(t.originalAmountMinor, t.originalCurrencyCode);
      load(t);
    }
  }

  Future<void> load(Transaction t) async {
    try {
      final db = ref.read(databaseProvider);
      final entries = await db.select(db.transactionEntries).get();
      final own = entries.where((e) => e.transactionId == t.id).toList();
      final cats = await db.select(db.transactionCategories).get();
      final targetRow = t.type == 'transfer'
          ? (await db.select(db.accounts).get()).firstWhere(
              (a) => a.id == own.firstWhere((e) => e.amountMinor > 0).accountId,
            )
          : null;
      if (!mounted) {
        return;
      }
      setState(() {
        account = own
            .firstWhere((e) => type == 'income' || e.amountMinor < 0)
            .accountId;
        if (type == 'transfer') {
          final entry = own.firstWhere((e) => e.amountMinor > 0);
          target = entry.accountId;
          final targetAccount = targetRow;
          if (targetAccount != null) {
            received.text = Money.format(
              entry.amountMinor,
              targetAccount.currencyCode,
            );
          }
        } else {
          final ownCats = cats.where((e) => e.transactionId == t.id).toList();
          category = ownCats.first.categoryId;
          if (ownCats.length > 1) {
            secondCategory = ownCats[1].categoryId;
            splitAmount.text = Money.format(
              ownCats[1].amountMinor,
              t.originalCurrencyCode,
            );
          }
        }
        ready = true;
      });
    } catch (e) {
      if (mounted) {
        setState(() => error = e.toString());
      }
    }
  }

  @override
  void dispose() {
    description.dispose();
    amount.dispose();
    received.dispose();
    splitAmount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(accountsProvider).asData?.value ?? [];
    final cats = ref.watch(categoriesProvider).asData?.value ?? [];
    final selected = accounts.where((a) => a.id == account).firstOrNull;
    final targets = accounts.where((a) => a.id != account).toList();
    final destination = targets.where((a) => a.id == target).firstOrNull;
    final foreign =
        type == 'transfer' &&
        destination != null &&
        destination.currency != selected?.currency;
    final choices = cats.where((c) => c.type == type).toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existing == null ? 'Új tranzakció' : 'Tranzakció szerkesztése',
        ),
      ),
      body: !ready
          ? Center(
              child: error == null
                  ? const CircularProgressIndicator()
                  : Text(error!),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  'Tranzakció típusa',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                DropdownButton<String>(
                  value: type,
                  isExpanded: true,
                  items: types.entries
                      .where(
                        (e) =>
                            e.key != 'refund' &&
                            (widget.existing == null || e.key != 'adjustment'),
                      )
                      .map(
                        (e) => DropdownMenuItem(
                          value: e.key,
                          child: Text(e.value),
                        ),
                      )
                      .toList(),
                  onChanged: busy
                      ? null
                      : (v) => setState(() {
                          type = v!;
                          category = null;
                          secondCategory = null;
                          target = null;
                        }),
                ),
                DropdownButton<String>(
                  value: selected?.id,
                  hint: const Text('Számla'),
                  isExpanded: true,
                  items: accounts
                      .map(
                        (a) => DropdownMenuItem(
                          value: a.id,
                          child: Text('${a.name} (${a.currency})'),
                        ),
                      )
                      .toList(),
                  onChanged: busy
                      ? null
                      : (v) => setState(() {
                          account = v;
                          target = null;
                        }),
                ),
                if (type == 'transfer')
                  DropdownButton<String>(
                    value: targets.any((a) => a.id == target) ? target : null,
                    hint: const Text('Célszámla'),
                    isExpanded: true,
                    items: targets
                        .map(
                          (a) => DropdownMenuItem(
                            value: a.id,
                            child: Text('${a.name} (${a.currency})'),
                          ),
                        )
                        .toList(),
                    onChanged: busy ? null : (v) => setState(() => target = v),
                  )
                else if (type != 'adjustment')
                  DropdownButton<String>(
                    value: choices.any((c) => c.id == category)
                        ? category
                        : null,
                    hint: const Text('Kategória'),
                    isExpanded: true,
                    items: choices
                        .map(
                          (c) => DropdownMenuItem(
                            value: c.id,
                            child: Text(
                              c.parentId == null
                                  ? c.name
                                  : '${cats.where((p) => p.id == c.parentId).firstOrNull?.name ?? ""} / ${c.name}',
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: busy
                        ? null
                        : (v) => setState(() => category = v),
                  ),
                if (type == 'expense') ...[
                  DropdownButton<String>(
                    value:
                        choices.any(
                          (c) => c.id == secondCategory && c.id != category,
                        )
                        ? secondCategory
                        : null,
                    isExpanded: true,
                    hint: const Text('Második kategória (opcionális)'),
                    items: [
                      const DropdownMenuItem<String>(
                        value: null,
                        child: Text('Nincs'),
                      ),
                      ...choices
                          .where((c) => c.id != category)
                          .map(
                            (c) => DropdownMenuItem(
                              value: c.id,
                              child: Text(c.name),
                            ),
                          ),
                    ],
                    onChanged: busy
                        ? null
                        : (v) => setState(() => secondCategory = v),
                  ),
                  if (secondCategory != null)
                    TextField(
                      controller: splitAmount,
                      decoration: const InputDecoration(
                        labelText: 'Második kategória összege',
                      ),
                    ),
                ],
                TextField(
                  controller: description,
                  enabled: !busy,
                  decoration: const InputDecoration(labelText: 'Megnevezés'),
                ),
                if (type == 'income' || type == 'expense') ...[
                  TextButton(
                    onPressed: busy ? null : suggestCategory,
                    child: const Text('Mentett kategóriajavaslat keresése'),
                  ),
                  if (category != null && secondCategory == null)
                    CheckboxListTile(
                      value: rememberCategory,
                      title: const Text(
                        'Kategória megjegyzése ehhez a megnevezéshez',
                      ),
                      onChanged: busy
                          ? null
                          : (value) => setState(
                              () => rememberCategory = value == true,
                            ),
                    ),
                ],
                TextField(
                  controller: amount,
                  keyboardType: TextInputType.numberWithOptions(
                    decimal: true,
                    signed: type == 'adjustment',
                  ),
                  decoration: InputDecoration(
                    labelText: 'Összeg (${selected?.currency ?? "–"})',
                    helperText: type == 'adjustment'
                        ? 'Pozitív összeg növeli, negatív összeg csökkenti az egyenleget.'
                        : null,
                  ),
                ),
                if (foreign)
                  TextField(
                    controller: received,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Jóváírt összeg (${destination.currency})',
                    ),
                  ),
                TextButton(
                  onPressed: busy
                      ? null
                      : () async {
                          final d = await showDatePicker(
                            context: context,
                            initialDate: DateTime.parse(date),
                            firstDate: DateTime(2000),
                            lastDate: DateTime.now(),
                          );
                          if (d != null && mounted) {
                            setState(
                              () => date = d.toIso8601String().substring(0, 10),
                            );
                          }
                        },
                  child: Text(date),
                ),
                if (error != null)
                  Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                FilledButton(
                  onPressed: busy || selected == null
                      ? null
                      : () async {
                          setState(() {
                            busy = true;
                            error = null;
                          });
                          try {
                            final total = Money.parse(
                              amount.text,
                              selected.currency,
                            );
                            final balanceChange = type == 'adjustment'
                                ? total
                                : -total;
                            if (type != 'income' &&
                                widget.existing == null &&
                                balanceChange < 0 &&
                                selected.balance + balanceChange < 0) {
                              final proceed = await showDialog<bool>(
                                context: context,
                                builder: (c) => AlertDialog(
                                  title: const Text('Negatív egyenleg'),
                                  content: const Text(
                                    'A tranzakció után negatív lesz az egyenleg. Folytatod?',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(c, false),
                                      child: const Text('Mégse'),
                                    ),
                                    TextButton(
                                      onPressed: () => Navigator.pop(c, true),
                                      child: const Text('Folytatás'),
                                    ),
                                  ],
                                ),
                              );
                              if (!mounted) {
                                return;
                              }
                              if (proceed != true) {
                                setState(() => busy = false);
                                return;
                              }
                            }
                            Map<String, int>? splits;
                            if (type == 'expense' && secondCategory != null) {
                              if (category == null ||
                                  category == secondCategory) {
                                throw StateError(
                                  'Két külön kategóriát válassz.',
                                );
                              }
                              final part = Money.parse(
                                splitAmount.text,
                                selected.currency,
                              );
                              splits = {
                                category!: total - part,
                                secondCategory!: part,
                              };
                            }
                            final chosen = category;
                            if (type == 'expense' &&
                                chosen != null &&
                                total > 0) {
                              final portions = splits ?? {chosen: total};
                              if (portions.values.every((value) => value > 0) &&
                                  !await confirmBudgetImpact(
                                    selected.currency,
                                    portions,
                                  )) {
                                if (mounted) {
                                  setState(() => busy = false);
                                }
                                return;
                              }
                            }
                            if (!mounted) {
                              return;
                            }
                            final repository = ref.read(
                              transactionRepositoryProvider,
                            );
                            await repository.db.transaction(() async {
                              await repository.save(
                                id: widget.existing?.id,
                                type: type,
                                accountId: selected.id,
                                targetId: target,
                                targetAmount: foreign
                                    ? Money.parse(
                                        received.text,
                                        destination.currency,
                                      )
                                    : null,
                                categoryId: chosen,
                                splits: splits,
                                amount: total,
                                description: description.text,
                                date: date,
                              );
                              if (rememberCategory &&
                                  chosen != null &&
                                  splits == null &&
                                  (type == 'income' || type == 'expense')) {
                                await repository.saveCategoryRule(
                                  description.text,
                                  type,
                                  chosen,
                                );
                              }
                            });
                            if (context.mounted) {
                              context.pop();
                            }
                          } catch (e) {
                            if (mounted) {
                              setState(() {
                                busy = false;
                                error = e.toString();
                              });
                            }
                          }
                        },
                  child: const Text('Mentés'),
                ),
              ],
            ),
    );
  }
}
