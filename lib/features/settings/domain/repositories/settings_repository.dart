import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/settings/domain/entities/settings_data.dart';

/// Accès aux données de la feature « Paramètres ».
abstract class SettingsRepository {
  /// Lit les données depuis la base locale (hors ligne d'abord).
  Future<Either<Failure, SettingsData>> getSettingsData();
}
