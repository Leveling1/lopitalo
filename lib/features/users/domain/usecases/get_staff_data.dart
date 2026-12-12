import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';
import 'package:lopitalo/features/users/domain/repositories/users_repository.dart';

/// Lit les données affichées par la feature « Personnel ».
class GetStaffData extends UseCase<StaffData, NoParams> {
  GetStaffData(this._repository);

  final UsersRepository _repository;

  @override
  Future<Either<Failure, StaffData>> call(NoParams params) =>
      _repository.getStaffData();
}
