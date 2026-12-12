import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/sync/domain/entities/sync_data.dart';

/// Accès aux données de la feature « Synchronisation ».
abstract class SyncRepository {
  /// Lit les données depuis la base locale (hors ligne d'abord).
  Future<Either<Failure, SyncData>> getSyncData();
}
