import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';

/// Accès aux données de la feature « Personnel ».
abstract class UsersRepository {
  /// Personnel de l'établissement ; [selectedId] : membre affiché.
  Future<Either<Failure, StaffData>> getStaffData(String? selectedId);

  /// Crée localement le compte et son code, sans attendre la publication.
  Future<Either<Failure, IssuedCode>> createAccount(NewStaff staff);

  /// Nouveau code local : compte pas encore activé, ou mot de passe oublié.
  Future<Either<Failure, IssuedCode>> issueCode(String accountId);

  /// Publication séparée, après l'affichage du code local.
  Future<Either<Failure, IssuedCode>> publishInvitation(IssuedCode issued);

  Future<Either<Failure, Unit>> setSuspended(String accountId, bool suspended);

  /// Remplace le rôle et les services d'un compte existant.
  Future<Either<Failure, Unit>> updateAssignment(StaffAssignment assignment);
}
