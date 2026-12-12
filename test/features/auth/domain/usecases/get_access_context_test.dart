import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/features/auth/data/data_sources/local_datasource/auth_fixtures.dart';
import 'package:lopitalo/features/auth/domain/entities/access_context.dart';
import 'package:lopitalo/features/auth/domain/repositories/auth_repository.dart';
import 'package:lopitalo/features/auth/domain/usecases/get_access_context.dart';

class _FakeRepository implements AuthRepository {
  _FakeRepository(this.result);

  final Either<Failure, AccessContext> result;
  int calls = 0;

  @override
  Future<Either<Failure, AccessContext>> getAccessContext() async {
    calls++;
    return result;
  }

  @override
  Future<Either<Failure, Session>> signIn(String identifier) async =>
      const Right(AuthFixtures.care);
}

void main() {
  test('renvoie les données du repository', () async {
    final repository = _FakeRepository(const Right(AuthFixtures.data));
    final result = await GetAccessContext(repository)(NoParams());
    expect(result, const Right<Failure, AccessContext>(AuthFixtures.data));
    expect(repository.calls, 1);
  });

  test("transmet l'échec du repository", () async {
    final failure = CasheFailure();
    final result = await GetAccessContext(_FakeRepository(Left(failure)))(
      NoParams(),
    );
    expect(result, Left<Failure, AccessContext>(failure));
  });
}
