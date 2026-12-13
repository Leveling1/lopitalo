import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import '../repositories/unseen_notifications_repository.dart';

class ReconcileUnseenNotifications extends UseCase<Unit, NoParams> {
  ReconcileUnseenNotifications(this._repository);
  final UnseenNotificationsRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(NoParams params) =>
      _repository.reconcile();
}
