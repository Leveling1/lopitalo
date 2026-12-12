import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/auth/domain/entities/access_context.dart';
import 'package:lopitalo/features/auth/domain/repositories/auth_repository.dart';

class InviteParams extends Equatable {
  const InviteParams(this.identifier, this.code);

  final String identifier;
  final String code;

  @override
  List<Object?> get props => [identifier, code];
}

/// Vérifie un identifiant et son code d'activation.
class CheckInviteCode extends UseCase<InvitedAccount, InviteParams> {
  CheckInviteCode(this._repository);

  final AuthRepository _repository;

  @override
  Future<Either<Failure, InvitedAccount>> call(InviteParams params) async {
    final code = params.code.trim().toUpperCase();
    if (params.identifier.trim().isEmpty || code.isEmpty) {
      return const Left(
        ValidationFailure('Saisissez votre identifiant et votre code.'),
      );
    }
    return _repository.checkInvite(params.identifier.trim(), code);
  }
}
