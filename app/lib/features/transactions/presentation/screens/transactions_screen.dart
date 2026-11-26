import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/money/money.dart';
import '../../../../infrastructure/database/app_database.dart';
import '../../../accounts/presentation/providers/account_providers.dart';
import '../providers/transaction_providers.dart';

const types = {
  'income': 'Bevétel',
  'expense': 'Kiadás',
  'transfer': 'Átvezetés',
  'refund': 'Visszatérítés',
};

class TransactionsScreen extends ConsumerWidget {
  const TransactionsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Expanded(
              child: Text('Tranzakcióim', style: TextStyle(fontSize: 24)),
            ),
            TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => const CategoryDialog(),
              ),
              child: const Text('Kategóriák'),
            ),
          ],
        ),
      ),
      Expanded(
        child: ref
            .watch(transactionsProvider)
            .when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, s) => const Center(child: Text('Betöltési hiba.')),
              data: (rows) => rows.isEmpty
                  ? const Center(child: Text('Még nincs tranzakció.'))
                  : ListView.builder(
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
                          final repo = ref.read(transactionRepositoryProvider);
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
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(content: Text(e.toString())),
                                        );
                                      }
                                    }
                                  },
                                ),
                              ),
                            );
                          }
                        }

                        return Card(
                          child: ListTile(
                            title: Text(t.description),
                            subtitle: Text(
                              '${types[t.type]} · ${t.transactionDate}',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${Money.format(t.originalAmountMinor, t.originalCurrencyCode)} ${t.originalCurrencyCode}',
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
                                      if (!context.mounted) return;

                                      final controller =
                                          TextEditingController();
                                      final result = await showDialog<String>(
                                        context: context,
                                        builder: (c) => AlertDialog(
                                          title: const Text('Visszatérítés'),
                                          content: TextField(
                                            controller: controller,
                                            decoration: const InputDecoration(
                                              labelText: 'Összeg',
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
                                                controller.text,
                                              ),
                                              child: const Text('Mentés'),
                                            ),
                                          ],
                                        ),
                                      );
                                      controller.dispose();
                                      if (result == null || !context.mounted) {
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
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                                SnackBar(
                                                  content: Text(e.toString()),
                                                ),
                                              );
                                        }
                                      }
                                    }
                                    if (value == 'history') {
                                      final db = ref.read(databaseProvider);
                                      final revisions =
                                          (await db
                                                  .select(
                                                    db.transactionRevisions,
                                                  )
                                                  .get())
                                              .where(
                                                (r) => r.transactionId == t.id,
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
                                                child: const Text('Bezárás'),
                                              ),
                                            ],
                                          ),
                                        );
                                      }
                                    }
                                  },
                                  itemBuilder: (_) => [
                                    if (t.type != 'refund')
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
                            onTap: t.type == 'refund'
                                ? null
                                : () => context.push(
                                    '/transactions/new',
                                    extra: t,
                                  ),
                            onLongPress: remove,
                          ),
                        );
                      },
                    ),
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
                    .map((c) => Text('${c.name} · ${types[c.type]}'))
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
  String type = 'expense';
  String? account, target, category, error;
  bool busy = false;
  bool ready = false;
  late String date;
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
                  'Tranzakció rögzítése',
                  style: TextStyle(fontSize: 22),
                ),
                DropdownButton<String>(
                  value: type,
                  isExpanded: true,
                  items: types.entries
                      .where((e) => e.key != 'refund')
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
                else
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
                  decoration: const InputDecoration(labelText: 'Megnevezés'),
                ),
                TextField(
                  controller: amount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Összeg (${selected?.currency ?? "–"})',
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
                            if (type != 'income' &&
                                widget.existing == null &&
                                selected.balance - total < 0) {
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
                            await ref
                                .read(transactionRepositoryProvider)
                                .save(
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
                                  categoryId: category,
                                  splits: splits,
                                  amount: Money.parse(
                                    amount.text,
                                    selected.currency,
                                  ),
                                  description: description.text,
                                  date: date,
                                );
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
