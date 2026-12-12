import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/patients/data/data_sources/local_datasource/patients_fixtures.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';
import 'package:lopitalo/features/patients/domain/repositories/patients_repository.dart';
import 'package:lopitalo/features/patients/domain/usecases/get_patients_data.dart';
import 'package:lopitalo/features/patients/presentation/bloc/patients_bloc.dart';

class _FakeRepository implements PatientsRepository {
  _FakeRepository(this.result);

  final Either<Failure, PatientsData> result;

  @override
  Future<Either<Failure, PatientsData>> getPatientsData() async => result;
}

PatientsBloc _bloc(Either<Failure, PatientsData> result) =>
    PatientsBloc(GetPatientsData(_FakeRepository(result)));

void main() {
  test("commence à l'état initial", () {
    final bloc = _bloc(const Right(PatientsFixtures.data));
    expect(bloc.state.status, LoadStatus.initial);
    bloc.close();
  });

  test('charge les données', () async {
    final bloc = _bloc(const Right(PatientsFixtures.data));
    bloc.add(const PatientsRequested());
    await expectLater(
      bloc.stream,
      emitsInOrder([
        const PatientsState(status: LoadStatus.loading),
        const PatientsState(
          status: LoadStatus.success,
          data: PatientsFixtures.data,
        ),
      ]),
    );
    await bloc.close();
  });

  test("signale l'échec", () async {
    final failure = CasheFailure();
    final bloc = _bloc(Left(failure));
    bloc.add(const PatientsRequested());
    await expectLater(
      bloc.stream,
      emitsThrough(PatientsState(status: LoadStatus.failure, failure: failure)),
    );
    await bloc.close();
  });

  test('filtre les patients après la fin de la frappe', () async {
    final bloc = _bloc(const Right(PatientsFixtures.data));
    bloc.add(const PatientsRequested());
    await bloc.stream.firstWhere((s) => s.status == LoadStatus.success);
    final first = PatientsFixtures.data.patients.first;
    bloc
      ..add(const PatientsSearchChanged('x'))
      ..add(PatientsSearchChanged(first.name));
    final state = await bloc.stream.first;
    expect(state.query, first.name);
    expect(state.results, contains(first));
    await bloc.close();
  });
}
