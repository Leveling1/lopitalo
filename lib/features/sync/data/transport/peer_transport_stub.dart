import '../../domain/repositories/peer_transport.dart';

PeerTransport createPeerTransport() => UnsupportedPeerTransport();

class UnsupportedPeerTransport implements PeerTransport {
  @override
  bool get supported => false;
  @override
  Future<List<Uri>> endpoints() async => [];
  @override
  Stream<Uri> get peers => const Stream.empty();
  @override
  Future<int> start(
    String deviceId,
    Future<String> Function(String, String) handler,
  ) async => 0;
  @override
  Future<String> send(Uri peer, String path, String body) async =>
      throw UnsupportedError('Partage local indisponible sur le web.');
  @override
  Future<void> stop() async {}
}
