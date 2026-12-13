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
  exchange,
}

class EnrollmentAccount {
  const EnrollmentAccount(this.id, this.name);
  final String id;
  final String name;
}

class LocalSyncResult {
  const LocalSyncResult({
    this.accounts = const [],
    this.codes = const [],
    this.message = '',
    this.complete = false,
    this.enrolled = false,
  });
  final List<EnrollmentAccount> accounts;
  final List<String> codes;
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
