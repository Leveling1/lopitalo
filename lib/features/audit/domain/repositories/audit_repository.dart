import 'package:lopitalo/features/audit/domain/entities/audit_filter.dart';
import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/audit/domain/entities/audit_data.dart';

/// Accès aux données de la feature « Historique ».
abstract class AuditRepository {
  /// Lit les données depuis la base locale (hors ligne d'abord).
  Future<Either<Failure, AuditData>> getAuditData([
    AuditFilter filter = const AuditFilter(),
  ]);
  Future<Either<Failure, AuditData>> getRecordAccesses(AuditFilter filter);
}
