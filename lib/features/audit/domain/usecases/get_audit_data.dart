import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/access/permission_check.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/features/audit/domain/entities/audit_filter.dart';
import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/audit/domain/entities/audit_data.dart';
import 'package:lopitalo/features/audit/domain/repositories/audit_repository.dart';

/// Lit les données affichées par la feature « Historique ».
class GetAuditData extends UseCase<AuditData, NoParams> {
  GetAuditData(this._repository, this._current);
  final AuditRepository _repository;
  final CurrentAccountHolder _current;
  @override
  Future<Either<Failure, AuditData>> call(NoParams params) async {
    final denied = _current.deniedUnless({Permissions.auditRead});
    if (denied != null) return Left(denied);
    return _repository.getAuditData();
  }
}

class GetAuditLog extends UseCase<AuditData, AuditFilter> {
  GetAuditLog(this._repository, this._current);
  final AuditRepository _repository;
  final CurrentAccountHolder _current;
  @override
  Future<Either<Failure, AuditData>> call(AuditFilter filter) async {
    final denied = _current.deniedUnless({Permissions.auditRead});
    if (denied != null) return Left(denied);
    return _repository.getAuditData(filter);
  }
}

class GetStayHistory extends UseCase<AuditData, String> {
  GetStayHistory(this._repository, this._current);
  final AuditRepository _repository;
  final CurrentAccountHolder _current;
  @override
  Future<Either<Failure, AuditData>> call(String admissionId) async {
    final denied = _current.deniedUnless({Permissions.auditRead});
    if (denied != null) return Left(denied);
    return _repository.getAuditData(AuditFilter(admissionId: admissionId));
  }
}

class GetRecordAccesses extends UseCase<AuditData, AuditFilter> {
  GetRecordAccesses(this._repository, this._current);
  final AuditRepository _repository;
  final CurrentAccountHolder _current;
  @override
  Future<Either<Failure, AuditData>> call(AuditFilter filter) async {
    final denied = _current.deniedUnless({Permissions.auditAccessRead});
    if (denied != null) return Left(denied);
    return _repository.getRecordAccesses(filter);
  }
}

class GetAccessesByAccount extends UseCase<AuditData, String> {
  GetAccessesByAccount(this._repository, this._current);
  final AuditRepository _repository;
  final CurrentAccountHolder _current;
  @override
  Future<Either<Failure, AuditData>> call(String accountId) async {
    final denied = _current.deniedUnless({Permissions.auditAccessRead});
    if (denied != null) return Left(denied);
    return _repository.getRecordAccesses(AuditFilter(accountId: accountId));
  }
}
