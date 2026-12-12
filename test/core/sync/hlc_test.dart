import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/sync/hlc.dart';

void main() {
  test('la forme texte se relit et se trie dans l\'ordre', () {
    const a = Hlc(1765432100000, 3, 'device-a');
    expect(Hlc.parse(a.toString()), a);
    expect(
      a.toString().compareTo(
        const Hlc(1765432100000, 4, 'device-a').toString(),
      ),
      lessThan(0),
    );
    expect(
      a.toString().compareTo(
        const Hlc(1765432100001, 0, 'device-a').toString(),
      ),
      lessThan(0),
    );
  });

  test("l'horloge avance même si l'heure du téléphone recule", () {
    var wall = 1000;
    final clock = HlcClock('a', now: () => wall);
    final first = clock.next();
    wall = 500;
    final second = clock.next();
    expect(second > first, isTrue);
  });

  test("l'horloge tient compte d'un appareil en avance", () {
    final clock = HlcClock('a', now: () => 1000);
    clock.receive(const Hlc(5000, 2, 'b'));
    expect(clock.next() > const Hlc(5000, 2, 'b'), isTrue);
  });

  test('un horodatage trop loin dans le futur est refusé', () {
    final clock = HlcClock('a', now: () => 0);
    expect(
      () => clock.receive(Hlc(HlcClock.maxDrift.inMilliseconds + 1, 0, 'b')),
      throwsStateError,
    );
  });
}
