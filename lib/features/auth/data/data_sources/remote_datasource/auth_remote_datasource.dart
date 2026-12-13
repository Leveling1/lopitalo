import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:lopitalo/core/errors/exeptions.dart';
import '../../models/owner_bootstrap.dart';
import '../local_datasource/auth_exceptions.dart';

/// Amorçage en ligne uniquement quand l'appareil n'est pas encore rattaché.
abstract class AuthRemoteDataSource {
  Future<OwnerBootstrap> signInOwner(String email, String password);
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  AuthRemoteDataSourceImpl({SupabaseClient? client}) : _client = client;

  final SupabaseClient? _client;

  Future<SupabaseClient> _resolveClient() async {
    if (_client != null) return _client;
    const url = String.fromEnvironment('SUPABASE_URL');
    const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
    if (url.isEmpty || key.isEmpty) {
      throw ConnectionExeption(
        message:
            'La connexion au serveur n’est pas configurée dans cette version.',
      );
    }
    // initialize est idempotent si l'inscription a déjà initialisé le client.
    await Supabase.initialize(url: url, publishableKey: key);
    return Supabase.instance.client;
  }

  @override
  Future<OwnerBootstrap> signInOwner(String email, String password) async {
    try {
      final client = await _resolveClient();
      final response = await client.auth
          .signInWithPassword(
            email: email.trim().toLowerCase(),
            password: password,
          )
          .timeout(const Duration(seconds: 20));
      if (response.session == null || response.user == null) {
        throw const WrongCredentialsException();
      }
      final json = await client
          .rpc('get_owner_bootstrap')
          .timeout(const Duration(seconds: 30));
      final bootstrap = OwnerBootstrap.fromJson(
        Map<String, dynamic>.from(json as Map),
      );
      final owner = bootstrap.tables['accounts']!.singleWhere(
        (a) => a['id'] == bootstrap.accountId,
      );
      if (owner['auth_provider_id'] != response.user!.id ||
          owner['is_owner'] != true ||
          owner['status'] != 'active' ||
          owner['id'] != bootstrap.accountId ||
          (owner['email'] as String?)?.toLowerCase() !=
              email.trim().toLowerCase()) {
        throw const OwnerAccessException();
      }
      return bootstrap;
    } on AuthException catch (error) {
      if (error.code == 'invalid_credentials') {
        throw const WrongCredentialsException();
      }
      if (error.code == 'email_not_confirmed') {
        throw const OwnerAccessException(
          'Confirmez votre adresse e-mail avant de vous connecter.',
        );
      }
      throw ConnectionExeption(
        message: 'Connexion impossible. Réessayez dans quelques instants.',
      );
    } on PostgrestException catch (error) {
      if (error.code == '42501') throw const OwnerAccessException();
      throw ConnectionExeption(
        message:
            'Impossible de récupérer votre établissement. Réessayez dans quelques instants.',
      );
    } on ConnectionExeption {
      rethrow;
    } on WrongCredentialsException {
      rethrow;
    } on OwnerAccessException {
      rethrow;
    } catch (_) {
      throw ConnectionExeption(
        message:
            'Une connexion internet est nécessaire pour récupérer votre établissement sur cet appareil. Réessayez une fois connecté.',
      );
    }
  }
}
