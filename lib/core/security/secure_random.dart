import 'dart:math';
import 'dart:typed_data';

/// Hasard cryptographique.
class SecureRandom {
  SecureRandom._();

  static final Random _random = Random.secure();

  static Uint8List bytes(int length) =>
      Uint8List.fromList(List.generate(length, (_) => _random.nextInt(256)));

  static String hex(int byteLength) =>
      bytes(byteLength).map((b) => b.toRadixString(16).padLeft(2, '0')).join();

  /// Lettres et chiffres sans ceux qu'on confond (0/O, 1/I/L).
  static const readableAlphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

  /// Code lisible à recopier à la main (codes d'activation, appareils).
  static String readableCode(int length) => List.generate(
    length,
    (_) => readableAlphabet[_random.nextInt(readableAlphabet.length)],
  ).join();
}
