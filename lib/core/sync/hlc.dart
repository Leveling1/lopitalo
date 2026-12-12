// Dart pur : ce fichier pourra tourner tel quel dans notre futur backend.

/// Horodatage HLC (Hybrid Logical Clock).
///
/// Reste fiable même si l'heure des téléphones est mal réglée : il avance
/// toujours, et il tient compte des horodatages reçus des autres appareils.
/// Sa forme texte se trie dans l'ordre chronologique :
/// `000001765432100000-0000-<appareil>`.
class Hlc implements Comparable<Hlc> {
  const Hlc(this.millis, this.counter, this.node);

  /// Heure en millisecondes depuis 1970.
  final int millis;

  /// Départage les événements de la même milliseconde.
  final int counter;

  /// Identifiant de l'appareil.
  final String node;

  static const _millisWidth = 15;
  static const _counterWidth = 4;

  /// Lit la forme texte produite par [toString].
  factory Hlc.parse(String value) {
    final first = value.indexOf('-');
    final second = value.indexOf('-', first + 1);
    if (first < 0 || second < 0) {
      throw FormatException('HLC invalide', value);
    }
    return Hlc(
      int.parse(value.substring(0, first)),
      int.parse(value.substring(first + 1, second), radix: 16),
      value.substring(second + 1),
    );
  }

  @override
  int compareTo(Hlc other) {
    if (millis != other.millis) return millis.compareTo(other.millis);
    if (counter != other.counter) return counter.compareTo(other.counter);
    return node.compareTo(other.node);
  }

  bool operator >(Hlc other) => compareTo(other) > 0;

  @override
  bool operator ==(Object other) =>
      other is Hlc &&
      other.millis == millis &&
      other.counter == counter &&
      other.node == node;

  @override
  int get hashCode => Object.hash(millis, counter, node);

  @override
  String toString() =>
      '${millis.toString().padLeft(_millisWidth, '0')}-'
      '${counter.toRadixString(16).padLeft(_counterWidth, '0')}-$node';
}

/// Horloge HLC d'un appareil.
class HlcClock {
  HlcClock(this.node, {Hlc? last, int Function()? now})
    : _last = last ?? Hlc(0, 0, node),
      _now = now ?? _wallClock;

  final String node;
  Hlc _last;
  final int Function() _now;

  static const _maxCounter = 0xffff;

  /// Écart maximal accepté avec l'heure d'un autre appareil (1 jour).
  static const maxDrift = Duration(days: 1);

  static int _wallClock() => DateTime.now().millisecondsSinceEpoch;

  Hlc get last => _last;

  /// Horodatage d'une modification faite sur cet appareil.
  Hlc next() {
    final wall = _now();
    final millis = wall > _last.millis ? wall : _last.millis;
    final counter = millis == _last.millis ? _last.counter + 1 : 0;
    if (counter > _maxCounter) {
      // Trop d'événements dans la même milliseconde : on avance d'une ms.
      _last = Hlc(millis + 1, 0, node);
    } else {
      _last = Hlc(millis, counter, node);
    }
    return _last;
  }

  /// Tient compte d'un horodatage reçu d'un autre appareil.
  ///
  /// Un horodatage trop loin dans le futur est refusé : il viendrait d'un
  /// téléphone très mal réglé et bloquerait toutes les horloges.
  void receive(Hlc remote) {
    final wall = _now();
    if (remote.millis - wall > maxDrift.inMilliseconds) {
      throw StateError('Horloge distante trop en avance : $remote');
    }
    final millis = [wall, _last.millis, remote.millis].reduce(_max);
    int counter;
    if (millis == _last.millis && millis == remote.millis) {
      counter = _max(_last.counter, remote.counter) + 1;
    } else if (millis == _last.millis) {
      counter = _last.counter + 1;
    } else if (millis == remote.millis) {
      counter = remote.counter + 1;
    } else {
      counter = 0;
    }
    _last = Hlc(millis, counter, node);
  }

  static int _max(int a, int b) => a > b ? a : b;
}
