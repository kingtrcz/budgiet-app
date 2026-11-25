import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/money/money.dart';
import '../../domain/account.dart';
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
                child: Text('Számláim', style: TextStyle(fontSize: 24)),
              ),
              FilledButton(
                onPressed: () => _edit(context, ref),
                child: const Text('Új számla'),
              ),
            ],
          ),
        ),
        Expanded(
          child: accounts.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, s) =>
                const Center(child: Text('A számlák betöltése sikertelen.')),
            data: (rows) => rows.isEmpty
                ? const Center(child: Text('Még nincs számlád.'))
                : ListView.builder(
                    itemCount: rows.length,
                    itemBuilder: (context, i) {
                      final a = rows[i];
                      return Card(
                        child: ListTile(
                          title: Text(a.name),
                          subtitle: Text(accountTypes[a.type] ?? a.type),
                          trailing: Text(
                            '${Money.format(a.balance, a.currency)} ${a.currency}',
                          ),
                          onTap: () => _edit(context, ref, a),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref, [
    FinancialAccount? account,
  ]) async {
    final repo = ref.read(accountRepositoryProvider);
    await showDialog<void>(
      context: context,
      builder: (_) => _AccountDialog(repo: repo, account: account),
    );
  }
}

class _AccountDialog extends StatefulWidget {
  const _AccountDialog({required this.repo, this.account});
  final AccountRepository repo;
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
    currency = a?.currency ?? 'HUF';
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
