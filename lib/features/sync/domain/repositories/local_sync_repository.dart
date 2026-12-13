import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';

enum LocalSyncAction {
  start,
  stop,
  exportQr,
  importQr,
  resetScan,
  enroll,
  listAccounts,
  nextQr,
}

class EnrollmentAccount {
  const EnrollmentAccount(this.id, this.name);
  final String id;
  final String name;
}

class LocalSyncResult {
  const LocalSyncResult({
    this.codes = const [],
    this.accounts = const [],
    this.message = '',
    this.complete = false,
    this.enrolled = false,
  });
  final List<String> codes;
  final List<EnrollmentAccount> accounts;
  final String message;
  final bool complete;
  final bool enrolled;
}

abstract class LocalSyncRepository {
  Future<Either<Failure, LocalSyncResult>> execute(
    LocalSyncAction action, {
    String? value,
  });
}
