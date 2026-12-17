import 'package:drift/drift.dart';
import 'package:lopitalo/core/security/secure_random.dart';
import '../../models/owner_bootstrap.dart';
import 'owner_bootstrap_installer.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/access/establishment_code.dart';
import 'package:lopitalo/core/access/login_name.dart';
import 'package:lopitalo/core/access/password_policy.dart';
import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/core/database/database_manager.dart';
import 'package:lopitalo/core/database/device_context.dart';
import 'package:lopitalo/core/database/local_writer.dart';
import 'package:lopitalo/core/database/services/account_directory.dart';
import 'package:lopitalo/core/database/services/local_session_store.dart';
import 'package:lopitalo/core/security/activation_codes.dart';
import 'package:lopitalo/core/security/device_keys.dart';
import 'package:lopitalo/core/security/device_lock.dart';
import 'package:lopitalo/core/security/password_hasher.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/features/auth/data/data_sources/local_datasource/auth_exceptions.dart';
import 'package:lopitalo/features/auth/domain/entities/access_context.dart';
import 'package:lopitalo/features/auth/domain/entities/start_point.dart';

/// Base locale de la feature « Accès ». Tout se vérifie sur l'appareil, sans
/// serveur (docs/securite.md §4).
class AuthLocalDataSource {
  AuthLocalDataSource({
    required DatabaseManager manager,
    required DeviceKeys keys,
    required LocalWriter writer,
    required LocalSessionStore sessions,
    required AccountDirectory accounts,
    required CurrentAccountHolder current,
    required DeviceContextHolder context,
    required PasswordHasher hasher,
    required DeviceLock deviceLock,
    DateTime Function()? now,
  }) : _manager = manager,
       _keys = keys,
       _writer = writer,
       _sessions = sessions,
       _accounts = accounts,
       _current = current,
       _context = context,
       _hasher = hasher,
       _deviceLock = deviceLock,
       _now = now ?? DateTime.now;

  final DatabaseManager _manager;
  final DeviceKeys _keys;
  final LocalWriter _writer;
  final LocalSessionStore _sessions;
  final AccountDirectory _accounts;
  final CurrentAccountHolder _current;
  final DeviceContextHolder _context;
  final PasswordHasher _hasher;
  final DeviceLock _deviceLock;
  final DateTime Function() _now;

  static const maxActivationAttempts = 5;

  int _failedCodes = 0;
  DateTime? _blockedUntil;

  AppDatabase get _db => _manager.db;

  /// Ouvre la base si l'appareil est rattaché. `false` sinon.
  Future<bool> _ready() async {
    if (_manager.isOpen && _context.hasValue) return true;
    if (!_manager.isOpen) {
      if (!await _manager.exists()) return false;
      await _manager.open();
    }
    return await _sessions.restore() != null;
  }

  Future<AccessContext> readAccessContext() async {
    final rules = _rules('');
    if (!await _ready()) {
      return AccessContext(
        establishment: null,
        lastUser: null,
        lastIdentifier: '',
        passwordRules: rules,
      );
    }
    final establishment = await _establishment();
    // La déconnexion ferme la session, mais conserve le compte lié au téléphone.
    final device = await _device();
    final lastId = device?.accountId;
    final last = lastId == null ? null : await _accounts.findById(lastId);
    final usable = !_isClosed(last) && device?.revokedAt == null;
    return AccessContext(
      establishment: establishment,
      lastUser: usable ? await _accounts.buildSession(last!.id) : null,
      lastIdentifier: usable ? _loginIdentifier(last!) : '',
      lastIsOwner: usable && last!.isOwner,
      passwordRules: rules,
    );
  }

  Future<EstablishmentRef> _establishment() async {
    final row = await (_db.select(
      _db.establishments,
    )..where((e) => e.id.equals(_context.value.establishmentId))).getSingle();
    return EstablishmentRef(
      name: row.name,
      place: [
        row.city,
        row.country,
      ].whereType<String>().where((s) => s.isNotEmpty).join(' · '),
      code: EstablishmentCode.of(row.id),
    );
  }

