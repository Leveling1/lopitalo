import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/home/data/data_sources/local_datasource/home_fixtures.dart';
import 'package:lopitalo/features/home/domain/entities/home_overview.dart';
import 'package:lopitalo/features/home/domain/repositories/home_repository.dart';
import 'package:lopitalo/features/home/domain/usecases/get_home_overview.dart';
import 'package:lopitalo/features/home/presentation/bloc/home_bloc.dart';

class _FakeRepository implements HomeRepository {
  _FakeRepository(this.result);

  final Either<Failure, HomeOverview> result;

  @override
  Future<Either<Failure, HomeOverview>> getHomeOverview() async => result;
}

HomeBloc _bloc(Either<Failure, HomeOverview> result) =>
    HomeBloc(GetHomeOverview(_FakeRepository(result)));

void main() {
  test("commence à l'état initial", () {
    final bloc = _bloc(const Right(HomeFixtures.data));
    expect(bloc.state.status, LoadStatus.initial);
    bloc.close();
  });

  test('charge les données', () async {
    final bloc = _bloc(const Right(HomeFixtures.data));
    bloc.add(const HomeRequested());
    await expectLater(
      bloc.stream,
      emitsInOrder([
        const HomeState(status: LoadStatus.loading),
        const HomeState(status: LoadStatus.success, data: HomeFixtures.data),
      ]),
    );
    await bloc.close();
  });

  test("signale l'échec", () async {
    final failure = CasheFailure();
    final bloc = _bloc(Left(failure));
    bloc.add(const HomeRequested());
    await expectLater(
      bloc.stream,
      emitsThrough(HomeState(status: LoadStatus.failure, failure: failure)),
    );
    await bloc.close();
  });
}
