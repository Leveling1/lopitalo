import 'package:lopitalo/features/patients/domain/entities/patient_scope.dart';
import 'package:lopitalo/features/patients/domain/entities/clinical_followup.dart';
import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/patients/data/data_sources/local_datasource/patients_local_datasource.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';
import 'package:lopitalo/features/patients/domain/repositories/patients_repository.dart';

/// Lit et écrit dans la base locale ; la synchronisation se fait à part.
class PatientsRepositoryImpl implements PatientsRepository {
  PatientsRepositoryImpl(this._local);

  final PatientsLocalDataSource _local;

  @override
  Future<Either<Failure, PatientsData>> getPatientsData({
    PatientScope? scope,
  }) => _guard(() => _local.readData(null, scope));

  @override
  Future<Either<Failure, String?>> openFile(
    String? admissionId, {
    bool keepCurrent = false,
  }) => _guard(() => _local.openFile(admissionId, keepCurrent: keepCurrent));

  @override
  Future<Either<Failure, String>> admit(NewAdmission admission) =>
      _guard(() => _local.admit(admission));

  @override
  Future<Either<Failure, Unit>> markSeen(String admissionId) =>
      _guard(() async {
        await _local.markSeen(admissionId);
        return unit;
      });

  @override
  Future<Either<Failure, Unit>> discharge(String admissionId, String kind) =>
      _guard(() async {
        await _local.discharge(admissionId, kind);
        return unit;
      });

  @override
  Future<Either<Failure, Unit>> addClinicalFollowup(
    ClinicalFollowupInput input,
  ) => _guard(() async {
    await _local.addClinicalFollowup(input);
    return unit;
  });

  @override
  Future<Either<Failure, Unit>> updatePatient(PatientEditInput input) =>
      _guard(() async {
        await _local.updatePatient(input);
        return unit;
      });

  static Future<Either<Failure, T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Right(await run());
    } on PatientActionException catch (e) {
      return Left(ValidationFailure(e.message));
    } catch (_) {
      return const Left(StorageFailure());
    }
  }
}
