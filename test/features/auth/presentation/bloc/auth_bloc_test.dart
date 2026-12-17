import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/features/auth/domain/entities/start_point.dart';
import 'package:lopitalo/features/auth/domain/usecases/activate_account.dart';
import 'package:lopitalo/features/auth/domain/usecases/check_establishment_code.dart';
import 'package:lopitalo/features/auth/domain/usecases/check_invite_code.dart';
import 'package:lopitalo/features/auth/domain/usecases/get_access_context.dart';
import 'package:lopitalo/features/auth/domain/usecases/get_current_session.dart';
import 'package:lopitalo/features/auth/domain/usecases/get_start_point.dart';
import 'package:lopitalo/features/auth/domain/usecases/sign_in.dart';
import 'package:lopitalo/features/auth/domain/usecases/unlock_session.dart';
import 'package:lopitalo/features/auth/presentation/bloc/auth_bloc.dart';

import '../../fake_auth_repository.dart';

AuthBloc _bloc(FakeAuthRepository r) => AuthBloc(
  getAccessContext: GetAccessContext(r),
  getStartPoint: GetStartPoint(r),
  getCurrentSession: GetCurrentSession(r),
  signIn: SignIn(r),
  checkEstablishment: CheckEstablishmentCode(r),
  checkInvite: CheckInviteCode(r),
  activate: ActivateAccount(r),
  unlock: UnlockSession(r),
);

class StartupAuthRepository extends FakeAuthRepository {
  Either<Failure, StartPoint>? startResult;
  Either<Failure, Session> sessionResult = const Right(fakeSession);

  @override
  Future<Either<Failure, StartPoint>> getStartPoint() async =>
      startResult ?? Right(start);

  @override
  Future<Either<Failure, Session>> currentSession() async => sessionResult;
}

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  late FakeAuthRepository repo;
  late AuthBloc bloc;

  setUp(() {
    repo = FakeAuthRepository();
    bloc = _bloc(repo);
  });
  tearDown(() => bloc.close());

  test("commence à l'état initial", () {
    expect(bloc.state.status, LoadStatus.initial);
    expect(bloc.state.start, isNull);
  });

  test('charge les données', () async {
    bloc.add(const AuthRequested());
    await _settle();
    expect(bloc.state.status, LoadStatus.success);
    expect(bloc.state.data, fakeContext);
  });

  test('signale l’échec du chargement', () async {
    repo.context = const Left(StorageFailure());
    bloc.add(const AuthRequested());
    await _settle();
    expect(bloc.state.status, LoadStatus.failure);
  });

  test('démarrage : session encore ouverte', () async {
    repo.start = StartPoint.home;
    bloc.add(const AuthStartRequested());
    await _settle();
    expect(bloc.state.start, StartPoint.home);
    expect(bloc.state.session, fakeSession);
  });

  for (final failsOnSession in [false, true]) {
    test('erreur temporaire au démarrage ($failsOnSession) : réessai sans '
        'redemander les identifiants', () async {
      final repository = StartupAuthRepository()..start = StartPoint.home;
      if (failsOnSession) {
        repository.sessionResult = const Left(StorageFailure());
      } else {
        repository.startResult = const Left(StorageFailure());
      }
      final startup = _bloc(repository);
      addTearDown(startup.close);
      startup.add(const AuthStartRequested());
      await _settle();
      expect(startup.state.start, isNull);
      expect(startup.state.startFailure, isA<StorageFailure>());
      repository.startResult = null;
      repository.sessionResult = const Right(fakeSession);
      startup.add(const AuthStartRequested());
      await _settle();
      expect(startup.state.startFailure, isNull);
      expect(startup.state.start, StartPoint.home);
      expect(startup.state.session, fakeSession);
    });
  }

  test('un accès révoqué au démarrage ne rouvre pas la session', () async {
    final repository = StartupAuthRepository()
      ..start = StartPoint.home
      ..sessionResult = const Left(AccessRevokedFailure('Compte suspendu'));
    final startup = _bloc(repository);
    addTearDown(startup.close);
    startup.add(const AuthStartRequested());
    await _settle();
    expect(startup.state.start, StartPoint.signIn);
    expect(startup.state.session, isNull);
  });

  test('connexion réussie', () async {
    bloc.add(
      const AuthSignInRequested(
        'TESTEUR FICTIF ALICE',
        'MotDePasse1',
        establishmentCode: 'TST42',
      ),
    );
    await _settle();
    expect(bloc.state.signInStatus, LoadStatus.success);
    expect(bloc.state.session, fakeSession);
    expect(repo.lastEstablishmentCode, 'TST42');
  });

  test('code de l’établissement : vérifié une fois complet', () async {
    bloc.add(const AuthEstablishmentCodeChanged('TST4'));
    await _settle();
    expect(bloc.state.loginEstablishment, isNull);
    expect(bloc.state.establishmentFailure, isNull);
    bloc.add(const AuthEstablishmentCodeChanged('TST42'));
    await _settle();
    expect(bloc.state.loginEstablishment, fakeEstablishment);
    bloc.add(const AuthEstablishmentCodeChanged('ZZZZZ'));
    await _settle();
    expect(bloc.state.loginEstablishment, isNull);
    expect(bloc.state.establishmentFailure, isNotNull);
  });

  test('créateur : e-mail exigé ; personnel : code exigé', () async {
    bloc.add(const AuthSignInRequested('TESTEUR ALICE', 'MotDePasse1'));
    await _settle();
    expect(bloc.state.errorText, contains('e-mail'));
    bloc.add(
      const AuthSignInRequested(
        'TESTEUR ALICE',
        'MotDePasse1',
        establishmentCode: 'TS',
      ),
    );
    await _settle();
    expect(bloc.state.errorText, contains("code de l'établissement"));
  });

  test('mauvais mot de passe : message et essais restants', () async {
    bloc.add(const AuthSignInRequested('alice@exemple.test', 'faux'));
    await _settle();
    expect(bloc.state.signInStatus, LoadStatus.failure);
    expect(bloc.state.errorText, contains('Encore 4 essais'));
  });

  test('champs vides : refus sans appeler la base', () async {
    bloc.add(const AuthSignInRequested('', ''));
    await _settle();
    expect(bloc.state.actionFailure, isA<ValidationFailure>());
  });

  test('code puis activation', () async {
    bloc.add(const AuthRequested());
    await _settle();
    bloc.add(const AuthInviteSubmitted('abc234'));
    await _settle();
    expect(bloc.state.inviteStatus, LoadStatus.success);
    expect(bloc.state.data?.invitedAccount, fakeInvite);

    bloc.add(const AuthNewPasswordChanged('court'));
    await _settle();
    expect(bloc.state.data!.passwordRules.first.met, isFalse);

    bloc.add(const AuthActivationRequested('Nouveau123', 'Autre1234'));
    await _settle();
    expect(bloc.state.errorText, contains('différents'));

    bloc.add(const AuthActivationRequested('Nouveau123', 'Nouveau123'));
    await _settle();
    expect(bloc.state.signInStatus, LoadStatus.success);
  });

  test('code de mauvaise longueur', () async {
    bloc.add(const AuthInviteSubmitted('ABC'));
    await _settle();
    expect(bloc.state.inviteStatus, LoadStatus.failure);
  });

  test('déverrouillage', () async {
    bloc.add(const AuthUnlockRequested());
    await _settle();
    expect(bloc.state.session, fakeSession);
  });
}
