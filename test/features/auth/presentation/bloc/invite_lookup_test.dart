import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/features/auth/domain/entities/access_context.dart';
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

class _Repository extends FakeAuthRepository {
  final requests = <Completer<Either<Failure, InvitedAccount>>>[];
  @override
  Future<Either<Failure, InvitedAccount>> checkInvite(String code) {
    final pending = Completer<Either<Failure, InvitedAccount>>();
    requests.add(pending);
    return pending.future;
  }
}

void main() {
  late _Repository repo;
  late AuthBloc bloc;
  Future<void> settle() => Future<void>.delayed(Duration.zero);
  setUp(() {
    repo = _Repository();
    bloc = AuthBloc(
      getAccessContext: GetAccessContext(repo),
      getStartPoint: GetStartPoint(repo),
      getCurrentSession: GetCurrentSession(repo),
      signIn: SignIn(repo),
      checkEstablishment: CheckEstablishmentCode(repo),
      checkInvite: CheckInviteCode(repo),
      activate: ActivateAccount(repo),
      unlock: UnlockSession(repo),
    );
  });
  tearDown(() => bloc.close());

  test(
    'un QR vérifié avant le chargement de l’écran conserve sa prévisualisation',
    () async {
      bloc.add(const AuthInviteChanged('ABC234'));
      await settle();
      repo.requests.single.complete(const Right(fakeInvite));
      await settle();
      expect(bloc.state.inviteStatus, LoadStatus.success);
      expect(bloc.state.data?.invitedAccount, fakeInvite);
      bloc.add(const AuthRequested());
      await settle();
      expect(bloc.state.data?.invitedAccount, fakeInvite);
    },
  );

  test('une réponse tardive ne réactive pas un code effacé', () async {
    bloc.add(const AuthInviteChanged('ABC234'));
    await settle();
    bloc.add(const AuthInviteChanged('ABC23'));
    await settle();
    repo.requests.single.complete(const Right(fakeInvite));
    await settle();
    expect(bloc.state.inviteStatus, LoadStatus.initial);
    expect(bloc.state.data?.invitedAccount, isNull);
  });

  test('la dernière saisie prévaut sur une réponse reçue en retard', () async {
    bloc.add(const AuthInviteChanged('ABC234'));
    await settle();
    bloc.add(const AuthInviteChanged('XYZ678'));
    await settle();
    repo.requests.last.complete(
      const Left(CredentialsFailure('Code incorrect.')),
    );
    await settle();
    repo.requests.first.complete(const Right(fakeInvite));
    await settle();
    expect(bloc.state.inviteStatus, LoadStatus.failure);
    expect(bloc.state.data?.invitedAccount, isNull);
  });

  test('réessayer reprend le même code après une erreur réseau', () async {
    bloc.add(const AuthInviteChanged('ABC234'));
    await settle();
    repo.requests.single.complete(
      Left(ConnectionFailure(message: 'Internet requis')),
    );
    await settle();
    bloc.add(const AuthInviteRetried());
    await settle();
    repo.requests.last.complete(const Right(fakeInvite));
    await settle();
    expect(bloc.state.inviteStatus, LoadStatus.success);
  });
}
