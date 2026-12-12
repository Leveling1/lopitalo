import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/handover/domain/entities/handover_data.dart';

/// Accès aux données de la feature « Transmissions ».
abstract class HandoverRepository {
  /// Lit les données depuis la base locale (hors ligne d'abord).
  Future<Either<Failure, HandoverData>> getHandoverData();
}
