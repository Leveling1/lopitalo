import 'dart:ui' show Locale;

import 'package:phone_input/phone_input_package.dart';

/// Pays proposés par le champ téléphone, nommés en français (noms du package
/// phone_input) et triés par nom. Calculés une seule fois.
abstract final class Countries {
  static final LocalizedCountryRegistry _registry =
      LocalizedCountryRegistry.cached(
        lookupPhoneFieldLocalization(const Locale('fr')),
      );

  /// Noms corrigés : traductions fautives du package (« Aller » pour le
  /// Togo, « dinde » pour la Turquie…) ou noms officiels trop longs.
  static const Map<IsoCode, String> _fixes = {
    IsoCode.AE: 'Émirats arabes unis',
    IsoCode.BO: 'Bolivie',
    IsoCode.CD: 'République démocratique du Congo',
    IsoCode.CG: 'République du Congo',
    IsoCode.CZ: 'République tchèque',
    IsoCode.EC: 'Équateur',
    IsoCode.EG: 'Égypte',
    IsoCode.ET: 'Éthiopie',
    IsoCode.FM: 'Micronésie',
    IsoCode.IR: 'Iran',
    IsoCode.JO: 'Jordanie',
    IsoCode.KP: 'Corée du Nord',
    IsoCode.KR: 'Corée du Sud',
    IsoCode.KW: 'Koweït',
    IsoCode.LY: 'Libye',
    IsoCode.MK: 'Macédoine du Nord',
    IsoCode.MU: 'Maurice',
    IsoCode.PS: 'Palestine',
    IsoCode.SY: 'Syrie',
    IsoCode.SZ: 'Eswatini',
    IsoCode.TG: 'Togo',
    IsoCode.TR: 'Turquie',
    IsoCode.TZ: 'Tanzanie',
    IsoCode.US: 'États-Unis',
  };

  /// Tous les pays, par ordre alphabétique.
  static final List<Country> all = [
    for (final c in _registry.whereIsoIn(IsoCode.values))
      Country(c.isoCode, _fixes[c.isoCode] ?? c.name),
  ]..sort((a, b) => _normalize(a.name).compareTo(_normalize(b.name)));

  /// Nom simplifié de chaque pays, pour la recherche.
  static final Map<IsoCode, String> _keys = {
    for (final c in all) c.isoCode: _normalize(c.name),
  };

  /// Nom du pays en français.
  static String name(IsoCode iso) =>
      _fixes[iso] ?? _registry.find(iso)?.name ?? iso.name;

  /// Indicatif du pays, avec le « + » (« +243 »).
  static String dialCode(IsoCode iso) => '+${Country(iso, '').countryCode}';

  /// Liste à afficher : [selected] en premier quand rien n'est cherché, sinon
  /// les pays dont le nom ou l'indicatif contient [query].
  static List<Country> search(String query, {required IsoCode selected}) {
    final q = _normalize(query.trim());
    if (q.isEmpty) {
      return [
        ...all.where((c) => c.isoCode == selected),
        ...all.where((c) => c.isoCode != selected),
      ];
    }
    final digits = q.replaceAll(RegExp(r'[^0-9]'), '');
    return [
      for (final c in all)
        if (_keys[c.isoCode]!.contains(q) ||
            (digits.isNotEmpty && c.countryCode.startsWith(digits)))
          c,
    ];
  }

  static const _accents = {
    'à': 'a', 'â': 'a', 'ä': 'a', 'á': 'a', 'ã': 'a', 'å': 'a', //
    'ç': 'c', 'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e', //
    'î': 'i', 'ï': 'i', 'í': 'i', 'ô': 'o', 'ö': 'o', 'ó': 'o', 'õ': 'o', //
    'ù': 'u', 'û': 'u', 'ü': 'u', 'ú': 'u', 'ÿ': 'y', 'ñ': 'n', //
    'œ': 'oe', 'æ': 'ae',
  };

  /// Minuscules, sans accents : « Éthiopie » se trouve en tapant « ethi ».
  static String _normalize(String text) {
    final buffer = StringBuffer();
    for (final ch in text.toLowerCase().split('')) {
      buffer.write(_accents[ch] ?? ch);
    }
    return buffer.toString();
  }
}
