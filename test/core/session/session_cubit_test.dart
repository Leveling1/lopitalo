import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/core/usecases/watch_clinical_changes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/core/session/session_cubit.dart';
import 'package:lopitalo/core/session/session_gate.dart';

class _Gate implements SessionGate {
  int selections = 0;
  @override
  Future<void> opened() async {}
  @override
  Future<void> selectService(String service) async {
    selections++;
  }

  @override
  Future<void> lock() async {}
  @override
  Future<void> signOut() async {}
  @override
  Future<void> paused() async {}
  @override
  Future<bool> resumed() async => false;
}

class _Refresh extends UseCase<Session, NoParams> {
  Either<Failure, Session> result;
  _Refresh(this.result);
  @override
  Future<Either<Failure, Session>> call(NoParams params) async => result;
}

void main() {
  test(
    'les droits synchronisés actualisent la session, une suspension la ferme',
    () async {
      const initial = Session(
        workspace: WorkspaceKind.care,
        initials: 'TF',
        fullName: 'Test Fictif',
        roleLabel: 'Ancien rôle',
        serviceName: 'Service fictif',
        establishmentName: 'Établissement fictif',
      );
      final changes = ClinicalContext();
      final refresh = _Refresh(
        Right(initial.withService('Autre service fictif')),
      );
      final cubit = SessionCubit(
        _Gate(),
        refresh: refresh,
        watch: WatchClinicalChanges(changes),
      );
      addTearDown(cubit.close);
      cubit.open(initial);
      final updated = cubit.stream.firstWhere(
        (s) => s?.serviceName == 'Autre service fictif',
      );
      changes.notify(ClinicalChange.access);
      await updated;
      refresh.result = Left(AuthorizationFailure());
      final closed = cubit.stream.firstWhere((s) => s == null);
      changes.notify(ClinicalChange.access);
      await closed;
      expect(cubit.state, isNull);
    },
  );

  test(
    'service déjà choisi : actualise la session sans sélectionner par nom',
    () async {
      final gate = _Gate();
      final cubit = SessionCubit(gate);
      addTearDown(cubit.close);
      cubit.reflectService('Service fictif');
      expect(cubit.state, isNull);
      cubit.open(
        const Session(
          workspace: WorkspaceKind.care,
          initials: 'TF',
          fullName: 'Test Fictif',
          roleLabel: 'Rôle fictif',
          serviceName: 'Ancien',
          establishmentName: 'Établissement fictif',
        ),
      );
      cubit.reflectService('Service fictif');
      expect(cubit.state!.serviceName, 'Service fictif');
      expect(gate.selections, 0);
    },
  );
}
