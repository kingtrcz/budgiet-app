class FinancialAccount {
  const FinancialAccount({
    required this.id,
    required this.name,
    required this.type,
    required this.currency,
    required this.balance,
    this.creditLimit,
  });
  final String id, name, type, currency;
  final int balance;
  final int? creditLimit;
}

const accountTypes = {
  'bank': 'Bankszámla',
  'cash': 'Készpénz',
  'wallet': 'Digitális pénztárca',
  'savings': 'Megtakarítási számla',
  'credit': 'Hitelkártya',
  'other': 'Egyéb',
};

abstract interface class AccountRepository {
  Stream<List<FinancialAccount>> watch();
  Future<void> save(FinancialAccount account);
  Future<void> archive(String id);
}
