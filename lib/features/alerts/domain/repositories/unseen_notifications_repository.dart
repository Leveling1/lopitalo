import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';

abstract class UnseenNotificationsRepository {
  Future<Either<Failure, Unit>> reconcile();
}
