import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/money/money.dart';
import '../../../../app/theme/app_theme.dart';
import '../../domain/account.dart';
import '../../data/account_repository.dart';

import 'package:drift/drift.dart' show OrderingTerm;

import '../providers/account_providers.dart';

class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(accountsProvider);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Számláim',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                tooltip: 'Archivált számlák',
                icon: const Icon(Icons.archive_outlined),
                onPressed: () => _archived(context, ref),
              ),
              FilledButton(
                onPressed: () => _edit(context, ref),
                child: const Text('+ Új számla'),
              ),
            ],
          ),
        ),
        Expanded(
          child: accounts.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, s) =>
                const Center(child: Text('A számlák betöltése sikertelen.')),
            data: (rows) {
              final totals = <String, int>{};
              for (final a in rows) {
                totals.update(
                  a.currency,
                  (v) => v + a.balance,
                  ifAbsent: () => a.balance,
                );
              }
              return rows.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Image.asset(
                              'assets/brand/welcome.png',
                              height: 120,
                            ),
                            const Text('Még nincs számlád.'),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: () => _edit(context, ref),
                              child: const Text('Új számla létrehozása'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      itemCount: rows.length + 1,
                      itemBuilder: (context, i) {
                        if (i == 0) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(22),
                                decoration: BoxDecoration(
                                  color: AppTheme.mint,
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Összesített egyenleg',
                                      style: TextStyle(color: AppTheme.muted),
                                    ),
                                    const SizedBox(height: 8),
                                    for (final e in totals.entries)
                                      Text(
                                        Money.display(e.value, e.key),
                                        style: const TextStyle(
                                          color: AppTheme.forest,
                                          fontSize: 27,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 24),
                              Text(
                                'Saját számlák',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 8),
                            ],
                          );
                        }
                        final a = rows[i - 1];
                        return Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: const Color(0xFFE4F0DC),
                              child: Icon(switch (a.type) {
                                'bank' => Icons.account_balance,
                                'cash' => Icons.payments,
                                'savings' => Icons.savings,
                                'credit' => Icons.credit_card,
                                _ => Icons.account_balance_wallet,
                              }, color: AppTheme.forest),
                            ),
                            title: Text(
                              a.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(accountTypes[a.type] ?? a.type),
                            trailing: Text(
                              Money.display(a.balance, a.currency),
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: a.balance < 0
                                    ? AppTheme.expense
                                    : AppTheme.forest,
                              ),
                            ),
                            onTap: () => _edit(context, ref, a),
                            onLongPress: () => _history(context, ref, a),
                          ),
                        );
                      },
                    );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _archived(BuildContext context, WidgetRef ref) async {
    final db = ref.read(databaseProvider);
    final rows = (await db.select(db.accounts).get())
        .where((a) => a.archivedAt != null)
        .toList();
    if (!context.mounted) {
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Archivált számlák'),
        content: SizedBox(
          width: 350,
          child: rows.isEmpty
              ? const Text('Nincs archivált számla.')
              : SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final a in rows)
                        ListTile(
                          title: Text(a.name),
                          trailing: TextButton(
                            child: const Text('Aktiválás'),
                            onPressed: () async {
                              await LocalAccountRepository(db).reactivate(a.id);
                              if (c.mounted) Navigator.pop(c);
                            },
                          ),
                        ),
                    ],
                  ),
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Bezárás'),
          ),
        ],
      ),
    );
  }

  Future<void> _history(
    BuildContext context,
    WidgetRef ref,
    FinancialAccount account,
  ) async {
    final db = ref.read(databaseProvider);
    final entries = (await db.select(db.transactionEntries).get())
        .where((e) => e.accountId == account.id)
        .toList();
    final transactions = {
      for (final t in await (db.select(
        db.transactions,
      )..orderBy([(t) => OrderingTerm.desc(t.transactionDate)])).get())
        t.id: t,
    };
    entries.sort(
      (a, b) => transactions[b.transactionId]!.transactionDate.compareTo(
        transactions[a.transactionId]!.transactionDate,
      ),
    );
    if (!context.mounted) {
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('${account.name} – történet'),
        content: SizedBox(
          width: 350,
          child: entries.isEmpty
              ? const Text('Nincs tranzakció.')
              : SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final e in entries)
                        ListTile(
                          title: Text(
                            transactions[e.transactionId]!.description,
                          ),
                          subtitle: Text(
                            '${transactions[e.transactionId]!.transactionDate}${transactions[e.transactionId]!.deletedAt != null ? " • Törölt" : ""}',
                          ),
                          trailing: Text(
                            Money.display(e.amountMinor, account.currency),
                          ),
                        ),
                    ],
                  ),
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Bezárás'),
          ),
        ],
      ),
    );
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref, [
    FinancialAccount? account,
  ]) async {
    final repo = ref.read(accountRepositoryProvider);
    final db = ref.read(databaseProvider);
    final setting = account == null
        ? await (db.select(
            db.userSettings,
          )..where((row) => row.key.equals('currency'))).getSingleOrNull()
        : null;
    final preferred = setting?.value;
    if (!context.mounted) {
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (_) => _AccountDialog(
        repo: repo,
        account: account,
        initialCurrency:
            preferred != null && Money.currencies.containsKey(preferred)
            ? preferred
            : 'HUF',
      ),
    );
  }
}

