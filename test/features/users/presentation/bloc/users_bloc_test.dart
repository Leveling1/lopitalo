import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/users/data/data_sources/local_datasource/users_fixtures.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';
import 'package:lopitalo/features/users/domain/repositories/users_repository.dart';
import 'package:lopitalo/features/users/domain/usecases/get_staff_data.dart';
import 'package:lopitalo/features/users/presentation/bloc/users_bloc.dart';

class _FakeRepository implements UsersRepository {
  _FakeRepository(this.result);

  final Either<Failure, StaffData> result;

  @override
  Future<Either<Failure, StaffData>> getStaffData() async => result;
}

UsersBloc _bloc(Either<Failure, StaffData> result) =>
    UsersBloc(GetStaffData(_FakeRepository(result)));

void main() {
  test("commence à l'état initial", () {
    final bloc = _bloc(const Right(UsersFixtures.data));
    expect(bloc.state.status, LoadStatus.initial);
    bloc.close();
  });

  test('charge les données', () async {
    final bloc = _bloc(const Right(UsersFixtures.data));
    bloc.add(const UsersRequested());
    await expectLater(
      bloc.stream,
      emitsInOrder([
        const UsersState(status: LoadStatus.loading),
        const UsersState(status: LoadStatus.success, data: UsersFixtures.data),
      ]),
    );
    await bloc.close();
  });

  test("signale l'échec", () async {
    final failure = CasheFailure();
    final bloc = _bloc(Left(failure));
    bloc.add(const UsersRequested());
    await expectLater(
      bloc.stream,
      emitsThrough(UsersState(status: LoadStatus.failure, failure: failure)),
    );
    await bloc.close();
  });
}
