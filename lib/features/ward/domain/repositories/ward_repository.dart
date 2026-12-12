import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/ward/domain/entities/ward_plan.dart';

/// Accès aux données de la feature « Plan des lits ».
abstract class WardRepository {
  /// Lit les données depuis la base locale (hors ligne d'abord).
  Future<Either<Failure, WardPlan>> getWardPlan();
}
