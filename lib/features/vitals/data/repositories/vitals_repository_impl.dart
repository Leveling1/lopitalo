import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/vitals/data/data_sources/local_datasource/vitals_local_datasource.dart';
import 'package:lopitalo/features/vitals/domain/entities/vitals_data.dart';
import 'package:lopitalo/features/vitals/domain/repositories/vitals_repository.dart';

/// Lit et écrit dans la base locale ; la synchronisation se fait à part.
class VitalsRepositoryImpl implements VitalsRepository {
  VitalsRepositoryImpl(this._local);

  final VitalsLocalDataSource _local;

  @override
  Future<Either<Failure, VitalsData>> getVitalsData() =>
      _guard(_local.readData);

  @override
  Future<Either<Failure, Unit>> record(
    Map<String, (double, double?)> values, {
    String? readingId,
  }) => _guard(() async {
    await _local.record(values, readingId: readingId);
    return unit;
  });

  static Future<Either<Failure, T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Right(await run());
    } on DischargedPatientException {
      return const Left(
        ValidationFailure("Ce patient n'est plus hospitalisé."),
      );
    } on VitalFieldUnavailableException {
      return const Left(
        ValidationFailure(
          'Une constante n’est plus disponible dans ce service.',
        ),
      );
    } on NoOpenPatientException {
      return const Left(
        ValidationFailure("Ouvrez d'abord la fiche d'un patient."),
      );
    } catch (_) {
      return const Left(StorageFailure());
    }
  }
}
