import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/lab/domain/entities/lab_data.dart';

/// Accès aux données de la feature « Laboratoire ».
abstract class LabRepository {
  /// Lit les données depuis la base locale (hors ligne d'abord).
  Future<Either<Failure, LabData>> getLabData();
}
