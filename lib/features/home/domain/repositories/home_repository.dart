import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/home/domain/entities/home_overview.dart';

/// Accès aux données de la feature « Accueil ».
abstract class HomeRepository {
  /// Lit les données depuis la base locale (hors ligne d'abord).
  Future<Either<Failure, HomeOverview>> getHomeOverview();
}
