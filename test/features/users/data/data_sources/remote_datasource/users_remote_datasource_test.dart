import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:lopitalo/features/users/data/data_sources/remote_datasource/users_remote_datasource.dart';

void main() {
  test('la publication accepte HTTP 204 sans corps de réponse', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    String? path;
    Map<String, dynamic>? parameters;
    server.listen((request) async {
      path = request.uri.path;
      parameters =
          jsonDecode(await utf8.decoder.bind(request).join())
              as Map<String, dynamic>;
      request.response.statusCode = HttpStatus.noContent;
      await request.response.close();
    });
    final client = SupabaseClient(
      'http://127.0.0.1:${server.port}',
      'cle-publique-fictive',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    addTearDown(client.dispose);
    final remote = UsersRemoteDataSourceImpl(client: client);
    final expires = DateTime.utc(2026, 12, 22);
    const snapshot = {'schema_version': 1, 'tables': <String, Object?>{}};
    await expectLater(
      remote.publishInvitation('FICT12', expires, snapshot),
      completes,
    );
    expect(path, '/rest/v1/rpc/publish_staff_invitation');
    expect(parameters, {
      'p_code': 'FICT12',
      'p_expires_at': expires.toIso8601String(),
      'p_snapshot': snapshot,
    });
  });
}
