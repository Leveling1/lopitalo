import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/vitals/domain/entities/vitals_data.dart';
import 'package:lopitalo/features/vitals/domain/repositories/vitals_repository.dart';

/// Lit les données affichées par la feature « Signes vitaux ».
class GetVitalsData extends UseCase<VitalsData, NoParams> {
  GetVitalsData(this._repository);

  final VitalsRepository _repository;

  @override
  Future<Either<Failure, VitalsData>> call(NoParams params) =>
      _repository.getVitalsData();
}
