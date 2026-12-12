import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/audit/domain/entities/audit_data.dart';
import 'package:lopitalo/features/audit/domain/repositories/audit_repository.dart';

/// Lit les données affichées par la feature « Historique ».
class GetAuditData extends UseCase<AuditData, NoParams> {
  GetAuditData(this._repository);

  final AuditRepository _repository;

  @override
  Future<Either<Failure, AuditData>> call(NoParams params) =>
      _repository.getAuditData();
}
