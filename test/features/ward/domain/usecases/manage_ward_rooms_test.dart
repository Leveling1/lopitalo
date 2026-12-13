import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/features/ward/data/repositories/ward_repository_impl.dart';
import 'package:lopitalo/features/ward/domain/usecases/manage_ward_rooms.dart';
import '../../../../support/clinic_stack.dart';
import '../../ward_test_stack.dart';

void main() {
  late ClinicStack s;
  late UpdateWardRoom update;
  late DeleteWardRoom delete;
  setUp(() async {
    s = await ClinicStack.create();
    final repository = WardRepositoryImpl(wardSource(s));
    update = UpdateWardRoom(repository, s.current);
    delete = DeleteWardRoom(repository, s.current);
  });
  tearDown(() => s.dispose());

  test('nom vide et nombre de lits invalide : refus sans écriture', () async {
    final source = wardSource(s);
    final room = (await source.readPlan()).rooms.first;
    for (final params in [
      EditWardRoomParams(room.id, ' ', 'Z', 2),
      EditWardRoomParams(room.id, 'Salle Z', 'Z', 0),
      EditWardRoomParams(room.id, 'Salle Z', 'Z', 61),
    ]) {
      expect((await update(params)).isLeft(), isTrue);
    }
    expect((await source.readPlan()).rooms.first, room);
  });

  test('modification valide : nom nettoyé et série de lits', () async {
    final source = wardSource(s);
    final room = (await source.readPlan()).rooms.first;
    expect(
      (await update(
        EditWardRoomParams(room.id, ' Salle Z ', ' Z ', 3),
      )).isRight(),
      isTrue,
    );
    final result = (await source.readPlan()).rooms.first;
    expect(result.name, 'Salle Z');
    expect(result.beds.map((b) => b.bed), ['Z1', 'Z2', 'Z3']);
    expect((await delete(room.id)).isRight(), isTrue);
    expect(
      (await source.readPlan()).rooms.any((r) => r.id == room.id),
      isFalse,
    );
  });

  test('gestion réservée aux comptes autorisés', () async {
    final room = (await wardSource(s).readPlan()).rooms.first;
    final me = s.current.value;
    s.current.value = CurrentAccount(
      accountId: me.accountId,
      establishmentId: me.establishmentId,
      permissions: const {},
      wholeEstablishment: true,
      unitIds: const {},
    );
    expect(
      (await update(EditWardRoomParams(room.id, 'Salle Z', 'Z', 2))).isLeft(),
      isTrue,
    );
    expect((await delete(room.id)).isLeft(), isTrue);
  });
}
