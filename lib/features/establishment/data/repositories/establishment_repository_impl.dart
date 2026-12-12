import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/establishment/data/data_sources/local_datasource/establishment_local_datasource.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';
import 'package:lopitalo/features/establishment/domain/repositories/establishment_repository.dart';

/// Lit et écrit dans la base locale ; la synchronisation se fait à part.
class EstablishmentRepositoryImpl implements EstablishmentRepository {
  EstablishmentRepositoryImpl(this._local);

  final EstablishmentLocalDataSource _local;

  @override
  Future<Either<Failure, RegistrationDraft>> getRegistrationDraft() async {
    try {
      return Right(await _local.readRegistrationDraft());
    } catch (_) {
      return Left(CasheFailure());
    }
  }
}
