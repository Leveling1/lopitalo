import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/patients/data/data_sources/local_datasource/patients_fixtures.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';
import 'package:lopitalo/features/patients/domain/repositories/patients_repository.dart';
import 'package:lopitalo/features/patients/domain/usecases/get_patients_data.dart';

class _FakeRepository implements PatientsRepository {
  _FakeRepository(this.result);

  final Either<Failure, PatientsData> result;
  int calls = 0;

  @override
  Future<Either<Failure, PatientsData>> getPatientsData() async {
    calls++;
    return result;
  }
}

void main() {
  test('renvoie les données du repository', () async {
    final repository = _FakeRepository(const Right(PatientsFixtures.data));
    final result = await GetPatientsData(repository)(NoParams());
    expect(result, const Right<Failure, PatientsData>(PatientsFixtures.data));
    expect(repository.calls, 1);
  });

  test("transmet l'échec du repository", () async {
    final failure = CasheFailure();
    final result = await GetPatientsData(_FakeRepository(Left(failure)))(
      NoParams(),
    );
    expect(result, Left<Failure, PatientsData>(failure));
  });
}
