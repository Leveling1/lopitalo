import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';

abstract class DischargeNotificationsRepository {
  Future<Either<Failure, Unit>> reconcile();
}
