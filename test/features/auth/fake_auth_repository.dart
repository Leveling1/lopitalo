import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/features/auth/domain/entities/access_context.dart';
import 'package:lopitalo/features/auth/domain/entities/start_point.dart';
import 'package:lopitalo/features/auth/domain/repositories/auth_repository.dart';

/// Données fictives des tests de la feature « Accès ».
const fakeSession = Session(
  workspace: WorkspaceKind.care,
  initials: 'AT',
  fullName: 'Testeur Alice',
  roleLabel: 'Infirmier',
  serviceName: 'Service A',
  establishmentName: 'Hôpital de Test',
  syncStatus: 'Hors ligne',
  serviceOptions: ['Service A'],
);

const fakeEstablishment = EstablishmentRef(
  name: 'Hôpital de Test',
  place: 'Ville',
  code: 'TST42',
);

const fakeContext = AccessContext(
  establishment: fakeEstablishment,
  lastUser: fakeSession,
  lastIdentifier: 'TESTEUR FICTIF ALICE',
  passwordRules: [],
);

const fakeInvite = InvitedAccount(
  initials: 'BN',
  fullName: 'Nouveau Bob',
  roleLabel: 'Infirmier',
  serviceName: 'Service A',
  identifier: 'NOUVEAU BOB',
  inviteCode: 'ABC234',
);

class FakeAuthRepository implements AuthRepository {
  Either<Failure, AccessContext> context = const Right(fakeContext);
  StartPoint start = StartPoint.signIn;
  String password = 'MotDePasse1';

  @override
  Future<Either<Failure, AccessContext>> getAccessContext() async => context;

  @override
  Future<Either<Failure, StartPoint>> getStartPoint() async => Right(start);

  @override
  Future<Either<Failure, Session>> currentSession() async =>
      const Right(fakeSession);

  @override
  Future<Either<Failure, EstablishmentRef>> checkEstablishment(
    String code,
  ) async => code == fakeEstablishment.code
      ? const Right(fakeEstablishment)
      : const Left(ValidationFailure('Établissement inconnu.'));

  /// Code reçu par la dernière connexion (`null` : créateur).
  String? lastEstablishmentCode;

  @override
  Future<Either<Failure, Session>> signIn(
    String id,
    String pw, {
    String? establishmentCode,
  }) async {
    lastEstablishmentCode = establishmentCode;
    return pw == password
        ? const Right(fakeSession)
        : const Left(
            CredentialsFailure(
              'Identifiant ou mot de passe incorrect.',
              remainingAttempts: 4,
            ),
          );
  }

  @override
  Future<Either<Failure, InvitedAccount>> checkInvite(String code) async =>
      code == fakeInvite.inviteCode
      ? const Right(fakeInvite)
      : const Left(CredentialsFailure('Code incorrect.'));

  @override
  Future<Either<Failure, Session>> activate(String code, String pw) async =>
      const Right(fakeSession);

  @override
  Future<Either<Failure, Session>> unlock() async => const Right(fakeSession);
}
