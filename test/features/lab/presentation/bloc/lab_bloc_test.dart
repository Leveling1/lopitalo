import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/lab/data/data_sources/local_datasource/lab_fixtures.dart';
import 'package:lopitalo/features/lab/domain/entities/lab_data.dart';
import 'package:lopitalo/features/lab/domain/repositories/lab_repository.dart';
import 'package:lopitalo/features/lab/domain/usecases/get_lab_data.dart';
import 'package:lopitalo/features/lab/presentation/bloc/lab_bloc.dart';

class _FakeRepository implements LabRepository {
  _FakeRepository(this.result);

  final Either<Failure, LabData> result;

  @override
  Future<Either<Failure, LabData>> getLabData() async => result;
}

LabBloc _bloc(Either<Failure, LabData> result) =>
    LabBloc(GetLabData(_FakeRepository(result)));

void main() {
  test("commence à l'état initial", () {
    final bloc = _bloc(const Right(LabFixtures.data));
    expect(bloc.state.status, LoadStatus.initial);
    bloc.close();
  });

  test('charge les données', () async {
    final bloc = _bloc(const Right(LabFixtures.data));
    bloc.add(const LabRequested());
    await expectLater(
      bloc.stream,
      emitsInOrder([
        const LabState(status: LoadStatus.loading),
        const LabState(status: LoadStatus.success, data: LabFixtures.data),
      ]),
    );
    await bloc.close();
  });

  test("signale l'échec", () async {
    final failure = CasheFailure();
    final bloc = _bloc(Left(failure));
    bloc.add(const LabRequested());
    await expectLater(
      bloc.stream,
      emitsThrough(LabState(status: LoadStatus.failure, failure: failure)),
    );
    await bloc.close();
  });
}