class _AccountDialog extends StatefulWidget {
  const _AccountDialog({
    required this.repo,
    required this.initialCurrency,
    this.account,
  });
  final AccountRepository repo;
  final String initialCurrency;
  final FinancialAccount? account;
  @override
  State<_AccountDialog> createState() => _AccountDialogState();
}

class _AccountDialogState extends State<_AccountDialog> {
  late final TextEditingController name, balance, limit;
  late String type, currency;
  String? error;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    final a = widget.account;
    type = a?.type ?? 'bank';
    currency = a?.currency ?? widget.initialCurrency;
    name = TextEditingController(text: a?.name ?? '');
    balance = TextEditingController(
      text: a == null ? '0' : Money.format(a.balance, currency),
    );
    limit = TextEditingController(
      text: a?.creditLimit == null
          ? ''
          : Money.format(a!.creditLimit!, currency),
    );
  }

  @override
  void dispose() {
    name.dispose();
    balance.dispose();
    limit.dispose();
    super.dispose();
  }

  Future<void> save({bool archive = false}) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (archive) {
        await widget.repo.archive(widget.account!.id);
      } else {
        await widget.repo.save(
          FinancialAccount(
            id: widget.account?.id ?? const Uuid().v4(),
            name: name.text,
            type: type,
            currency: currency,
            balance: Money.parse(balance.text, currency),
            creditLimit: type == 'credit'
                ? Money.parse(limit.text, currency)
                : null,
          ),
        );
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = e is FormatException
              ? e.message
              : e is StateError
              ? e.message.toString()
              : 'A mentés sikertelen. Ellenőrizd az adatokat.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.account == null ? 'Új számla' : 'Számla szerkesztése'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: name,
            enabled: !busy,
            decoration: const InputDecoration(labelText: 'Számla neve'),
          ),
          DropdownButton<String>(
            value: type,
            isExpanded: true,
            items: accountTypes.entries
                .map(
                  (e) => DropdownMenuItem(value: e.key, child: Text(e.value)),
                )
                .toList(),
            onChanged: busy || widget.account != null
                ? null
                : (v) => setState(() => type = v!),
          ),
          DropdownButton<String>(
            value: currency,
            isExpanded: true,
            items: Money.currencies.keys
                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                .toList(),
            onChanged: busy || widget.account != null
                ? null
                : (v) => setState(() => currency = v!),
          ),
          TextField(
            controller: balance,
            enabled: !busy && widget.account == null,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            decoration: const InputDecoration(labelText: 'Nyitóegyenleg'),
          ),
          if (type == 'credit')
            TextField(
              controller: limit,
              enabled: !busy,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Hitelkeret'),
            ),
          if (error != null)
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
    ),
    actions: [
      if (widget.account != null)
        TextButton(
          onPressed: busy
              ? null
              : () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: const Text('Archiválod a számlát?'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(c, false),
                          child: const Text('Mégse'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(c, true),
                          child: const Text('Archiválás'),
                        ),
                      ],
                    ),
                  );
                  if (confirmed == true && mounted) await save(archive: true);
                },
          child: const Text('Archiválás'),
        ),
      TextButton(
        onPressed: busy ? null : () => Navigator.pop(context),
        child: const Text('Mégse'),
      ),
      FilledButton(
        onPressed: busy ? null : () => save(),
        child: const Text('Mentés'),
      ),
    ],
  );
}