  /// Établissement désigné par ce code : celui auquel ce téléphone est
  /// rattaché, sinon refus.
  Future<EstablishmentRef> checkEstablishment(String code) async {
    if (!await _ready()) throw const StaffNotEnrolledException();
    if (!EstablishmentCode.matches(code, _context.value.establishmentId)) {
      throw const WrongEstablishmentException();
    }
    return _establishment();
  }

  /// Point d'entrée au démarrage : où envoyer la personne.
  Future<StartPoint> readStartPoint() async {
    if (!await _ready()) return StartPoint.welcome;
    final device = await _checkDeviceRevoked();
    final row = await _sessions.read();
    final accountId = row?.accountId;
    if (row == null || accountId == null || accountId != device?.accountId) {
      return StartPoint.signIn;
    }
    final account = await _accounts.findById(accountId);
    if (_isClosed(account)) return StartPoint.signIn;
    // Une valeur présente marque une session ouverte, sans expiration.
    if (row.unlockedUntil == null) return StartPoint.unlock;

    // La session est déjà ouverte sur disque. Restaurer uniquement la mémoire.
    final current = await _accounts.loadAccount(accountId);
    _context.value = _context.value.withAccount(accountId);
    _current.value = current;
    return StartPoint.home;
  }

  /// Session ouverte (après [readStartPoint] → `home`).
  Future<Session> currentSession() async {
    final accountId = _current.value.accountId;
    await _checkDeviceRevoked();
    final account = await _accounts.findById(accountId);
    if (_isClosed(account)) {
      _current.clear();
      throw const AccountDisabledException();
    }
    _current.value = await _accounts.loadAccount(accountId);
    return _accounts.buildSession(accountId);
  }

  /// [establishmentCode] : présent pour le personnel (nom, postnom, prénom) ;
  /// absent pour le créateur de l'établissement (adresse e-mail).
  Future<Session> signIn(
    String identifier,
    String password, {
    String? establishmentCode,
  }) async {
    final staff = establishmentCode != null;
    if (!await _ready()) {
      throw staff
          ? const StaffNotEnrolledException()
          : const NotEnrolledException();
    }
    await _checkDeviceRevoked();
    if (staff) await checkEstablishment(establishmentCode);
    final account = staff
        ? await _findStaff(identifier)
        : await _findOwner(identifier);
    // Identifiant inconnu : même message qu'un mauvais mot de passe.
    if (account == null) throw const WrongCredentialsException();
    await _checkBoundAccount(account.id);
    if (account.status == 'disabled') throw const AccountDisabledException();
    final hash = account.passwordHash;
    if (account.status != 'active' || hash == null) {
      throw const AccountNotActivatedException();
    }
    if (!await _hasher.verify(password, hash)) {
      final errors = await _sessions.recordPasswordError(account.id);
      final max = await _sessions.intSetting('security.max_password_errors', 5);
      if (errors >= max) {
        await wipe();
        throw const DeviceWipedException();
      }
      throw WrongCredentialsException(remaining: max - errors);
    }
    await _sessions.recordFullLogin(account.id, _now().toUtc());
    return _open(account.id);
  }

  /// Première connexion sur un nouvel appareil, après contrôle du serveur.
  Future<Session> installOwner(
    OwnerBootstrap data,
    String password,
    String platform, {
    bool staff = false,
  }) async {
    if (await _ready())
      throw const OwnerAccessException(
        'Cet appareil est déjà rattaché à un établissement.',
      );
    final db = await _manager.open();
    final publicKey = await _keys.exists()
        ? await _keys.publicKey()
        : await _keys.create();
    final context = DeviceContext(
      establishmentId: data.establishmentId,
      accountId: data.accountId,
      deviceId: LocalWriter.newId(),
      deviceCode: SecureRandom.readableCode(2),
    );
    final hash = await _hasher.hash(password);
    _writer.reset();
    try {
      await db.transaction(() async {
        await _sessions.attach(context);
        await OwnerBootstrapInstaller(
          db,
          _writer,
        ).install(data, context.deviceId, hash, staff: staff);
        await _writer.insert('devices', {
          'account_id': data.accountId,
          'platform': platform,
          'public_key': publicKey,
          'enrolled_at': _now().toUtc(),
          'enrolled_by': data.accountId,
        }, id: context.deviceId);
        await _sessions.recordFullLogin(data.accountId, _now().toUtc());
      });
    } catch (_) {
      _context.clear();
      _current.clear();
      _writer.reset();
      rethrow;
    }
    return _open(data.accountId);
  }

