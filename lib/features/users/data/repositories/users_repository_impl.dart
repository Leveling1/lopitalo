import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/users/data/data_sources/local_datasource/users_local_datasource.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';
import 'package:lopitalo/features/users/domain/repositories/users_repository.dart';

/// Lit et écrit dans la base locale ; la synchronisation se fait à part.
class UsersRepositoryImpl implements UsersRepository {
  UsersRepositoryImpl(this._local);

  final UsersLocalDataSource _local;

  @override
  Future<Either<Failure, StaffData>> getStaffData() async {
    try {
      return Right(await _local.readStaffData());
    } catch (_) {
      return Left(CasheFailure());
    }
  }
}
