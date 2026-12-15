import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/vitals/domain/entities/vitals_data.dart';

/// Accès aux données de la feature « Signes vitaux ».
abstract class VitalsRepository {
  /// Relevés du patient ouvert, lus dans la base locale.
  Future<Either<Failure, VitalsData>> getVitalsData();

  /// Enregistre un relevé (valeurs déjà lues et vérifiées).
  Future<Either<Failure, Unit>> record(
    Map<String, (double, double?)> values, {
    String? readingId,
  });
}
