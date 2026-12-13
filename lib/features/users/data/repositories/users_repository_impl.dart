import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/users/data/data_sources/local_datasource/users_local_datasource.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';
import 'package:lopitalo/features/users/domain/repositories/users_repository.dart';

/// Lit et écrit dans la base locale ; la synchronisation se fait à part.
class UsersRepositoryImpl implements UsersRepository {
  UsersRepositoryImpl(this._local);

  final UsersLocalDataSource _local;

  @override
  Future<Either<Failure, StaffData>> getStaffData(String? selectedId) =>
      _guard(() => _local.readStaff(selectedId));

  @override
  Future<Either<Failure, IssuedCode>> createAccount(NewStaff staff) =>
      _guard(() => _local.createAccount(staff));

  @override
  Future<Either<Failure, IssuedCode>> issueCode(String accountId) =>
      _guard(() => _local.issueCode(accountId));

  @override
  Future<Either<Failure, Unit>> setSuspended(
    String accountId,
    bool suspended,
  ) => _guard(() async {
    await _local.setSuspended(accountId, suspended);
    return unit;
  });

  static Future<Either<Failure, T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Right(await run());
    } on StaffActionException catch (e) {
      return Left(ValidationFailure(e.message));
    } catch (_) {
      return const Left(StorageFailure());
    }
  }
}
