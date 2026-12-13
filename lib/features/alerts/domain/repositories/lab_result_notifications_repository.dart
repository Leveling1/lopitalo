import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';

abstract class LabResultNotificationsRepository {
  Future<Either<Failure, Unit>> reconcile();
}
