import 'registration_locations_data.dart';

/// Pays, villes et fuseaux proposés hors ligne dans le formulaire.
abstract final class RegistrationLocation {
  static const defaultCountry = 'République démocratique du Congo';
  static String label(String country) =>
      country == defaultCountry ? 'RDC' : country;
  static const defaultCity = 'Kinshasa';
  static const defaultTimezone = 'Africa/Kinshasa';
  static final countries = List<String>.unmodifiable(
    registrationLocations.keys,
  );
  static List<String> cities(String country) => List<String>.unmodifiable(
    registrationLocations[country]?.keys ?? const <String>[],
  );
  static String? timezone(String country, String city) =>
      registrationLocations[country]?[city];
}
