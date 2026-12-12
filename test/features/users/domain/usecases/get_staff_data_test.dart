import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/users/data/data_sources/local_datasource/users_fixtures.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';
import 'package:lopitalo/features/users/domain/repositories/users_repository.dart';
import 'package:lopitalo/features/users/domain/usecases/get_staff_data.dart';

class _FakeRepository implements UsersRepository {
  _FakeRepository(this.result);

  final Either<Failure, StaffData> result;
  int calls = 0;

  @override
  Future<Either<Failure, StaffData>> getStaffData() async {
    calls++;
    return result;
  }
}

void main() {
  test('renvoie les données du repository', () async {
    final repository = _FakeRepository(const Right(UsersFixtures.data));
    final result = await GetStaffData(repository)(NoParams());
    expect(result, const Right<Failure, StaffData>(UsersFixtures.data));
    expect(repository.calls, 1);
  });

  test("transmet l'échec du repository", () async {
    final failure = CasheFailure();
    final result = await GetStaffData(_FakeRepository(Left(failure)))(
      NoParams(),
    );
    expect(result, Left<Failure, StaffData>(failure));
  });
}
