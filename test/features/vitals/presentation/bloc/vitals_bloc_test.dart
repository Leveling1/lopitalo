import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/vitals/data/data_sources/local_datasource/vitals_fixtures.dart';
import 'package:lopitalo/features/vitals/domain/entities/vitals_data.dart';
import 'package:lopitalo/features/vitals/domain/repositories/vitals_repository.dart';
import 'package:lopitalo/features/vitals/domain/usecases/get_vitals_data.dart';
import 'package:lopitalo/features/vitals/presentation/bloc/vitals_bloc.dart';

class _FakeRepository implements VitalsRepository {
  _FakeRepository(this.result);

  final Either<Failure, VitalsData> result;

  @override
  Future<Either<Failure, VitalsData>> getVitalsData() async => result;
}

VitalsBloc _bloc(Either<Failure, VitalsData> result) =>
    VitalsBloc(GetVitalsData(_FakeRepository(result)));

void main() {
  test("commence à l'état initial", () {
    final bloc = _bloc(const Right(VitalsFixtures.data));
    expect(bloc.state.status, LoadStatus.initial);
    bloc.close();
  });

  test('charge les données', () async {
    final bloc = _bloc(const Right(VitalsFixtures.data));
    bloc.add(const VitalsRequested());
    await expectLater(
      bloc.stream,
      emitsInOrder([
        const VitalsState(status: LoadStatus.loading),
        const VitalsState(
          status: LoadStatus.success,
          data: VitalsFixtures.data,
        ),
      ]),
    );
    await bloc.close();
  });

  test("signale l'échec", () async {
    final failure = CasheFailure();
    final bloc = _bloc(Left(failure));
    bloc.add(const VitalsRequested());
    await expectLater(
      bloc.stream,
      emitsThrough(VitalsState(status: LoadStatus.failure, failure: failure)),
    );
    await bloc.close();
  });
}
