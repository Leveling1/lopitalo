import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/features/sync/data/local_engine/qr_chunks.dart';

void main() {
  test(
    'réassemble hors ordre avec doublons, puis accepte un autre paquet',
    () async {
      final packet = List.filled(4000, 'A').join();
      final chunks = await QrChunks.split(packet);
      expect(chunks.length, 5);
      final assembler = QrAssembler();
      expect(await assembler.add(chunks.last), isNull);
      expect(await assembler.add(chunks.last), isNull);
      expect(assembler.received, 1);
      for (var i = chunks.length - 2; i > 0; i--) {
        expect(await assembler.add(chunks[i]), isNull);
      }
      expect(await assembler.add(chunks.first), packet);
      expect(assembler.received, 0);
      expect(await assembler.add((await QrChunks.split('B')).single), 'B');
    },
  );
  test('ne mélange ni paquets ni contenus contradictoires', () async {
    final a = await QrChunks.split(List.filled(1000, 'a').join());
    final b = await QrChunks.split(List.filled(1000, 'b').join());
    final assembler = QrAssembler();
    await assembler.add(a.first);
    await expectLater(assembler.add(b.last), throwsFormatException);
    final bad = jsonDecode(a.first) as Map;
    bad['data'] = 'forged';
    await expectLater(assembler.add(jsonEncode(bad)), throwsFormatException);
  });
  test(
    'détecte altération finale, index invalides et tailles excessives',
    () async {
      final chunks = await QrChunks.split('a');
      final bad = jsonDecode(chunks.single) as Map;
      bad['data'] = 'b';
      await expectLater(
        QrAssembler().add(jsonEncode(bad)),
        throwsFormatException,
      );
      for (final index in [-1, 1, 999999]) {
        bad['index'] = index;
        await expectLater(
          QrAssembler().add(jsonEncode(bad)),
          throwsFormatException,
        );
      }
      await expectLater(QrChunks.split(''), throwsFormatException);
      await expectLater(
        QrChunks.split(
          List.filled(QrChunks.chunkSize * QrChunks.maxChunks + 1, 'x').join(),
        ),
        throwsFormatException,
      );
    },
  );
  test('annuler la lecture oublie les fragments du paquet précédent', () async {
    final old = await QrChunks.split(List.filled(1000, 'a').join());
    final assembler = QrAssembler();
    await assembler.add(old.first);
    assembler.reset();
    expect(
      await assembler.add((await QrChunks.split('nouveau')).single),
      'nouveau',
    );
  });
  test('un fragment manquant ne produit jamais un paquet', () async {
    final parts = await QrChunks.split(List.filled(2000, 'x').join());
    final assembler = QrAssembler();
    expect(await assembler.add(parts[0]), isNull);
    expect(await assembler.add(parts[2]), isNull);
    expect(assembler.received, 2);
  });
}
