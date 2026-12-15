import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/core/usecases/watch_clinical_changes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/core/session/session_cubit.dart';
import 'package:lopitalo/core/session/session_gate.dart';

class _Gate implements SessionGate {
  int openings = 0;
  int selections = 0;
  int signOuts = 0;
  @override
  Future<void> opened() async {
    openings++;
  }

  @override
  Future<void> selectService(String service) async {
    selections++;
  }

  @override
  Future<void> lock() async {}
  @override
  Future<void> signOut() async {
    signOuts++;
  }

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
  const session = Session(
    workspace: WorkspaceKind.care,
    initials: 'TF',
    fullName: 'Test Fictif',
    roleLabel: 'Rôle fictif',
    serviceName: 'Service fictif',
    establishmentName: 'Établissement fictif',
  );

  test('rafraîchir les droits et reprendre l’application ne rouvrent pas '
      'la session ni ne réinitialisent les écrans', () async {
    final gate = _Gate();
    final cubit = SessionCubit(gate, refresh: _Refresh(const Right(session)));
    addTearDown(cubit.close);
    cubit.open(session);
    expect(gate.openings, 1);
    await cubit.refreshSession();
    expect(gate.openings, 1);
    await cubit.resumed();
    expect(gate.openings, 1);
  });

  for (final failure in <Failure>[
    const StorageFailure(),
    ConnectionFailure(message: 'Hors ligne'),
    const UnknownFailure(),
  ]) {
    test(
      'rafraîchissement : $failure conserve la session et permet de réessayer',
      () async {
        final gate = _Gate();
        final refresh = _Refresh(Left(failure));
        final cubit = SessionCubit(gate, refresh: refresh);
        addTearDown(cubit.close);
        cubit.open(session);
        await cubit.resumed();
        expect(cubit.state, session);
        expect(gate.signOuts, 0);
        refresh.result = Right(session.withService('Service actualisé'));
        await cubit.refreshSession();
        expect(cubit.state?.serviceName, 'Service actualisé');
      },
    );
  }

  for (final failure in <Failure>[
    const AccessRevokedFailure('Compte suspendu'),
    const DeviceWipedFailure(),
    AuthorizationFailure(),
  ]) {
    test('rafraîchissement : $failure ferme toujours la session', () async {
      final gate = _Gate();
      final cubit = SessionCubit(gate, refresh: _Refresh(Left(failure)));
      addTearDown(cubit.close);
      cubit.open(session);
      await cubit.refreshSession();
      expect(cubit.state, isNull);
      expect(gate.signOuts, 1);
    });
  }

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
