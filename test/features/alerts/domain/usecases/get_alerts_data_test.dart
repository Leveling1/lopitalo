import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/alerts_fixtures.dart';
import 'package:lopitalo/features/alerts/domain/entities/alerts_data.dart';
import 'package:lopitalo/features/alerts/domain/repositories/alerts_repository.dart';
import 'package:lopitalo/features/alerts/domain/usecases/get_alerts_data.dart';

class _FakeRepository implements AlertsRepository {
  _FakeRepository(this.result);

  final Either<Failure, AlertsData> result;
  int calls = 0;

  @override
  Future<Either<Failure, AlertsData>> getAlertsData() async {
    calls++;
    return result;
  }
}

void main() {
  test('renvoie les données du repository', () async {
    final repository = _FakeRepository(const Right(AlertsFixtures.data));
    final result = await GetAlertsData(repository)(NoParams());
    expect(result, const Right<Failure, AlertsData>(AlertsFixtures.data));
    expect(repository.calls, 1);
  });

  test("transmet l'échec du repository", () async {
    final failure = CasheFailure();
    final result = await GetAlertsData(_FakeRepository(Left(failure)))(
      NoParams(),
    );
    expect(result, Left<Failure, AlertsData>(failure));
  });
}
