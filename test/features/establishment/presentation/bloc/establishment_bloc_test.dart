import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/establishment/data/data_sources/local_datasource/establishment_fixtures.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';
import 'package:lopitalo/features/establishment/domain/repositories/establishment_repository.dart';
import 'package:lopitalo/features/establishment/domain/usecases/get_registration_draft.dart';
import 'package:lopitalo/features/establishment/presentation/bloc/establishment_bloc.dart';

class _FakeRepository implements EstablishmentRepository {
  _FakeRepository(this.result);

  final Either<Failure, RegistrationDraft> result;

  @override
  Future<Either<Failure, RegistrationDraft>> getRegistrationDraft() async =>
      result;
}

EstablishmentBloc _bloc(Either<Failure, RegistrationDraft> result) =>
    EstablishmentBloc(GetRegistrationDraft(_FakeRepository(result)));

void main() {
  test("commence à l'état initial", () {
    final bloc = _bloc(const Right(EstablishmentFixtures.data));
    expect(bloc.state.status, LoadStatus.initial);
    bloc.close();
  });

  test('charge les données', () async {
    final bloc = _bloc(const Right(EstablishmentFixtures.data));
    bloc.add(const EstablishmentRequested());
    await expectLater(
      bloc.stream,
      emitsInOrder([
        const EstablishmentState(status: LoadStatus.loading),
        const EstablishmentState(
          status: LoadStatus.success,
          data: EstablishmentFixtures.data,
        ),
      ]),
    );
    await bloc.close();
  });

  test("signale l'échec", () async {
    final failure = CasheFailure();
    final bloc = _bloc(Left(failure));
    bloc.add(const EstablishmentRequested());
    await expectLater(
      bloc.stream,
      emitsThrough(
        EstablishmentState(status: LoadStatus.failure, failure: failure),
      ),
    );
    await bloc.close();
  });
}
