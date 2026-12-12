import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/features/auth/data/data_sources/local_datasource/auth_local_datasource.dart';
import 'package:lopitalo/features/auth/domain/entities/access_context.dart';
import 'package:lopitalo/features/auth/domain/repositories/auth_repository.dart';

/// Lit et écrit dans la base locale ; la synchronisation se fait à part.
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._local);

  final AuthLocalDataSource _local;

  @override
  Future<Either<Failure, AccessContext>> getAccessContext() async {
    try {
      return Right(await _local.readAccessContext());
    } catch (_) {
      return Left(CasheFailure());
    }
  }

  @override
  Future<Either<Failure, Session>> signIn(String identifier) async {
    try {
      return Right(await _local.readAccount(identifier));
    } catch (_) {
      return Left(AuthorizationFailure());
    }
  }
}
