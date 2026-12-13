import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:lopitalo/core/security/device_keys.dart';
import 'package:lopitalo/core/security/secret_store.dart';
import 'package:lopitalo/core/sync/backend_credentials.dart';
import 'package:lopitalo/features/sync/data/backend/backend_sync_exception.dart';
import 'package:lopitalo/features/sync/data/data_sources/remote_datasource/sync_remote_datasource.dart';
import 'package:lopitalo/features/sync/domain/entities/backend_sync.dart';

void main() {
  late HttpServer server;
  late SupabaseClient client;
  late DeviceKeys keys;
  late SyncRemoteDataSource remote;
  late int status;
  late Map<String, dynamic>? envelope;
  const request = BackendSyncRequest(
    establishmentId: 'etablissement-fictif',
    deviceId: 'appareil-fictif',
    accountId: 'compte-fictif',
    operations: [],
    cursor: '7',
  );
  setUp(() async {
    status = 200;
    envelope = null;
    final secrets = MemorySecretStore();
    keys = DeviceKeys(secrets);
    await keys.create();
    final credentials = BackendCredentials(secrets, keys);
    await credentials.saveClaim(request.accountId, 'recu-fictif');
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((r) async {
      envelope =
          jsonDecode(await utf8.decoder.bind(r).join()) as Map<String, dynamic>;
      r.response.statusCode = status;
      r.response.headers.contentType = ContentType.json;
      r.response.write(
        jsonEncode(
          status == 200
              ? {
                  'protocol_version': 1,
                  'establishment_id': request.establishmentId,
                  'device_id': request.deviceId,
                  'acknowledged_ids': [],
                  'operations': [],
                  'snapshots': [],
                  'devices': [],
                  'cursor': '8',
                  'has_more': false,
                  'server_time': '2026-12-13T12:00:00Z',
                }
              : {'error': 'refus-fictif'},
        ),
      );
      await r.response.close();
    });
    client = SupabaseClient(
      'http://127.0.0.1:${server.port}',
      'cle-publique-fictive',
    );
    remote = SyncRemoteDataSourceImpl(
      client: client,
      keys: keys,
      credentials: credentials,
    );
  });
  tearDown(() async {
    await client.dispose();
    await server.close(force: true);
  });
  test(
    'envoie une enveloppe réellement signée et le reçu lié à la clé',
    () async {
      final page = await remote.exchange(request);
      expect(page.cursor, '8');
      expect(envelope!['claim_id'], 'recu-fictif');
      expect(jsonDecode(envelope!['payload'] as String)['cursor'], '7');
      expect(
        await DeviceKeys.verify(
          utf8.encode(
            jsonEncode([
              envelope!['payload'],
              envelope!['timestamp'],
              envelope!['nonce'],
            ]),
          ),
          signatureB64: envelope!['signature'] as String,
          publicKeyB64: await keys.publicKey(),
        ),
        true,
      );
    },
  );
  test(
    'un refus d’accès est présenté sans exposer les détails serveur',
    () async {
      status = 403;
      await expectLater(
        remote.exchange(request),
        throwsA(
          isA<BackendSyncException>().having(
            (e) => e.retryable,
            'réessai immédiat',
            false,
          ),
        ),
      );
    },
  );
}
