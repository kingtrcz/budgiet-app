import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';

import '../../core/money/money.dart';
import 'app_database.dart';

const referenceCacheKey = 'ecbReferenceRates';

class ReferenceRates {
  const ReferenceRates(this.date, this.fetchedAt, this.quotes);

  final DateTime date;
  final DateTime fetchedAt;
  final Map<String, String> quotes;

  int? convert(int amount, String source, String target) {
    final from = quotes[source];
    final to = quotes[target];
    if (from == null || to == null) {
      return null;
    }
    (BigInt, BigInt) ratio(String quote) {
      final parts = quote.split('.');
      return (
        BigInt.parse(parts.join()),
        BigInt.from(10).pow(parts.length == 2 ? parts.last.length : 0),
      );
    }

    final (fromValue, fromScale) = ratio(from);
    final (toValue, toScale) = ratio(to);
    final shift = Money.currencies[target]! - Money.currencies[source]!;
    final n =
        BigInt.from(amount).abs() *
        toValue *
        fromScale *
        BigInt.from(10).pow(shift > 0 ? shift : 0);
    final d = toScale * fromValue * BigInt.from(10).pow(shift < 0 ? -shift : 0);
    final rounded = (n * BigInt.two + d) ~/ (d * BigInt.two);
    if (rounded > BigInt.from(9000000000000000)) {
      throw RangeError('Túl nagy átváltott összeg.');
    }
    return rounded.toInt() * (amount < 0 ? -1 : 1);
  }

  static ReferenceRates parse(String xml, DateTime fetchedAt) {
    final days = XmlDocument.parse(xml).descendants
        .whereType<XmlElement>()
        .where(
          (node) =>
              node.name.local == 'Cube' && node.getAttribute('time') != null,
        );
    if (days.length != 1) {
      throw const FormatException(
        'Az EKB válasza nem egyetlen jegyzési napot tartalmaz.',
      );
    }
    final day = days.single;
    final rawDate = day.getAttribute('time')!;
    final date = DateTime.tryParse('${rawDate}T00:00:00Z');
    final utc = fetchedAt.toUtc();
    if (date == null ||
        date.toIso8601String().substring(0, 10) != rawDate ||
        date.isAfter(DateTime.utc(utc.year, utc.month, utc.day))) {
      throw const FormatException('Érvénytelen EKB-jegyzési dátum.');
    }
    final quotes = {'EUR': '1'};
    for (final node in day.childElements.where(
      (node) => node.name.local == 'Cube',
    )) {
      final currency = node.getAttribute('currency');
      if (currency == null || !Money.currencies.containsKey(currency)) {
        continue;
      }
      final rate = node.getAttribute('rate') ?? '';
      if (!RegExp(r'^\d{1,12}(\.\d{1,12})?$').hasMatch(rate) ||
          BigInt.parse(rate.replaceAll('.', '')) == BigInt.zero ||
          quotes.containsKey(currency)) {
        throw const FormatException('Érvénytelen vagy ismétlődő EKB-árfolyam.');
      }
      quotes[currency] = rate;
    }
    if (quotes.length == 1) {
      throw const FormatException(
        'Az EKB válasza nem tartalmaz használható árfolyamot.',
      );
    }
    return ReferenceRates(date, fetchedAt, Map.unmodifiable(quotes));
  }
}

class ReferenceExchangeRates {
  ReferenceExchangeRates(this.db, {Future<String> Function()? fetch})
    : _fetch = fetch ?? _download;

  final AppDatabase db;
  final Future<String> Function() _fetch;
  static const modeKey = 'exchangeRateSource';
  static final _parsed = Expando<(String, ReferenceRates)>();

  static Future<String> _download() async {
    final response = await http
        .get(
          Uri.https(
            'www.ecb.europa.eu',
            '/stats/eurofxref/eurofxref-daily.xml',
          ),
        )
        .timeout(const Duration(seconds: 12));
    if (response.statusCode != 200 || response.bodyBytes.length > 65536) {
      throw StateError('Az EKB árfolyamai jelenleg nem tölthetők le.');
    }
    return utf8.decode(response.bodyBytes);
  }

  Future<UserSetting?> _setting(String key) => (db.select(
    db.userSettings,
  )..where((row) => row.key.equals(key))).getSingleOrNull();

  Future<bool> get enabled async => (await _setting(modeKey))?.value == 'ecb';

  Future<void> setEnabled(bool enabled) async {
    await db
        .into(db.userSettings)
        .insert(
          UserSettingsCompanion.insert(
            key: modeKey,
            value: enabled ? 'ecb' : 'manual',
          ),
          mode: InsertMode.insertOrReplace,
        );
  }

  Future<ReferenceRates?> cached() async {
    final row = await _setting(referenceCacheKey);
    if (row == null) {
      return null;
    }
    final existing = _parsed[db];
    if (existing != null && existing.$1 == row.value) {
      return existing.$2;
    }
    try {
      final data = jsonDecode(row.value) as Map<String, dynamic>;
      final result = ReferenceRates.parse(
        data['xml'] as String,
        DateTime.parse(data['fetchedAt'] as String),
      );
      _parsed[db] = (row.value, result);
      return result;
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  Future<ReferenceRates?> refresh({bool force = false, DateTime? now}) async {
    final time = (now ?? DateTime.now()).toUtc();
    final previous = await cached();
    if (!force &&
        (previous != null &&
            time.difference(previous.fetchedAt) < const Duration(hours: 12))) {
      return previous;
    }
    final xml = await _fetch();
    final incoming = ReferenceRates.parse(xml, time);
    return db.transaction(() async {
      final latest = await cached();
      if (latest != null &&
          (incoming.date.isBefore(latest.date) ||
              (incoming.date == latest.date &&
                  time.isBefore(latest.fetchedAt)))) {
        return latest;
      }
      await db
          .into(db.userSettings)
          .insert(
            UserSettingsCompanion.insert(
              key: referenceCacheKey,
              value: jsonEncode({
                'xml': xml,
                'fetchedAt': time.toIso8601String(),
              }),
            ),
            mode: InsertMode.insertOrReplace,
          );
      return incoming;
    });
  }
}
