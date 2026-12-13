import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:lopitalo/features/establishment/data/data_sources/remote_datasource/establishment_remote_datasource.dart';
import '../../../domain/usecases/submit_registration_test.dart'
    show validRegistration;

void main() {
  late HttpServer server;
  late SupabaseClient client;
  late EstablishmentRemoteDataSourceImpl remote;
  late List<String> requests;
  late bool confirmed;
  late bool rejectCreation;
  late bool pendingEmail;
  const user = {
    'id': '00000000-0000-0000-0000-000000000001',
    'aud': 'authenticated',
    'role': 'authenticated',
    'email': 'test@example.invalid',
    'created_at': '2026-12-01T00:00:00Z',
  };

  setUp(() async {
    requests = [];
    confirmed = false;
    rejectCreation = false;
    pendingEmail = false;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      final path = request.uri.path;
      requests.add(path);
      final body = jsonDecode(await utf8.decoder.bind(request).join()) as Map;
      request.response.headers.contentType = ContentType.json;
      request.response.headers.set('x-supabase-api-version', '2024-01-01');
      Object response;
      if (path == '/auth/v1/token') {
        request.response.statusCode = 400;
        response = {
          'code': pendingEmail ? 'email_not_confirmed' : 'invalid_credentials',
          'msg': 'Erreur fictive',
        };
      } else if (path == '/rest/v1/rpc/create_establishment') {
        expect(body['draft'], isA<Map>());
        request.response.statusCode = rejectCreation ? 500 : 200;
        response = rejectCreation
            ? {'message': 'Erreur fictive', 'code': 'XX000'}
            : {'id': 'fictif'};
      } else if (path == '/auth/v1/verify' || confirmed) {
        response = {
          'access_token': 'fictif',
          'refresh_token': 'fictif',
          'token_type': 'bearer',
          'expires_in': 3600,
          'user': user,
        };
      } else {
        expect(path, '/auth/v1/signup');
        expect(body['email'], 'test@example.invalid');
        expect(body['password'], 'Fictif12345');
        response = user;
      }
      request.response.write(jsonEncode(response));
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
    remote = EstablishmentRemoteDataSourceImpl(client: client);
  });

  tearDown(() async {
    await client.dispose();
    await server.close(force: true);
  });

  test('crée le compte en ligne puis attend la confirmation', () async {
    expect(await remote.submit(validRegistration(), 'Fictif12345'), isFalse);
    expect(requests, ['/auth/v1/token', '/auth/v1/signup']);
    await remote.verify(validRegistration(), '123456');
    expect(requests, [
      '/auth/v1/token',
      '/auth/v1/signup',
      '/auth/v1/verify',
      '/rest/v1/rpc/create_establishment',
    ]);
  });

  test('crée immédiatement l’établissement si l’e-mail est confirmé', () async {
    confirmed = true;
    expect(await remote.submit(validRegistration(), 'Fictif12345'), isTrue);
    expect(requests.last, '/rest/v1/rpc/create_establishment');
  });

  test('propage le refus du serveur sans annoncer de succès', () async {
    confirmed = true;
    rejectCreation = true;
    await expectLater(
      remote.submit(validRegistration(), 'Fictif12345'),
      throwsA(isA<PostgrestException>()),
    );
  });

  test('reprend la confirmation d’un compte déjà créé', () async {
    pendingEmail = true;
    expect(await remote.submit(validRegistration(), 'Fictif12345'), isFalse);
    expect(requests, ['/auth/v1/token']);
  });
}
