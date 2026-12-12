import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/handover/domain/entities/handover_data.dart';
import 'package:lopitalo/features/handover/domain/repositories/handover_repository.dart';

/// Lit les données affichées par la feature « Transmissions ».
class GetHandoverData extends UseCase<HandoverData, NoParams> {
  GetHandoverData(this._repository);

  final HandoverRepository _repository;

  @override
  Future<Either<Failure, HandoverData>> call(NoParams params) =>
      _repository.getHandoverData();
}
