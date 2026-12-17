import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:lopitalo/features/auth/data/data_sources/local_datasource/auth_exceptions.dart';
import 'package:lopitalo/features/auth/data/data_sources/remote_datasource/staff_invite_remote_datasource.dart';

void main() {
  late HttpServer server;
  late SupabaseClient client;
  late StaffInviteRemoteDataSource remote;
  late Object reply;
  late String path;
  late Map parameters;
  setUp(() async {
    reply = {
      'initials': 'FI',
      'full_name': 'Fictif Invitation',
      'role_label': 'Rôle fictif',
      'service_name': 'Service fictif',
      'identifier': 'FICTIF-invite',
      'establishment_name': 'Établissement fictif',
      'establishment_place': 'Test',
    };
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      path = request.uri.path;
      parameters = jsonDecode(await utf8.decoder.bind(request).join()) as Map;
      request.response.headers.contentType = ContentType.json;
      request.response.write(jsonEncode(reply));
      await request.response.close();
    });
    client = SupabaseClient(
      'http://127.0.0.1:${server.port}',
      'cle-publique-fictive',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    remote = StaffInviteRemoteDataSourceImpl(client: client);
  });
  tearDown(() async {
    await client.dispose();
    await server.close(force: true);
  });
  test(
    'vérifie le code sans demander de connexion préalable à un compte',
    () async {
      final result = await remote.check('FICT12');
      expect(path, '/rest/v1/rpc/check_staff_invitation');
      expect(parameters, {'p_code': 'FICT12'});
      expect(result.establishment!.name, 'Établissement fictif');
      expect(result.identifier, 'FICTIF INVITATION');
    },
  );
  test(
    'traduit les erreurs de code, expiration, usage unique et limitation',
    () async {
      for (final entry in <String, Matcher>{
        'invalid': isA<InvalidInviteException>(),
        'expired': isA<InviteExpiredException>(),
        'used': isA<AlreadyActivatedException>(),
        'rate_limited': isA<TooManyAttemptsException>(),
      }.entries) {
        reply = {'error': entry.key};
        await expectLater(remote.check('FICT12'), throwsA(entry.value));
      }
    },
  );
  test(
    'l’activation transmet le secret de reprise pour une réponse perdue',
    () async {
      reply = {'error': 'used'};
      await expectLater(
        remote.claim('FICT12', '00000000-0000-0000-0000-000000000001'),
        throwsA(isA<AlreadyActivatedException>()),
      );
      expect(path, '/rest/v1/rpc/claim_staff_invitation');
      expect(
        parameters['p_request_id'],
        '00000000-0000-0000-0000-000000000001',
      );
    },
  );
}
