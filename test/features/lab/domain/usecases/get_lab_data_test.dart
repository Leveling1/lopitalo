import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/lab/data/data_sources/local_datasource/lab_fixtures.dart';
import 'package:lopitalo/features/lab/domain/entities/lab_data.dart';
import 'package:lopitalo/features/lab/domain/repositories/lab_repository.dart';
import 'package:lopitalo/features/lab/domain/usecases/get_lab_data.dart';

class _FakeRepository implements LabRepository {
  _FakeRepository(this.result);

  final Either<Failure, LabData> result;
  int calls = 0;

  @override
  Future<Either<Failure, LabData>> getLabData() async {
    calls++;
    return result;
  }
}

void main() {
  test('renvoie les données du repository', () async {
    final repository = _FakeRepository(const Right(LabFixtures.data));
    final result = await GetLabData(repository)(NoParams());
    expect(result, const Right<Failure, LabData>(LabFixtures.data));
    expect(repository.calls, 1);
  });

  test("transmet l'échec du repository", () async {
    final failure = CasheFailure();
    final result = await GetLabData(_FakeRepository(Left(failure)))(NoParams());
    expect(result, Left<Failure, LabData>(failure));
  });
}
