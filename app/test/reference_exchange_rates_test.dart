import 'package:budgiet/infrastructure/database/app_database.dart';
import 'package:budgiet/infrastructure/database/manual_exchange_rates.dart';
import 'package:budgiet/infrastructure/database/reference_exchange_rates.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

String feed(String date, {String huf = '400.005'}) =>
    '''
<gesmes:Envelope xmlns:gesmes="http://www.gesmes.org/xml/2002-08-01"
    xmlns="http://www.ecb.int/vocabulary/2002-08-01/eurofxref">
  <Cube><Cube time="$date">
    <Cube rate="$huf" currency="HUF"/>
    <Cube currency="USD" rate="1.25"/>
    <Cube currency="JPY" rate="160"/>
  </Cube></Cube>
</gesmes:Envelope>
''';

void main() {
  final now = DateTime.utc(2026, 11, 30, 18);

  test('ECB cross rates keep exact rounding and respect currency scales', () {
    final rates = ReferenceRates.parse(feed('2026-11-27'), now);
    expect(rates.convert(100, 'EUR', 'HUF'), 40001);
    expect(rates.convert(-100, 'EUR', 'HUF'), -40001);
    expect(rates.convert(125, 'USD', 'HUF'), 40001);
    expect(rates.convert(40001, 'HUF', 'USD'), 125);
    expect(rates.convert(160, 'JPY', 'EUR'), 100);
    expect(rates.convert(1000, 'KWD', 'HUF'), isNull);
    expect(
      () => ReferenceRates.parse(feed('2026-12-01'), now),
      throwsFormatException,
    );
    expect(
      () => ReferenceRates.parse(feed('2026-11-27', huf: '0'), now),
      throwsFormatException,
    );
  });

  test('Failed and older updates preserve the cache; manual mode and fallback still work', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    var xml = feed('2026-11-27');
    var calls = 0;
    final service = ReferenceExchangeRates(
      db,
      fetch: () async {
        calls++;
        return xml;
      },
    );
    final conversions = ManualExchangeRates(db);
    await conversions.saveRate('EUR', 'HUF', '390');
    await conversions.saveRate('KWD', 'HUF', '1200');
    await service.setEnabled(true);
    expect(await service.cached(), isNull);
    expect(await conversions.converted(100, 'EUR', 'HUF'), 39000);
    await service.setEnabled(false);

    await service.refresh(now: now);
    await service.refresh(now: now.add(const Duration(hours: 2)));
    expect(calls, 1);
    expect(await conversions.converted(100, 'EUR', 'HUF'), 39000);
    await service.setEnabled(true);
    expect(await conversions.converted(100, 'EUR', 'HUF'), 40001);
    expect(await conversions.converted(1000, 'KWD', 'HUF'), 120000);
    xml = '<broken/>';
    await expectLater(
      service.refresh(force: true, now: now),
      throwsFormatException,
    );
    xml = feed('2026-11-26', huf: '380');
    await service.refresh(force: true, now: now);
    expect((await service.cached())?.date, DateTime.utc(2026, 11, 27));
    expect(await conversions.converted(100, 'EUR', 'HUF'), 40001);
  });
}
