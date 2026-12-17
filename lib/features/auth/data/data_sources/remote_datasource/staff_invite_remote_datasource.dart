import 'package:lopitalo/core/sync/backend_credentials.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:lopitalo/core/errors/exeptions.dart';
import '../../models/owner_bootstrap.dart';
import '../../../domain/entities/access_context.dart';
import '../local_datasource/auth_exceptions.dart';

abstract class StaffInviteRemoteDataSource {
  Future<InvitedAccount> check(String code);
  Future<OwnerBootstrap> claim(String code, String requestId);
}

class StaffInviteRemoteDataSourceImpl implements StaffInviteRemoteDataSource {
  StaffInviteRemoteDataSourceImpl({SupabaseClient? client, this.credentials})
    : _client = client;
  final SupabaseClient? _client;
  final BackendCredentials? credentials;

  Future<Map<String, dynamic>> _call(
    String method,
    Map<String, Object?> params,
  ) async {
    try {
      var client = _client;
      if (client == null) {
        const url = String.fromEnvironment('SUPABASE_URL');
        const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
        if (url.isEmpty || key.isEmpty) {
          throw ConnectionExeption(
            message:
                'La connexion au serveur n’est pas configurée dans cette version.',
          );
        }
        await Supabase.initialize(url: url, publishableKey: key);
        client = Supabase.instance.client;
      }
      final result = Map<String, dynamic>.from(
        await client
                .rpc(method, params: params)
                .timeout(const Duration(seconds: 30))
            as Map,
      );
      switch (result['error']) {
        case 'invalid':
          throw const InvalidInviteException();
        case 'expired':
          throw const InviteExpiredException();
        case 'used':
          throw const AlreadyActivatedException();
        case 'rate_limited':
          throw const TooManyAttemptsException(Duration(minutes: 1));
      }
      if (result.containsKey('error'))
        throw const FormatException('Réponse invalide.');
      return result;
    } on PostgrestException {
      throw ConnectionExeption(
        message:
            'Impossible de récupérer l’invitation. Réessayez dans quelques instants.',
      );
    } on InvalidInviteException {
      rethrow;
    } on InviteExpiredException {
      rethrow;
    } on AlreadyActivatedException {
      rethrow;
    } on TooManyAttemptsException {
      rethrow;
    } on ConnectionExeption {
      rethrow;
    } catch (_) {
      throw ConnectionExeption(
        message:
            'Connectez ce téléphone à Internet pour la première activation, puis réessayez. Les prochaines connexions fonctionneront hors ligne.',
      );
    }
  }

  @override
  Future<InvitedAccount> check(String code) async {
    final json = await _call('check_staff_invitation', {'p_code': code});
    return InvitedAccount(
      initials: json['initials'] as String,
      fullName: json['full_name'] as String,
      roleLabel: json['role_label'] as String,
      serviceName: json['service_name'] as String,
      // Identifiant de connexion : le nom complet, jamais le téléphone.
      identifier: (json['full_name'] as String).toUpperCase(),
      inviteCode: code,
      establishment: EstablishmentRef(
        name: json['establishment_name'] as String,
        place: json['establishment_place'] as String,
      ),
    );
  }

  @override
  Future<OwnerBootstrap> claim(String code, String requestId) async {
    final result = OwnerBootstrap.fromJson(
      await _call('claim_staff_invitation', {
        'p_code': code,
        'p_request_id': requestId,
        if (credentials != null)
          'p_public_key': await credentials!.keys.publicKey(),
      }),
    );
    await credentials?.saveClaim(result.accountId, requestId);
    return result;
  }
}
