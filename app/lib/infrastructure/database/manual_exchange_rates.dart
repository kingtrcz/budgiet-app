import 'package:drift/drift.dart';

import '../../core/money/money.dart';
import 'app_database.dart';
import 'reference_exchange_rates.dart';

class ManualExchangeRates {
  ManualExchangeRates(this.db);
  final AppDatabase db;

  static String normalizeRate(String input) {
    final value = input.trim().replaceAll(',', '.');
    if (!RegExp(r'^\d{1,12}(\.\d{1,12})?$').hasMatch(value) ||
        BigInt.parse(value.replaceAll('.', '')) == BigInt.zero) {
      throw const FormatException(
        'Pozitív árfolyam szükséges, legfeljebb 12 tizedesjeggyel.',
      );
    }
    return value;
  }

  Future<void> saveRate(String source, String target, String rate) async {
    if (source == target ||
        !Money.currencies.containsKey(source) ||
        !Money.currencies.containsKey(target)) {
      throw ArgumentError('Eltérő pénznemek szükségesek.');
    }
    await db
        .into(db.manualRates)
        .insert(
          ManualRatesCompanion.insert(
            source: source,
            target: target,
            rate: normalizeRate(rate),
            recordedAt: DateTime.now().toIso8601String(),
          ),
          mode: InsertMode.insertOrReplace,
        );
  }

  static int convert(
    int amount,
    String source,
    String target,
    String rate, {
    bool inverse = false,
  }) {
    final parts = normalizeRate(rate).split('.');
    final numerator = BigInt.parse(parts.join());
    final denominator = BigInt.from(10)
        .pow(parts.length == 2 ? parts[1].length : 0);
    final n =
        BigInt.from(amount).abs() *
        (inverse ? denominator : numerator) *
        BigInt.from(10).pow(Money.currencies[target]!);
    final d =
        (inverse ? numerator : denominator) *
        BigInt.from(10).pow(Money.currencies[source]!);
    final rounded = (n * BigInt.two + d) ~/ (d * BigInt.two);
    if (rounded > BigInt.from(9000000000000000)) {
      throw RangeError('Túl nagy átváltott összeg.');
    }
    return rounded.toInt() * (amount < 0 ? -1 : 1);
  }

  Future<int?> converted(int amount, String source, String target) async {
    if (source == target || amount == 0) {
      return amount;
    }
    final references = ReferenceExchangeRates(db);
    if (await references.enabled) {
      final reference = await references.cached();
      final value = reference?.convert(amount, source, target);
      if (value != null) {
        return value;
      }
    }
    final quote = await find(source, target);
    return quote == null
        ? null
        : convert(amount, source, target, quote.rate, inverse: quote.inverse);
  }

  Future<({String rate, bool inverse})?> find(
    String source,
    String target,
  ) async {
    final direct =
        await (db.select(db.manualRates)
              ..where((r) => r.source.equals(source) & r.target.equals(target)))
            .getSingleOrNull();
    if (direct != null) {
      return (rate: direct.rate, inverse: false);
    }
    final reverse =
        await (db.select(db.manualRates)
              ..where((r) => r.source.equals(target) & r.target.equals(source)))
            .getSingleOrNull();
    return reverse == null ? null : (rate: reverse.rate, inverse: true);
  }
}
