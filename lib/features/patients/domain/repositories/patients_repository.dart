import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';

/// Accès aux données de la feature « Patients ».
abstract class PatientsRepository {
  /// Lit les données depuis la base locale (hors ligne d'abord).
  Future<Either<Failure, PatientsData>> getPatientsData();
}
