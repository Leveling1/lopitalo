import 'dart:convert';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import 'package:lopitalo/core/security/device_keys.dart';
import 'package:lopitalo/core/sync/backend_credentials.dart';
import '../../../domain/entities/backend_sync.dart';
import '../../../domain/repositories/sync_backend.dart';
import '../../backend/backend_page_codec.dart';
import '../../backend/backend_sync_exception.dart';

typedef PushRegistration =
    Future<String?> Function(String deviceId, String accountId);

/// Seul cet adaptateur connaît Supabase. Le moteur n'en dépend pas.
abstract class SyncRemoteDataSource implements SyncBackend {}

class SyncRemoteDataSourceImpl implements SyncRemoteDataSource {
  SyncRemoteDataSourceImpl({
    required this.keys,
    required this.credentials,
    this._client,
    this.registration,
  });
  final PushRegistration? registration;
  final DeviceKeys keys;
  final BackendCredentials credentials;
  final SupabaseClient? _client;

  @override
  String get id =>
      const String.fromEnvironment('SYNC_BACKEND_ID', defaultValue: 'supabase');

  @override
  bool get configured =>
      _client != null ||
      (const String.fromEnvironment('SUPABASE_URL').isNotEmpty &&
          const String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY').isNotEmpty);

  Future<SupabaseClient> _resolve() async {
    if (_client != null) return _client;
    await Supabase.initialize(
      url: const String.fromEnvironment('SUPABASE_URL'),
      publishableKey: const String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY'),
    );
    return Supabase.instance.client;
  }

  @override
  Future<BackendSyncPage> exchange(BackendSyncRequest request) async {
    try {
      final client = await _resolve();
      final token = await registration?.call(
        request.deviceId,
        request.accountId,
      );
      final payload = jsonEncode({
        ...request.toJson(),
        if (token != null) 'push_token': token,
      });
      final timestamp = DateTime.now().toUtc().toIso8601String();
      final nonce = const Uuid().v4();
      final response = await client.functions
          .invoke(
            'sync',
            body: {
              'payload': payload,
              'timestamp': timestamp,
              'nonce': nonce,
              'signature': await keys.sign(
                utf8.encode(jsonEncode([payload, timestamp, nonce])),
              ),
              'public_key': await keys.publicKey(),
              'claim_id': await credentials.claim(request.accountId),
            },
          )
          .timeout(const Duration(seconds: 25));
      return decodeBackendPage(response.data, request);
    } on BackendSyncException {
      rethrow;
    } on FunctionException catch (error) {
      if (error.status == 401 || error.status == 403) {
        throw BackendSyncException(
          'Accès au serveur refusé. Vérifiez l’enrôlement de cet appareil.',
          canPull: error.status == 403,
          retryable: false,
        );
      }
      if (error.status == 409 || error.status == 422 || error.status == 400) {
        throw const BackendSyncException(
          'Le serveur a refusé un lot. Les modifications restent en attente.',
          canPull: true,
          retryable: false,
        );
      }
      throw const BackendSyncException(
        'Serveur indisponible. Nouvelle tentative automatique.',
      );
    } catch (_) {
      throw const BackendSyncException(
        'Connexion indisponible. Les modifications restent sur cet appareil.',
      );
    }
  }
}
