import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:lopitalo/core/errors/exeptions.dart';
import '../../models/registration_codec.dart';
import '../../../domain/entities/registration_draft.dart';

abstract class EstablishmentRemoteDataSource {
  Future<bool> submit(RegistrationDraft draft, String password);
  Future<void> verify(RegistrationDraft draft, String code);
  Future<void> resend(String email);

  /// Copie de l'établissement créé, avec les identifiants du serveur.
  Future<Map<String, dynamic>> fetchCopy();
}

/// Seule cette couche connaît Supabase. Aucun mot de passe n'est journalisé.
class EstablishmentRemoteDataSourceImpl
    implements EstablishmentRemoteDataSource {
  EstablishmentRemoteDataSourceImpl({SupabaseClient? client})
    : _injectedClient = client;

  final SupabaseClient? _injectedClient;
  static bool _initialized = false;
  static Future<void> initialize() async {
    if (_initialized) return;
    const url = String.fromEnvironment('SUPABASE_URL');
    const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
    if (url.isEmpty || key.isEmpty) return;
    await Supabase.initialize(url: url, publishableKey: key);
    _initialized = true;
  }

  SupabaseClient get _client {
    if (_injectedClient != null) return _injectedClient;
    if (!_initialized) {
      throw ConnectionExeption(
        message:
            'La connexion au serveur n’est pas configurée dans cette version de l’application. Votre brouillon est conservé.',
      );
    }
    return Supabase.instance.client;
  }

  @override
  Future<bool> submit(RegistrationDraft draft, String password) async {
    if (_injectedClient == null) await initialize();
    final email = draft.admin.email.trim().toLowerCase();
    // Une confirmation déjà réalisée permet de reprendre après une coupure.
    if (_client.auth.currentUser?.email != email ||
        _client.auth.currentSession == null) {
      try {
        await _client.auth.signInWithPassword(email: email, password: password);
      } on AuthException catch (error) {
        if (error.code == 'email_not_confirmed') return false;
        if (error.code != 'invalid_credentials') rethrow;
        final response = await _client.auth.signUp(
          email: email,
          password: password,
        );
        if (response.session == null) return false;
      }
    }
    await _create(draft);
    return true;
  }

  Future<void> _create(RegistrationDraft draft) async {
    await _client.rpc(
      'create_establishment',
      params: {'draft': RegistrationCodec.encode(draft)},
    );
  }

  @override
  Future<void> verify(RegistrationDraft draft, String code) async {
    if (_injectedClient == null) await initialize();
    if (_client.auth.currentSession == null ||
        _client.auth.currentUser?.email !=
            draft.admin.email.trim().toLowerCase()) {
      await _client.auth.verifyOTP(
        email: draft.admin.email.trim().toLowerCase(),
        token: code.trim(),
        type: OtpType.signup,
      );
    }
    await _create(draft);
  }

  @override
  Future<Map<String, dynamic>> fetchCopy() async {
    if (_injectedClient == null) await initialize();
    try {
      final json = await _client
          .rpc('get_owner_bootstrap')
          .timeout(const Duration(seconds: 30));
      return Map<String, dynamic>.from(json as Map);
    } catch (_) {
      throw ConnectionExeption(
        message:
            'L’établissement est créé, mais ce téléphone n’a pas pu le '
            'récupérer. Vérifiez la connexion, puis réessayez.',
      );
    }
  }

  @override
  Future<void> resend(String email) async {
    if (_injectedClient == null) await initialize();
    await _client.auth.resend(
      type: OtpType.signup,
      email: email.trim().toLowerCase(),
    );
  }
}
