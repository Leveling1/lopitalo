import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/auth/domain/entities/access_context.dart';
import 'package:lopitalo/features/auth/domain/repositories/auth_repository.dart';

/// Lit les données affichées par la feature « Accès ».
class GetAccessContext extends UseCase<AccessContext, NoParams> {
  GetAccessContext(this._repository);

  final AuthRepository _repository;

  @override
  Future<Either<Failure, AccessContext>> call(NoParams params) =>
      _repository.getAccessContext();
}
