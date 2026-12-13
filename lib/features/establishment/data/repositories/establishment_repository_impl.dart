import '../../domain/entities/registration_draft.dart';
import '../../domain/repositories/registration_draft_repository.dart';
import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/features/establishment/data/data_sources/local_datasource/establishment_local_datasource.dart';
import 'package:lopitalo/features/establishment/domain/entities/establishment_setup.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_template.dart';
import 'package:lopitalo/features/establishment/domain/repositories/establishment_repository.dart';

/// Lit et écrit dans la base locale ; la synchronisation se fait à part.
class EstablishmentRepositoryImpl
    implements EstablishmentRepository, RegistrationDraftRepository {
  EstablishmentRepositoryImpl(this._local);

  final EstablishmentLocalDataSource _local;

  @override
  Future<Either<Failure, RegistrationDraft>> getRegistrationDraft() async {
    try {
      return Right(await _local.readRegistrationDraft());
    } catch (_) {
      return const Left(StorageFailure());
    }
  }

  @override
  Future<Either<Failure, RegistrationTemplate>> getTemplate() async {
    try {
      return Right(await _local.readTemplate());
    } catch (_) {
      return const Left(StorageFailure());
    }
  }

  @override
  Future<Either<Failure, (RegistrationResult, Session)>> register(
    EstablishmentSetup setup,
  ) async {
    try {
      return Right(await _local.register(setup));
    } on AlreadyEnrolledException {
      return const Left(
        ValidationFailure('Cet appareil est déjà rattaché à un établissement.'),
      );
    } catch (_) {
      return const Left(StorageFailure());
    }
  }
}
