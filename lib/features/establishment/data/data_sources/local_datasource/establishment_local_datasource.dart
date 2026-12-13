import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/registration_codec.dart';
import '../../../domain/entities/registration_draft.dart';
import 'establishment_fixtures.dart';

/// Brouillon durable sur l'appareil, sans secret d'authentification.
class EstablishmentLocalDataSource {
  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();
  static const _key = 'establishment_registration_v1';
  Future<RegistrationDraft> readRegistrationDraft() async {
    final raw = await _preferences.getString(_key);
    return raw == null
        ? EstablishmentFixtures.data
        : RegistrationCodec.decode(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> save(RegistrationDraft draft) =>
      _preferences.setString(_key, jsonEncode(RegistrationCodec.encode(draft)));
}
