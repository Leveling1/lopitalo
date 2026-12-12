import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/alerts_fixtures.dart';
import 'package:lopitalo/features/alerts/domain/entities/alerts_data.dart';
import 'package:lopitalo/features/alerts/domain/repositories/alerts_repository.dart';
import 'package:lopitalo/features/alerts/domain/usecases/get_alerts_data.dart';
import 'package:lopitalo/features/alerts/presentation/bloc/alerts_bloc.dart';

class _FakeRepository implements AlertsRepository {
  _FakeRepository(this.result);

  final Either<Failure, AlertsData> result;

  @override
  Future<Either<Failure, AlertsData>> getAlertsData() async => result;
}

AlertsBloc _bloc(Either<Failure, AlertsData> result) =>
    AlertsBloc(GetAlertsData(_FakeRepository(result)));

void main() {
  test("commence à l'état initial", () {
    final bloc = _bloc(const Right(AlertsFixtures.data));
    expect(bloc.state.status, LoadStatus.initial);
    bloc.close();
  });

  test('charge les données', () async {
    final bloc = _bloc(const Right(AlertsFixtures.data));
    bloc.add(const AlertsRequested());
    await expectLater(
      bloc.stream,
      emitsInOrder([
        const AlertsState(status: LoadStatus.loading),
        const AlertsState(
          status: LoadStatus.success,
          data: AlertsFixtures.data,
        ),
      ]),
    );
    await bloc.close();
  });

  test("signale l'échec", () async {
    final failure = CasheFailure();
    final bloc = _bloc(Left(failure));
    bloc.add(const AlertsRequested());
    await expectLater(
      bloc.stream,
      emitsThrough(AlertsState(status: LoadStatus.failure, failure: failure)),
    );
    await bloc.close();
  });
}
