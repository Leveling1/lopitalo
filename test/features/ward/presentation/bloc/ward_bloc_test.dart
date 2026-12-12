import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/ward/data/data_sources/local_datasource/ward_fixtures.dart';
import 'package:lopitalo/features/ward/domain/entities/ward_plan.dart';
import 'package:lopitalo/features/ward/domain/repositories/ward_repository.dart';
import 'package:lopitalo/features/ward/domain/usecases/get_ward_plan.dart';
import 'package:lopitalo/features/ward/presentation/bloc/ward_bloc.dart';

class _FakeRepository implements WardRepository {
  _FakeRepository(this.result);

  final Either<Failure, WardPlan> result;

  @override
  Future<Either<Failure, WardPlan>> getWardPlan() async => result;
}

WardBloc _bloc(Either<Failure, WardPlan> result) =>
    WardBloc(GetWardPlan(_FakeRepository(result)));

void main() {
  test("commence à l'état initial", () {
    final bloc = _bloc(Right(WardFixtures.data));
    expect(bloc.state.status, LoadStatus.initial);
    bloc.close();
  });

  test('charge les données', () async {
    final bloc = _bloc(Right(WardFixtures.data));
    bloc.add(const WardRequested());
    await expectLater(
      bloc.stream,
      emitsInOrder([
        const WardState(status: LoadStatus.loading),
        WardState(status: LoadStatus.success, data: WardFixtures.data),
      ]),
    );
    await bloc.close();
  });

  test("signale l'échec", () async {
    final failure = CasheFailure();
    final bloc = _bloc(Left(failure));
    bloc.add(const WardRequested());
    await expectLater(
      bloc.stream,
      emitsThrough(WardState(status: LoadStatus.failure, failure: failure)),
    );
    await bloc.close();
  });
}
