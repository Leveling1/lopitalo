import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/vitals/domain/entities/vitals_data.dart';

/// Accès aux données de la feature « Signes vitaux ».
abstract class VitalsRepository {
  /// Lit les données depuis la base locale (hors ligne d'abord).
  Future<Either<Failure, VitalsData>> getVitalsData();
}
