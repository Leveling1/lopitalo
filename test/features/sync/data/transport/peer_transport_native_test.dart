import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/features/sync/data/transport/peer_transport_native.dart';

void main() {
  test(
    'HTTP local, client libéré à l’arrêt et réutilisable au redémarrage',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final subscription = server.listen((request) async {
        final body = await utf8.decoder.bind(request).join();
        request.response.add(utf8.encode(body));
        await request.response.close();
      });
      final transport = LanPeerTransport();
      final uri = Uri(scheme: 'http', host: '127.0.0.1', port: server.port);
      try {
        expect(
          await transport.send(uri, 'exchange', 'enveloppe-chiffrée'),
          'enveloppe-chiffrée',
        );
        await transport.stop();
        expect(
          await transport.send(uri, 'exchange', 'autre-enveloppe'),
          'autre-enveloppe',
        );
      } finally {
        await transport.stop();
        await subscription.cancel();
        await server.close(force: true);
      }
    },
  );
  test(
    'refuse les adresses publiques, les noms distants et les redirections',
    () async {
      final transport = LanPeerTransport();
      for (final url in [
        'http://8.8.8.8',
        'http://example.com',
        'https://127.0.0.1',
      ]) {
        await expectLater(
          transport.send(Uri.parse(url), 'exchange', ''),
          throwsStateError,
        );
      }
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final subscription = server.listen((request) async {
        await request.drain<void>();
        request.response.statusCode = 302;
        request.response.headers.set(
          HttpHeaders.locationHeader,
          'http://example.com',
        );
        await request.response.close();
      });
      try {
        await expectLater(
          transport.send(
            Uri(scheme: 'http', host: '127.0.0.1', port: server.port),
            'exchange',
            'x',
          ),
          throwsStateError,
        );
      } finally {
        await transport.stop();
        await subscription.cancel();
        await server.close(force: true);
      }
    },
  );
}
