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

  test('la dernière valeur reste une indication pendant la saisie', () {
    const previous = VitalInputField(
      'Température',
      '',
      '°C',
      placeholder: '37,2',
    );
    final typed = interpret(previous, '38,6');
    expect(typed.placeholder, '37,2');
    final cleared = interpret(typed, '');
    expect(cleared.placeholder, '37,2');
    expect(cleared.value, isEmpty);
    expect(cleared.hint, isNull);
  });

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
    expect(interpret(_bp, '135').hint, contains('Saisissez les deux valeurs'));
  });

  test('deux champs : saisie, correction et effacement indépendants', () {
    var field = interpret.pressure(_bp, '120', systolic: true);
    expect(field.systolic, '120');
    expect(field.diastolic, isEmpty);
    expect(field.alert, isTrue);
    field = interpret.pressure(field, '80', systolic: false);
    expect(parseVital(field.value, pair: true), (120.0, 80.0));
    expect(field.alert, isFalse);
    field = interpret.pressure(field, '130', systolic: true);
    expect(field.diastolic, '80');
    field = interpret.pressure(field, '', systolic: true);
    expect(field.diastolic, '80');
    expect(field.alert, isTrue);
    field = interpret.pressure(field, '', systolic: false);
    expect(field.value, isEmpty);
    expect(field.alert, isFalse);
  });

  test('lecture des nombres', () {
    expect(parseVital('38,6', pair: false), (38.6, null));
    expect(parseVital(' 120 / 80 ', pair: true), (120.0, 80.0));
    expect(parseVital('abc', pair: false), isNull);
  });

  test('faute de frappe signalée, y compris la tension inversée', () {
    expect(interpret(_temp, '395').hint, contains('impossible'));
    expect(interpret(_bp, '80 / 120').hint, contains('impossible'));
    expect(interpret(_bp, '250 / 140').hint, startsWith('Élevée'));
    // Autre unité choisie par l'établissement : aucune limite supposée.
    const fahrenheit = VitalInputField('Température', '', '°F', code: 'temp');
    expect(interpret(fahrenheit, '101').alert, isFalse);
  });
}
