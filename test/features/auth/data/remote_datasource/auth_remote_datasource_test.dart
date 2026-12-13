import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:lopitalo/core/errors/exeptions.dart';
import 'package:lopitalo/features/auth/data/data_sources/local_datasource/auth_exceptions.dart';
import 'package:lopitalo/features/auth/data/data_sources/remote_datasource/auth_remote_datasource.dart';
import '../owner_bootstrap_fixture.dart';

void main() {
  late HttpServer server;
  late SupabaseClient client;
  late AuthRemoteDataSource remote;
  late List<String> paths;
  late String? authError;
  late bool rejectOwner;
  late Map<String, dynamic> snapshot;

  setUp(() async {
    paths = [];
    authError = null;
    rejectOwner = false;
    snapshot = fakeOwnerBootstrapJson();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      paths.add(request.uri.path);
      request.response.headers.contentType = ContentType.json;
      request.response.headers.set('x-supabase-api-version', '2024-01-01');
      Object body;
      if (request.uri.path == '/auth/v1/token') {
        final json = jsonDecode(await utf8.decoder.bind(request).join()) as Map;
        expect(json['email'], fakeOwnerEmail);
        expect(json['password'], 'Fictif12345');
        if (authError != null) {
          request.response.statusCode = 400;
          body = {'code': authError, 'msg': 'Erreur fictive'};
        } else {
          body = {
            'access_token': 'jeton-fictif',
            'refresh_token': 'refresh-fictif',
            'expires_in': 3600,
            'token_type': 'bearer',
            'user': {
              'id': fakeOwnerAuthId,
              'aud': 'authenticated',
              'role': 'authenticated',
              'email': fakeOwnerEmail,
              'created_at': '2026-12-01T00:00:00Z',
            },
          };
        }
      } else {
        expect(request.uri.path, '/rest/v1/rpc/get_owner_bootstrap');
        expect(request.headers.value('authorization'), 'Bearer jeton-fictif');
        request.response.statusCode = rejectOwner ? 403 : 200;
        body = rejectOwner
            ? {'code': '42501', 'message': 'Refus fictif'}
            : snapshot;
      }
      request.response.write(jsonEncode(body));
      await request.response.close();
    });
    client = SupabaseClient(
      'http://127.0.0.1:${server.port}',
      'cle-publique-fictive',
      authOptions: const AuthClientOptions(
        autoRefreshToken: false,
        authFlowType: AuthFlowType.implicit,
      ),
    );
    remote = AuthRemoteDataSourceImpl(client: client);
  });
  tearDown(() async {
    await client.dispose();
    await server.close(force: true);
  });

  test(
    'authentifie puis récupère uniquement le propriétaire confirmé',
    () async {
      final data = await remote.signInOwner(
        ' OWNER@EXAMPLE.INVALID ',
        'Fictif12345',
      );
      expect(data.establishmentId, fakeEstablishmentId);
      expect(data.accountId, fakeOwnerId);
      expect(paths, ['/auth/v1/token', '/rest/v1/rpc/get_owner_bootstrap']);
    },
  );

  test('mauvais mot de passe : aucune récupération', () async {
    authError = 'invalid_credentials';
    await expectLater(
      remote.signInOwner(fakeOwnerEmail, 'Fictif12345'),
      throwsA(isA<WrongCredentialsException>()),
    );
    expect(paths, ['/auth/v1/token']);
  });

  test('e-mail non confirmé : message dédié', () async {
    authError = 'email_not_confirmed';
    await expectLater(
      remote.signInOwner(fakeOwnerEmail, 'Fictif12345'),
      throwsA(isA<OwnerAccessException>()),
    );
    expect(paths, ['/auth/v1/token']);
  });

  test(
    'une authentification seule ne confère pas le rôle administrateur',
    () async {
      rejectOwner = true;
      await expectLater(
        remote.signInOwner(fakeOwnerEmail, 'Fictif12345'),
        throwsA(isA<OwnerAccessException>()),
      );
    },
  );

  test('refuse une copie appartenant à une autre identité', () async {
    ((snapshot['tables'] as Map)['accounts'] as List)
            .first['auth_provider_id'] =
        'autre';
    await expectLater(
      remote.signInOwner(fakeOwnerEmail, 'Fictif12345'),
      throwsA(isA<OwnerAccessException>()),
    );
  });

  test('réseau indisponible : erreur de connexion', () async {
    await server.close(force: true);
    await expectLater(
      remote.signInOwner(fakeOwnerEmail, 'Fictif12345'),
      throwsA(isA<ConnectionExeption>()),
    );
  });
}
