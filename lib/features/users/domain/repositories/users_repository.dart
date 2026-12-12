import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';

/// Accès aux données de la feature « Personnel ».
abstract class UsersRepository {
  /// Lit les données depuis la base locale (hors ligne d'abord).
  Future<Either<Failure, StaffData>> getStaffData();
}
