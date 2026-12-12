import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/home/data/data_sources/local_datasource/home_fixtures.dart';
import 'package:lopitalo/features/home/domain/entities/home_overview.dart';
import 'package:lopitalo/features/home/domain/repositories/home_repository.dart';
import 'package:lopitalo/features/home/domain/usecases/get_home_overview.dart';

class _FakeRepository implements HomeRepository {
  _FakeRepository(this.result);

  final Either<Failure, HomeOverview> result;
  int calls = 0;

  @override
  Future<Either<Failure, HomeOverview>> getHomeOverview() async {
    calls++;
    return result;
  }
}

void main() {
  test('renvoie les données du repository', () async {
    final repository = _FakeRepository(const Right(HomeFixtures.data));
    final result = await GetHomeOverview(repository)(NoParams());
    expect(result, const Right<Failure, HomeOverview>(HomeFixtures.data));
    expect(repository.calls, 1);
  });

  test("transmet l'échec du repository", () async {
    final failure = CasheFailure();
    final result = await GetHomeOverview(_FakeRepository(Left(failure)))(
      NoParams(),
    );
    expect(result, Left<Failure, HomeOverview>(failure));
  });
}
