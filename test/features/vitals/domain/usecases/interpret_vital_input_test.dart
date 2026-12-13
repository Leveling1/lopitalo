import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/clinical/vital_flags.dart';
import 'package:lopitalo/features/vitals/domain/entities/vitals_data.dart';
import 'package:lopitalo/features/vitals/domain/usecases/vitals_usecases.dart';

const _temp = VitalInputField(
  'Température',
  '',
  '°C',
  code: 'temp',
  decimals: 1,
  range: VitalRange(normalLow: 36, normalHigh: 37.5),
);

const _bp = VitalInputField(
  'Tension',
  '',
  'mmHg',
  code: 'bp',
  pair: true,
  range: VitalRange(normalLow: 100, normalHigh: 140),
);

void main() {
  const interpret = InterpretVitalInput();

  test('valeur normale', () {
    final f = interpret(_temp, '37,0');
    expect(f.alert, isFalse);
    expect(f.hint, 'Normale');
  });

  test('valeur haute : en rouge, avec la plage normale', () {
    final f = interpret(_temp, '38,6');
    expect(f.alert, isTrue);
    expect(f.hint, 'Élevée · normale 36,0–37,5');
  });

  test('tension : lue sur la systolique', () {
    expect(interpret(_bp, '135 / 85').alert, isFalse);
    expect(interpret(_bp, '160/95').hint, startsWith('Élevée'));
    expect(interpret(_bp, '135').hint, 'Écrire par ex. 120 / 80');
  });

  test('lecture des nombres', () {
    expect(parseVital('38,6', pair: false), (38.6, null));
    expect(parseVital(' 120 / 80 ', pair: true), (120.0, 80.0));
    expect(parseVital('abc', pair: false), isNull);
  });
}
