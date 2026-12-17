import '../data_sources/remote_datasource/staff_invite_remote_datasource.dart';
import '../data_sources/local_datasource/invite_claim_store.dart';
import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/exeptions.dart';
import '../data_sources/remote_datasource/auth_remote_datasource.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/features/auth/data/data_sources/local_datasource/auth_exceptions.dart';
import 'package:lopitalo/features/auth/data/data_sources/local_datasource/auth_local_datasource.dart';
import 'package:lopitalo/features/auth/domain/entities/access_context.dart';
import 'package:lopitalo/features/auth/domain/entities/start_point.dart';
import 'package:lopitalo/features/auth/domain/repositories/auth_repository.dart';

/// Connexion locale d’abord ; récupération initiale des comptes en ligne.
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(
    this._local,
    this._remote, {
    required this.platform,
    this.invites,
    this.claims,
    this.refresh,
  });

  final StaffInviteRemoteDataSource? invites;
  final InviteClaimStore? claims;

  /// Synchronisation du téléphone : un nouveau code vient peut-être d'être
  /// créé par l'administrateur et n'est pas encore arrivé ici.
  final Future<void> Function()? refresh;

  final AuthLocalDataSource _local;
  final AuthRemoteDataSource _remote;
  final String platform;

  @override
  Future<Either<Failure, AccessContext>> getAccessContext() =>
      _guard(_local.readAccessContext);

  @override
  Future<Either<Failure, StartPoint>> getStartPoint() =>
      _guard(_local.readStartPoint);

  @override
  Future<Either<Failure, Session>> currentSession() =>
      _guard(_local.currentSession);

  @override
  Future<Either<Failure, EstablishmentRef>> checkEstablishment(String code) =>
      _guard(() => _local.checkEstablishment(code));

  @override
  Future<Either<Failure, Session>> signIn(
    String identifier,
    String password, {
    String? establishmentCode,
  }) => _guard(() async {
    try {
      return await _local.signIn(
        identifier,
        password,
        establishmentCode: establishmentCode,
      );
    } on NotEnrolledException {
      // Une adresse e-mail déclenche l’amorçage administrateur, jamais
      // un contournement d’un mot de passe faux ou d’une révocation locale.
      if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(identifier.trim())) {
        rethrow;
      }
      final data = await _remote.signInOwner(identifier, password);
      return _local.installOwner(data, password, platform);
    }
  });

  @override
  Future<Either<Failure, InvitedAccount>> checkInvite(String code) =>
      _guard(() async {
        try {
          return await _checkLocalInvite(code);
        } on NotEnrolledException {
          if (invites == null) rethrow;
          return invites!.check(code);
        }
      });

  /// Code inconnu sur un téléphone déjà rattaché : le demander au serveur
  /// avant de le dire incorrect.
  Future<InvitedAccount> _checkLocalInvite(String code) async {
    final refresh = this.refresh;
    if (refresh == null) return _local.checkInvite(code);
    try {
      return await _local.checkInvite(code, countError: false);
    } on InvalidInviteException {
      await refresh().catchError((Object _) {});
      return _local.checkInvite(code);
    }
  }

  @override
  Future<Either<Failure, Session>> activate(String code, String password) =>
      _guard(() async {
        try {
          return await _local.activate(code, password);
        } on NotEnrolledException {
          if (invites == null || claims == null) rethrow;
          final requestId = await claims!.requestId(code);
          final data = await invites!.claim(code, requestId);
          final session = await _local.installOwner(
            data,
            password,
            platform,
            staff: true,
          );
          await claims!.complete(code);
          return session;
        }
      });

  @override
  Future<Either<Failure, Session>> unlock() => _guard(_local.unlock);

  static Future<Either<Failure, T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Right(await run());
    } on Exception catch (e) {
      return Left(_failure(e));
    } on Error {
      return const Left(StorageFailure());
    }
  }

  static Failure _failure(Exception e) => switch (e) {
    ConnectionExeption(:final message) => ConnectionFailure(message: message),
    OwnerAccessException(:final message) => PermissionFailure(message),
    NotEnrolledException() => const ValidationFailure(
      "Cet appareil n'est rattaché à aucun établissement.",
    ),
    StaffNotEnrolledException() => const ValidationFailure(
      "Ce téléphone n'est pas encore rattaché à votre établissement. Pour la "
      "première connexion, utilisez votre code d'invitation.",
    ),
    WrongEstablishmentException() => const ValidationFailure(
      "Ce code n'est pas celui de l'établissement de ce téléphone. "
      'Demandez-le à votre administrateur.',
    ),
    WrongCredentialsException(:final remaining) => CredentialsFailure(
      'Identifiant ou mot de passe incorrect.',
      remainingAttempts: remaining,
    ),
    DeviceOfOtherAccountException() => const PermissionFailure(
      'Ce téléphone est lié à un autre compte. Chaque membre du personnel '
      "utilise son propre téléphone : installez Lopitalo sur le sien, puis "
      "activez son compte avec son code d'invitation.",
    ),
    AccountNotActivatedException() => const CredentialsFailure(
      "Ce compte n'est pas encore activé : utilisez votre code d'activation.",
    ),
    AccountDisabledException() => const AccessRevokedFailure(
      'Ce compte est désactivé. Adressez-vous à votre administrateur.',
    ),
    DeviceWipedException() => const DeviceWipedFailure(),
    DeviceRevokedException() => const AccessRevokedFailure(
      "Cet appareil a été retiré par l'établissement. Ses données ont été "
      'effacées.',
    ),
    PasswordRequiredException() => const CredentialsFailure(
      'Saisissez votre mot de passe pour continuer.',
    ),
    NoScreenLockException() => const DeviceLockFailure(
      "Votre téléphone n'a pas de verrou d'écran. Ajoutez un code, un schéma "
      "ou une empreinte dans les réglages du téléphone pour protéger les "
      'données.',
    ),
    UnlockCanceledException() => const DeviceLockFailure(
      'Déverrouillage annulé.',
    ),
    InvalidInviteException() => const CredentialsFailure(
      'Code incorrect. Vérifiez-le avec votre administrateur.',
    ),
    TooManyAttemptsException(:final wait) => CredentialsFailure(
      "Trop d'essais. Réessayez dans ${wait.inSeconds} s.",
    ),
    InviteExpiredException() => const CredentialsFailure(
      'Ce code a expiré. Demandez-en un nouveau à votre administrateur.',
    ),
    AlreadyActivatedException() => const CredentialsFailure(
      'Ce compte est déjà activé : connectez-vous avec votre mot de passe.',
    ),
    _ => const StorageFailure(),
  };
}
