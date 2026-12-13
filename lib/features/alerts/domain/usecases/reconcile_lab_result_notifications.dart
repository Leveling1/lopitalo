import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import '../repositories/lab_result_notifications_repository.dart';

class ReconcileLabResultNotifications extends UseCase<Unit, NoParams> {
  ReconcileLabResultNotifications(this._repository);
  final LabResultNotificationsRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(NoParams params) =>
      _repository.reconcile();
}
