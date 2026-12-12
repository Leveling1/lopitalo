import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/ward/domain/entities/ward_plan.dart';
import 'package:lopitalo/features/ward/domain/repositories/ward_repository.dart';

/// Lit les données affichées par la feature « Plan des lits ».
class GetWardPlan extends UseCase<WardPlan, NoParams> {
  GetWardPlan(this._repository);

  final WardRepository _repository;

  @override
  Future<Either<Failure, WardPlan>> call(NoParams params) =>
      _repository.getWardPlan();
}