  /// [countError] : `false` quand un code inconnu sera encore cherché après
  /// une synchronisation ; cet essai ne compte alors pas.
  Future<InvitedAccount> checkInvite(
    String code, {
    bool countError = true,
  }) async {
    if (!await _ready()) throw const NotEnrolledException();
    final account = await _accountForCode(code, countError: countError);
    // Prévenir avant que la personne choisisse un mot de passe.
    await _checkBoundAccount(account.id);
    final session = await _accounts.buildSession(account.id);
    return InvitedAccount(
      initials: session.initials,
      fullName: LoginName.full(
        lastName: account.lastName,
        middleName: account.middleName,
        firstName: account.firstName,
      ),
      roleLabel: session.roleLabel,
      serviceName: session.serviceName,
      identifier: _loginIdentifier(account),
      inviteCode: code,
    );
  }

  Future<Session> activate(String code, String password) async {
    if (!await _ready()) throw const NotEnrolledException();
    final account = await _accountForCode(code);
    await _checkBoundAccount(account.id);
    final hash = await _hasher.hash(password);
    _context.value = _context.value.withAccount(account.id);
    await _writer.update('accounts', account.id, {
      'password_hash': hash,
      'status': 'active',
      'activated_at': _now().toUtc(),
      'activation_code_hash': null,
      'activation_expires_at': null,
      'activation_attempts': 0,
    });
    await _sessions.recordFullLogin(account.id, _now().toUtc());
    return _open(account.id);
  }

  Future<Session> unlock() async {
    if (!await _ready()) throw const NotEnrolledException();
    await _checkDeviceRevoked();
    final accountId = await _sessions.lastAccountId();
    if (accountId == null) {
      throw const PasswordRequiredException();
    }
    final account = await _accounts.findById(accountId);
    if (_isClosed(account)) throw const AccountDisabledException();
    final result = await _deviceLock.unlock(
      'Déverrouillez Lopitalo avec le verrou de votre téléphone',
    );
    return switch (result) {
      DeviceLockResult.success => _open(accountId),
      DeviceLockResult.noScreenLock => throw const NoScreenLockException(),
      DeviceLockResult.unavailable => throw const PasswordRequiredException(),
      DeviceLockResult.failed => throw const UnlockCanceledException(),
    };
  }

  /// Verrouille : le verrou du téléphone rouvrira la session.
  Future<void> lock() async {
    if (!_manager.isOpen) return;
    await (_db.update(_db.localSession)..where((s) => s.slot.equals(0))).write(
      const LocalSessionCompanion(unlockedUntil: Value(null)),
    );
    _current.clear();
  }

  /// La mise en arrière-plan conserve la session locale ouverte.
  Future<void> touch() async {}

  /// Le temps écoulé ne verrouille plus automatiquement la session.
  Future<bool> lockIfIdle() async => false;

  /// Ferme la session : le mot de passe sera redemandé.
  Future<void> signOut() async {
    if (!_manager.isOpen) return;
    await (_db.update(_db.localSession)..where((s) => s.slot.equals(0))).write(
      const LocalSessionCompanion(
        accountId: Value(null),
        unlockedUntil: Value(null),
      ),
    );
    _context.value = _context.value.withAccount(null);
    _current.clear();
  }

  /// Efface tout : base, clé de la base, clé de l'appareil (docs/securite.md
  /// §4.5). Les données reviendront du serveur ou d'un autre téléphone.
  Future<void> wipe() async {
    await _manager.destroy();
    await _keys.destroy();
    _writer.reset();
    _context.clear();
    _current.clear();
  }

  /// Un téléphone, un compte : seul le compte lié à cet appareil peut s'y
  /// connecter ou s'y activer (docs/securite.md §6).
  Future<void> _checkBoundAccount(String accountId) async {
    final device = await _device();
    if (device == null) throw const WrongCredentialsException();
    if (device.accountId != accountId) {
      throw const DeviceOfOtherAccountException();
    }
  }

