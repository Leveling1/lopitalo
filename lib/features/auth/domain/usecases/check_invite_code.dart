import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/auth/domain/entities/access_context.dart';
import 'package:lopitalo/features/auth/domain/repositories/auth_repository.dart';

/// Retrouve le compte d'un code d'activation (six caractères).
class CheckInviteCode extends UseCase<InvitedAccount, String> {
  CheckInviteCode(this._repository);

  final AuthRepository _repository;

  static const codeLength = 6;

  @override
  Future<Either<Failure, InvitedAccount>> call(String code) async {
    final normalized = code.replaceAll(RegExp(r'\s'), '').toUpperCase();
    if (normalized.length != codeLength) {
      return const Left(
        ValidationFailure('Le code compte $codeLength caractères.'),
      );
    }
    return _repository.checkInvite(normalized);
  }
}
