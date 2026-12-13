import '../../domain/repositories/peer_transport.dart';
import 'peer_transport_stub.dart'
    if (dart.library.io) 'peer_transport_native.dart'
    as platform;

PeerTransport createPeerTransport() => platform.createPeerTransport();
