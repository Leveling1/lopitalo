import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/lab/domain/entities/lab_data.dart';
import 'package:lopitalo/features/lab/domain/repositories/lab_repository.dart';

/// Lit les données affichées par la feature « Laboratoire ».
class GetLabData extends UseCase<LabData, NoParams> {
  GetLabData(this._repository);

  final LabRepository _repository;

  @override
  Future<Either<Failure, LabData>> call(NoParams params) =>
      _repository.getLabData();
}
