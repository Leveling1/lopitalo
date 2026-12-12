import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/auth/data/data_sources/local_datasource/auth_fixtures.dart';
import 'package:lopitalo/features/auth/domain/entities/access_context.dart';
import 'package:lopitalo/features/auth/domain/repositories/auth_repository.dart';
import 'package:lopitalo/features/auth/domain/usecases/get_access_context.dart';
import 'package:lopitalo/features/auth/domain/usecases/sign_in.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/features/auth/presentation/bloc/auth_bloc.dart';

class _FakeRepository implements AuthRepository {
  _FakeRepository(this.result);

  final Either<Failure, AccessContext> result;

  @override
  Future<Either<Failure, AccessContext>> getAccessContext() async => result;

  @override
  Future<Either<Failure, Session>> signIn(String identifier) async =>
      Right(AuthFixtures.accounts[identifier] ?? AuthFixtures.care);
}

AuthBloc _bloc(Either<Failure, AccessContext> result) {
  final repository = _FakeRepository(result);
  return AuthBloc(GetAccessContext(repository), SignIn(repository));
}

void main() {
  test("commence à l'état initial", () {
    final bloc = _bloc(const Right(AuthFixtures.data));
    expect(bloc.state.status, LoadStatus.initial);
    bloc.close();
  });

  test('charge les données', () async {
    final bloc = _bloc(const Right(AuthFixtures.data));
    bloc.add(const AuthRequested());
    await expectLater(
      bloc.stream,
      emitsInOrder([
        const AuthState(status: LoadStatus.loading),
        const AuthState(status: LoadStatus.success, data: AuthFixtures.data),
      ]),
    );
    await bloc.close();
  });

  test("signale l'échec", () async {
    final failure = CasheFailure();
    final bloc = _bloc(Left(failure));
    bloc.add(const AuthRequested());
    await expectLater(
      bloc.stream,
      emitsThrough(AuthState(status: LoadStatus.failure, failure: failure)),
    );
    await bloc.close();
  });

  test("ouvre la session du compte de l'identifiant", () async {
    final bloc = _bloc(const Right(AuthFixtures.data));
    bloc.add(const AuthSignInRequested('m.kalala'));
    await expectLater(
      bloc.stream,
      emitsThrough(
        const AuthState(
          signInStatus: LoadStatus.success,
          session: AuthFixtures.direction,
        ),
      ),
    );
    await bloc.close();
  });
}
