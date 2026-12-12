import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/establishment/data/data_sources/local_datasource/establishment_fixtures.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';
import 'package:lopitalo/features/establishment/domain/repositories/establishment_repository.dart';
import 'package:lopitalo/features/establishment/domain/usecases/get_registration_draft.dart';

class _FakeRepository implements EstablishmentRepository {
  _FakeRepository(this.result);

  final Either<Failure, RegistrationDraft> result;
  int calls = 0;

  @override
  Future<Either<Failure, RegistrationDraft>> getRegistrationDraft() async {
    calls++;
    return result;
  }
}

void main() {
  test('renvoie les données du repository', () async {
    final repository = _FakeRepository(const Right(EstablishmentFixtures.data));
    final result = await GetRegistrationDraft(repository)(NoParams());
    expect(
      result,
      const Right<Failure, RegistrationDraft>(EstablishmentFixtures.data),
    );
    expect(repository.calls, 1);
  });

  test("transmet l'échec du repository", () async {
    final failure = CasheFailure();
    final result = await GetRegistrationDraft(_FakeRepository(Left(failure)))(
      NoParams(),
    );
    expect(result, Left<Failure, RegistrationDraft>(failure));
  });
}
