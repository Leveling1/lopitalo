import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import '../repositories/local_sync_repository.dart';

class LocalSyncParams {
  const LocalSyncParams(this.action, {this.value});
  final LocalSyncAction action;
  final String? value;
}

class RunLocalSync extends UseCase<LocalSyncResult, LocalSyncParams> {
  RunLocalSync(this.repository);
  final LocalSyncRepository repository;
  @override
  Future<Either<Failure, LocalSyncResult>> call(LocalSyncParams params) =>
      repository.execute(params.action, value: params.value);
}