  Future<Session> _open(String accountId) async {
    await _checkBoundAccount(accountId);
    await _sessions.setAccount(accountId, unlockedUntil: _now().toUtc());
    _current.value = await _accounts.loadAccount(accountId);
    return _accounts.buildSession(accountId);
  }

  /// Propriétaire : adresse e-mail. Personnel : nom, postnom et prénom.
  static String _loginIdentifier(AccountRow account) => account.isOwner
      ? account.email ?? account.username
      : LoginName.of(
          lastName: account.lastName,
          middleName: account.middleName,
          firstName: account.firstName,
        );

  /// Seuls un compte suspendu ou supprimé ferment une session ouverte. Un
  /// compte repassé « à activer » (nouveau code demandé) reste utilisable sur
  /// le téléphone déjà connecté ; l'ancien mot de passe, lui, ne marche plus.
  static bool _isClosed(AccountRow? account) =>
      account == null ||
      account.deletedAt != null ||
      account.status == 'disabled';

  Future<AccountRow?> _findOwner(String identifier) {
    final normalized = identifier.trim().toLowerCase();
    return (_db.select(_db.accounts)..where(
          (a) =>
              a.isOwner.equals(true) &
              (a.email.lower().equals(normalized) |
                  // Propriétaires inscrits avant l'identifiant par e-mail.
                  a.username.lower().equals(normalized)) &
              a.deletedAt.isNull(),
        ))
        .getSingleOrNull();
  }

  /// Compte du personnel portant ce nom. Entre homonymes, celui qui est lié à
  /// ce téléphone : lui seul peut s'y connecter.
  Future<AccountRow?> _findStaff(String identifier) async {
    final staff = await (_db.select(
      _db.accounts,
    )..where((a) => a.isOwner.equals(false) & a.deletedAt.isNull())).get();
    final matches = [
      for (final account in staff)
        if (LoginName.matches(
          identifier,
          lastName: account.lastName,
          middleName: account.middleName,
          firstName: account.firstName,
        ))
          account,
    ];
    if (matches.isEmpty) return null;
    final bound = (await _device())?.accountId;
    return matches.where((a) => a.id == bound).firstOrNull ?? matches.first;
  }

  Future<DeviceRow?> _device() => (_db.select(
    _db.devices,
  )..where((d) => d.id.equals(_context.value.deviceId))).getSingleOrNull();

  /// Appareil retiré par l'établissement : on efface tout.
  Future<DeviceRow?> _checkDeviceRevoked() async {
    final device = await _device();
    if (device?.revokedAt != null) {
      await wipe();
      throw const DeviceRevokedException();
    }
    return device;
  }

  /// Compte en attente dont le code correspond. Les essais ratés sont
  /// freinés sur l'appareil : 5 essais, puis une attente qui double.
  Future<AccountRow> _accountForCode(
    String code, {
    bool countError = true,
  }) async {
    final blocked = _blockedUntil;
    if (blocked != null && blocked.isAfter(_now())) {
      throw TooManyAttemptsException(blocked.difference(_now()));
    }
    final pending =
        await (_db.select(_db.accounts)..where(
              (a) =>
                  a.status.equals('pending') &
                  a.activationCodeHash.isNotNull() &
                  a.deletedAt.isNull(),
            ))
            .get();
    for (final account in pending) {
      if (!await ActivationCodes.verify(code, account.activationCodeHash!)) {
        continue;
      }
      final expires = account.activationExpiresAt;
      if (expires == null || expires.isBefore(_now())) {
        throw const InviteExpiredException();
      }
      _failedCodes = 0;
      return account;
    }
    if (!countError) throw const InvalidInviteException();
    _failedCodes++;
    if (_failedCodes >= maxActivationAttempts) {
      final wait = Duration(
        seconds: 30 << (_failedCodes - maxActivationAttempts).clamp(0, 6),
      );
      _blockedUntil = _now().add(wait);
    }
    throw const InvalidInviteException();
  }

  static List<PasswordRule> _rules(String password, {String? identifier}) => [
    for (final c in PasswordPolicy.check(password, identifier: identifier))
      PasswordRule(c.label, met: c.met),
  ];
}
