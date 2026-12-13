import 'package:cryptography/cryptography.dart' hide SecureRandom;
import 'package:lopitalo/core/security/device_keys.dart';
import 'package:lopitalo/core/security/secure_random.dart';
import 'operation_verifier.dart';
import 'transit_cipher.dart';

/// Les métadonnées mDNS ne sont jamais une preuve d’identité.
class PeerChannel {
  PeerChannel({
    required this.establishmentId,
    required this.deviceId,
    required this.keys,
    required this.key,
    required this.verifier,
    DateTime Function()? now,
  }) : now = now ?? DateTime.now;
  final String establishmentId;
  final String deviceId;
  final DeviceKeys keys;
  final SecretKey key;
  final OperationVerifier verifier;
  final DateTime Function() now;
  final _seen = <String, int>{};
  final cipher = TransitCipher();

  Future<String> pack(
    String purpose,
    Map<String, Object?> payload, {
    String? replyTo,
  }) async {
    final body = <String, Object?>{
      'v': 1,
      'establishment': establishmentId,
      'device': deviceId,
      'purpose': purpose,
      'nonce': SecureRandom.hex(24),
      'at': now().millisecondsSinceEpoch,
      'reply_to': replyTo,
      'payload': payload,
    };
    return cipher.seal(
      await TransitCipher.sign(body, keys),
      key,
      context: establishmentId,
    );
  }

  Future<Map<String, Object?>> unpack(
    String packet,
    String purpose, {
    String? replyTo,
    bool allowRevoked = false,
  }) async {
    final signed = await cipher.open(packet, key, context: establishmentId);
    final raw = Map<String, Object?>.from(signed['body'] as Map);
    final origin = await verifier.device(
      raw['device'] as String,
      allowRevoked: allowRevoked,
    );
    final body = await TransitCipher.verify(signed, origin.publicKey);
    final at = body['at'] as int;
    final nonce = body['nonce'] as String;
    final current = now().millisecondsSinceEpoch;
    _seen.removeWhere((_, expiry) => expiry < current);
    if (body['v'] != 1 ||
        body['establishment'] != establishmentId ||
        body['purpose'] != purpose ||
        body['reply_to'] != replyTo ||
        (at - current).abs() >
            (purpose == 'qr'
                    ? const Duration(hours: 24)
                    : const Duration(minutes: 5))
                .inMilliseconds ||
        nonce.length != 48 ||
        _seen.containsKey(nonce) ||
        _seen.length >= 4096) {
      throw StateError('Paquet expiré, rejoué ou destiné à un autre échange.');
    }
    _seen[nonce] = current + const Duration(minutes: 10).inMilliseconds;
    return body;
  }
}
