import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/audit/data/data_sources/local_datasource/audit_local_datasource.dart';
import 'package:lopitalo/features/audit/domain/entities/audit_data.dart';
import 'package:lopitalo/features/audit/domain/repositories/audit_repository.dart';

/// Lit et écrit dans la base locale ; la synchronisation se fait à part.
class AuditRepositoryImpl implements AuditRepository {
  AuditRepositoryImpl(this._local);

  final AuditLocalDataSource _local;

  @override
  Future<Either<Failure, AuditData>> getAuditData() async {
    try {
      return Right(await _local.readAuditData());
    } catch (_) {
      return Left(CasheFailure());
    }
  }
}
