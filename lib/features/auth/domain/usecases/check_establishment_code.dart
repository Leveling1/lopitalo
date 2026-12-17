import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/access/establishment_code.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/auth/domain/entities/access_context.dart';
import 'package:lopitalo/features/auth/domain/repositories/auth_repository.dart';

/// Retrouve l'établissement d'un code : première étape de la connexion du
/// personnel.
class CheckEstablishmentCode extends UseCase<EstablishmentRef, String> {
  CheckEstablishmentCode(this._repository);

  final AuthRepository _repository;

  static const codeLength = EstablishmentCode.length;

  @override
  Future<Either<Failure, EstablishmentRef>> call(String code) async {
    final normalized = EstablishmentCode.normalize(code);
    if (normalized.length != codeLength) {
      return const Left(
        ValidationFailure(
          "Le code de l'établissement compte $codeLength caractères.",
        ),
      );
    }
    return _repository.checkEstablishment(normalized);
  }
}
