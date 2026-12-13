/// Interface commune des transports ; aucune dépendance Flutter ou réseau.
abstract class PeerTransport {
  bool get supported;
  Stream<Uri> get peers;
  Future<List<Uri>> endpoints();
  Future<int> start(
    String deviceId,
    Future<String> Function(String path, String body) handler,
  );
  Future<String> send(Uri peer, String path, String body);
  Future<void> stop();
}
