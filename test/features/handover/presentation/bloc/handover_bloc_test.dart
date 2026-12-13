import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/usecases/watch_clinical_changes.dart';
import 'package:lopitalo/features/handover/data/repositories/handover_repository_impl.dart';
import 'package:lopitalo/features/handover/domain/usecases/handover_usecases.dart';
import 'package:lopitalo/features/handover/presentation/bloc/handover_bloc.dart';

import '../../../../support/clinic_stack.dart';
import '../../../patients/patients_test_stack.dart';
import '../../handover_test_stack.dart';

void main() {
  late ClinicStack s;
  late HandoverBloc bloc;

  setUp(() async {
    s = await ClinicStack.create();
    await patientsSource(s).admit(fakeAdmission());
    final r = HandoverRepositoryImpl(handoverSource(s));
    bloc = HandoverBloc(
      getHandoverData: GetHandoverData(r, s.current),
      addHandover: AddHandover(r, s.current),
      setTaskDone: SetTaskDone(r, s.current),
      openTask: OpenTaskPatient(r, s.current),
      watch: WatchClinicalChanges(s.clinical),
    );
  });
  tearDown(() async {
    await bloc.close();
    await s.dispose();
  });

  Future<HandoverState> next(bool Function(HandoverState) test) =>
      bloc.stream.firstWhere(test);

  test('une tâche ajoutée, cochée : elle passe dans « Faites »', () async {
    bloc.add(const HandoverRequested());
    final loaded = await next((x) => x.status == LoadStatus.success);
    bloc.add(
      HandoverAdded(
        NewHandover.task('Changer le pansement', loaded.data!.taskDueTimes[0]),
      ),
    );
    final added = await next(
      (x) => x.actionStatus == LoadStatus.success && x.data!.todo.isNotEmpty,
    );
    bloc.add(HandoverTaskToggled(added.data!.todo.single));
    final done = await next(
      (x) => x.actionStatus == LoadStatus.success && x.data!.doneCount == 1,
    );
    expect(done.data!.todo, isEmpty);
  });

  test('texte vide : refusé', () async {
    bloc.add(const HandoverAdded(NewHandover.note('  ')));
    final failed = await next((x) => x.actionStatus == LoadStatus.failure);
    expect(failed.actionFailure!.message, 'Écrivez la transmission.');
  });
}
