import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/ward/data/data_sources/local_datasource/ward_fixtures.dart';
import 'package:lopitalo/features/ward/domain/entities/ward_plan.dart';
import 'package:lopitalo/features/ward/domain/repositories/ward_repository.dart';
import 'package:lopitalo/features/ward/domain/usecases/get_ward_plan.dart';

class _FakeRepository implements WardRepository {
  _FakeRepository(this.result);

  final Either<Failure, WardPlan> result;
  int calls = 0;

  @override
  Future<Either<Failure, WardPlan>> getWardPlan() async {
    calls++;
    return result;
  }
}

void main() {
  test('renvoie les données du repository', () async {
    final repository = _FakeRepository(Right(WardFixtures.data));
    final result = await GetWardPlan(repository)(NoParams());
    expect(result, Right<Failure, WardPlan>(WardFixtures.data));
    expect(repository.calls, 1);
  });

  test("transmet l'échec du repository", () async {
    final failure = CasheFailure();
    final result = await GetWardPlan(_FakeRepository(Left(failure)))(
      NoParams(),
    );
    expect(result, Left<Failure, WardPlan>(failure));
  });
}
