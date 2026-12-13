import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import '../repositories/discharge_notifications_repository.dart';

class ReconcileDischargeNotifications extends UseCase<Unit, NoParams> {
  ReconcileDischargeNotifications(this._repository);
  final DischargeNotificationsRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(NoParams params) =>
      _repository.reconcile();
}
