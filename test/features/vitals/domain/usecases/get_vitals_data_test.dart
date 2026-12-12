import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/vitals/data/data_sources/local_datasource/vitals_fixtures.dart';
import 'package:lopitalo/features/vitals/domain/entities/vitals_data.dart';
import 'package:lopitalo/features/vitals/domain/repositories/vitals_repository.dart';
import 'package:lopitalo/features/vitals/domain/usecases/get_vitals_data.dart';

class _FakeRepository implements VitalsRepository {
  _FakeRepository(this.result);

  final Either<Failure, VitalsData> result;
  int calls = 0;

  @override
  Future<Either<Failure, VitalsData>> getVitalsData() async {
    calls++;
    return result;
  }
}

void main() {
  test('renvoie les données du repository', () async {
    final repository = _FakeRepository(const Right(VitalsFixtures.data));
    final result = await GetVitalsData(repository)(NoParams());
    expect(result, const Right<Failure, VitalsData>(VitalsFixtures.data));
    expect(repository.calls, 1);
  });

  test("transmet l'échec du repository", () async {
    final failure = CasheFailure();
    final result = await GetVitalsData(_FakeRepository(Left(failure)))(
      NoParams(),
    );
    expect(result, Left<Failure, VitalsData>(failure));
  });
}
