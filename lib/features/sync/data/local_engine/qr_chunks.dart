import 'dart:convert';
import 'package:cryptography/cryptography.dart';

/// Fragments de paquets déjà chiffrés : jamais de données en clair dans les QR.
class QrChunks {
  static const chunkSize = 900;
  static const maxChunks = 1024;
  static Future<List<String>> split(String packet) async {
    final count = (packet.length / chunkSize).ceil();
    if (count < 1 || count > maxChunks) {
      throw const FormatException('Taille QR invalide.');
    }
    final digest = base64UrlEncode(
      (await Sha256().hash(utf8.encode(packet))).bytes,
    );
    return List.generate(
      count,
      (i) => jsonEncode({
        'v': 1,
        'id': digest,
        'index': i,
        'count': count,
        'data': packet.substring(
          i * chunkSize,
          (i + 1) * chunkSize > packet.length
              ? packet.length
              : (i + 1) * chunkSize,
        ),
      }),
    );
  }
}

/// Un seul paquet en cours ; les doublons identiques sont inoffensifs.
class QrAssembler {
  String? _id;
  int? _count;
  final Map<int, String> _parts = {};
  int get received => _parts.length;
  void reset() {
    _id = null;
    _count = null;
    _parts.clear();
  }

  Future<String?> add(String qr) async {
    if (qr.length > 1400) throw const FormatException('QR trop volumineux.');
    final value = jsonDecode(qr) as Map;
    final id = value['id'] as String;
    final index = value['index'] as int;
    final count = value['count'] as int;
    final data = value['data'] as String;
    if (value['v'] != 1 ||
        count < 1 ||
        count > QrChunks.maxChunks ||
        index < 0 ||
        index >= count ||
        data.isEmpty ||
        data.length > QrChunks.chunkSize ||
        id.length != 44) {
      throw const FormatException('Fragment QR invalide.');
    }
    if (_id != null && (_id != id || _count != count)) {
      throw const FormatException('Fragments de paquets différents.');
    }
    if (_parts.containsKey(index) && _parts[index] != data) {
      throw const FormatException('Fragment QR contradictoire.');
    }
    _id = id;
    _count = count;
    _parts[index] = data;
    if (_parts.length != count) return null;
    final packet = List.generate(count, (i) => _parts[i]!).join();
    final digest = base64UrlEncode(
      (await Sha256().hash(utf8.encode(packet))).bytes,
    );
    if (digest != id) {
      reset();
      throw const FormatException('Paquet QR altéré.');
    }
    reset();
    return packet;
  }
}
