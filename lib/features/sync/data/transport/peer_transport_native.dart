import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:bonsoir/bonsoir.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf;
import '../../domain/repositories/peer_transport.dart';
import '../local_engine/transit_cipher.dart';

PeerTransport createPeerTransport() => LanPeerTransport();

class LanPeerTransport implements PeerTransport {
  static const serviceType = '_lopitalo._tcp';
  final _peers = StreamController<Uri>.broadcast();
  HttpServer? _server;
  BonsoirBroadcast? _broadcast;
  BonsoirDiscovery? _discovery;
  StreamSubscription<BonsoirDiscoveryEvent>? _subscription;
  HttpClient? _client;
  HttpClient get _http =>
      _client ??= HttpClient()..connectionTimeout = const Duration(seconds: 10);
  @override
  bool get supported => true;
  @override
  Future<List<Uri>> endpoints() async => [
    for (final network in await NetworkInterface.list(
      type: InternetAddressType.IPv4,
    ))
      for (final address in network.addresses)
        if (isLocal(address))
          Uri(scheme: 'http', host: address.address, port: _server?.port ?? 0),
  ];
  @override
  Stream<Uri> get peers => _peers.stream;
  @override
  Future<int> start(
    String deviceId,
    Future<String> Function(String, String) handler,
  ) async {
    if (_server != null) return _server!.port;
    try {
      _server = await shelf.serve(
        (Request request) async {
          try {
            if (request.method != 'POST' ||
                !{'exchange', 'enroll', 'key'}.contains(request.url.path)) {
              return Response.notFound('');
            }
            final body = await _read(request.read());
            final response = await handler(
              request.url.path,
              body,
            ).timeout(const Duration(seconds: 45));
            return Response.ok(
              response,
              headers: {
                'content-type': 'application/octet-stream',
                'cache-control': 'no-store',
              },
            );
          } catch (_) {
            return Response(400, body: 'Échange refusé.');
          }
        },
        InternetAddress.anyIPv4,
        0,
      );
      _broadcast = BonsoirBroadcast(
        service: BonsoirService(
          name: 'Lopitalo-$deviceId',
          type: serviceType,
          port: _server!.port,
        ),
      );
      await _broadcast!.initialize();
      await _broadcast!.start();
      final discovery = _discovery = BonsoirDiscovery(type: serviceType);
      await discovery.initialize();
      _subscription = discovery.eventStream!.listen((event) {
        if (event is BonsoirDiscoveryServiceFoundEvent) {
          if (event.service.name != 'Lopitalo-$deviceId') {
            unawaited(
              event.service
                  .resolve(discovery.serviceResolver)
                  .catchError((Object _) {}),
            );
          }
        } else if (event is BonsoirDiscoveryServiceResolvedEvent &&
            event.service.name != 'Lopitalo-$deviceId') {
          for (final host in event.service.hostAddresses) {
            final ip = InternetAddress.tryParse(host);
            if (ip == null ||
                ip.type != InternetAddressType.IPv4 ||
                !isLocal(ip)) {
              continue;
            }
            _peers.add(
              Uri(scheme: 'http', host: host, port: event.service.port),
            );
          }
        }
      });
      await discovery.start();
      return _server!.port;
    } catch (_) {
      await stop();
      rethrow;
    }
  }

  static bool isLocal(InternetAddress ip) {
    final b = ip.rawAddress;
    return ip.isLoopback ||
        b[0] == 10 ||
        (b[0] == 172 && b[1] >= 16 && b[1] <= 31) ||
        (b[0] == 192 && b[1] == 168) ||
        (b[0] == 169 && b[1] == 254);
  }

  @override
  Future<String> send(Uri peer, String path, String body) async {
    final address = InternetAddress.tryParse(peer.host);
    if (peer.scheme != 'http' ||
        peer.userInfo.isNotEmpty ||
        address == null ||
        address.type != InternetAddressType.IPv4 ||
        !isLocal(address)) {
      throw StateError('Adresse locale requise.');
    }
    final request = await _http
        .postUrl(peer.replace(path: '/$path'))
        .timeout(const Duration(seconds: 10));
    request.followRedirects = false;
    request.headers.contentType = ContentType.binary;
    request.add(utf8.encode(body));
    final response = await request.close().timeout(const Duration(seconds: 45));
    if (response.statusCode != 200) {
      await response.drain<void>();
      throw StateError('Échange refusé.');
    }
    return _read(response);
  }

  Future<String> _read(Stream<List<int>> stream) async {
    final bytes = <int>[];
    final elapsed = Stopwatch()..start();
    await for (final chunk in stream.timeout(const Duration(seconds: 15))) {
      if (elapsed.elapsed > const Duration(seconds: 45)) {
        throw StateError('Délai dépassé.');
      }
      if (bytes.length + chunk.length > TransitCipher.maxBytes * 2) {
        throw StateError('Paquet trop volumineux.');
      }
      bytes.addAll(chunk);
    }
    return utf8.decode(bytes);
  }

  @override
  Future<void> stop() async {
    await _subscription?.cancel();
    _subscription = null;
    if (_discovery?.isReady ?? false) await _discovery!.stop();
    _discovery = null;
    if (_broadcast?.isReady ?? false) await _broadcast!.stop();
    _broadcast = null;
    await _server?.close(force: true);
    _server = null;
    _client?.close(force: true);
    _client = null;
  }
}
