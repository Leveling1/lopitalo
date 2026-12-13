import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:lopitalo/core/errors/exeptions.dart';

abstract class UsersRemoteDataSource {
  Future<void> publishInvitation(
    String code,
    DateTime expiresAt,
    Map<String, Object?> snapshot,
  );
  Future<void> revokeInvitation(String accountId);
}

class UsersRemoteDataSourceImpl implements UsersRemoteDataSource {
  UsersRemoteDataSourceImpl({SupabaseClient? client}) : _client = client;
  final SupabaseClient? _client;

  Future<void> _call(String method, Map<String, Object?> params) async {
    try {
      var client = _client;
      if (client == null) {
        const url = String.fromEnvironment('SUPABASE_URL');
        const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
        if (url.isEmpty || key.isEmpty)
          throw StateError('Serveur non configuré.');
        await Supabase.initialize(url: url, publishableKey: key);
        client = Supabase.instance.client;
      }
      await client
          .rpc(method, params: params)
          .timeout(const Duration(seconds: 30));
    } on PostgrestException catch (error) {
      throw ConnectionExeption(
        message: error.code == '42501'
            ? 'Le propriétaire doit se connecter en ligne avec son e-mail pour publier cette invitation.'
            : 'Invitation non publiée. Réessayez avec une connexion Internet.',
      );
    } catch (_) {
      throw ConnectionExeption(
        message:
            'Invitation non publiée. Connectez ce téléphone à Internet, puis réessayez.',
      );
    }
  }

  @override
  Future<void> publishInvitation(
    String code,
    DateTime expiresAt,
    Map<String, Object?> snapshot,
  ) => _call('publish_staff_invitation', {
    'p_code': code,
    'p_expires_at': expiresAt.toUtc().toIso8601String(),
    'p_snapshot': snapshot,
  });

  @override
  Future<void> revokeInvitation(String accountId) =>
      _call('revoke_staff_invitation', {'p_account_id': accountId});
}
