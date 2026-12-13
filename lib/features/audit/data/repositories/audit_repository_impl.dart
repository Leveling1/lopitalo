import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/features/audit/domain/entities/audit_filter.dart';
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
  Future<Either<Failure, AuditData>> getAuditData([
    AuditFilter filter = const AuditFilter(),
  ]) => _guard(() => _local.readAuditData(filter));

  @override
  Future<Either<Failure, AuditData>> getRecordAccesses(AuditFilter filter) =>
      _guard(() => _local.readAuditData(filter, true));

  Future<Either<Failure, AuditData>> _guard(
    Future<AuditData> Function() read,
  ) async {
    try {
      return Right(await read());
    } catch (_) {
      return const Left(StorageFailure());
    }
  }
}
