import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:lopitalo/core/database/services/account_directory.dart';
import '../../domain/repositories/local_sync_repository.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/database/database_manager.dart';
import 'package:lopitalo/core/database/device_context.dart';
import 'package:lopitalo/core/database/local_writer.dart';
import 'package:lopitalo/core/database/services/local_session_store.dart';
import 'package:lopitalo/core/security/device_keys.dart';
import 'package:lopitalo/core/security/secure_random.dart';
import '../../domain/repositories/peer_transport.dart';
import 'journal_store.dart';
import 'key_agreement.dart';
import 'operation_verifier.dart';
import 'transit_cipher.dart';

class EnrollmentService {
  EnrollmentService({
    required this.manager,
    required this.context,
    required this.current,
    required this.keys,
    required this.keyStore,
    required this.writer,
    required this.sessions,
    required this.transport,
    required this.platform,
    DateTime Function()? now,
  }) : now = now ?? DateTime.now;
  final DatabaseManager manager;
  final DeviceContextHolder context;
  final CurrentAccountHolder current;
  final DeviceKeys keys;
  final EstablishmentKeyStore keyStore;
  final LocalWriter writer;
  final LocalSessionStore sessions;
  final PeerTransport transport;
  final String platform;
  final DateTime Function() now;
  final _cipher = TransitCipher();
  String? _token;
  DateTime? _expires;
  String? _accountId;

  Future<void> _authorize() async {
    final session = current.value;
    final directory = AccountDirectory(manager);
    final account = await directory.findById(session.accountId);
    if (account == null ||
        account.status != 'active' ||
        account.deletedAt != null ||
        account.establishmentId != context.value.establishmentId) {
      throw StateError('Compte administrateur inactif.');
    }
    final rights = await directory.loadAccount(account.id);
    final device = await OperationVerifier(
      manager.db,
      account.establishmentId,
    ).device(context.value.deviceId);
    if (device.accountId != account.id ||
        (!rights.isOwner && !rights.can(Permissions.devicesManage))) {
      throw StateError('Gestion des appareils requise.');
    }
  }

  /// [create] : créer la clé même si d'autres téléphones existent. Sans
  /// danger : au premier contact Wi-Fi, [KeyAgreement] remet tout le monde sur
  /// la même clé. Sans [create] (export QR), une clé neuve serait illisible
  /// pour les autres : on préfère le dire.
  Future<void> ensureKey({bool create = false}) async {
    final id = context.value.establishmentId;
    try {
      await keyStore.load(id);
    } on StateError {
      // Le partage des données est ouvert à tout appareil actif, sans droit
      // de gestion. L’enrôlement reste contrôlé séparément par _authorize.
      await OperationVerifier(manager.db, id).device(context.value.deviceId);
      final devices = await (manager.db.select(
        manager.db.devices,
      )..where((d) => d.establishmentId.equals(id))).get();
      if (!create &&
          (devices.length != 1 ||
              devices.single.id != context.value.deviceId)) {
        throw const LocalSharingKeyMissing();
      }
      await keyStore.create(id);
    }
  }

  Future<List<EnrollmentAccount>> accounts() async {
    await _authorize();
    final rows =
        await (manager.db.select(manager.db.accounts)..where(
              (a) =>
                  a.establishmentId.equals(context.value.establishmentId) &
                  a.deletedAt.isNull(),
            ))
            .get();
    return rows
        .where((a) => a.status != 'disabled')
        .map((a) => EnrollmentAccount(a.id, '${a.lastName} ${a.firstName}'))
        .toList();
  }

  Future<String> offer(Uri endpoint, {String? accountId}) async {
    await _authorize();
    final id = context.value.establishmentId;
    await OperationVerifier(manager.db, id).device(context.value.deviceId);
    final targets = await accounts();
    _accountId = accountId ?? current.value.accountId;
    if (!targets.any((a) => a.id == _accountId)) {
      throw StateError('Compte à enrôler invalide.');
    }
    await ensureKey(create: true);
    _token = base64UrlEncode(SecureRandom.bytes(32));
    _expires = now().add(const Duration(minutes: 3));
    return jsonEncode({
      'kind': 'lopitalo.enroll.v1',
      'establishment': id,
      'device': context.value.deviceId,
      'public_key': await keys.publicKey(),
      'token': _token,
      'expires': _expires!.millisecondsSinceEpoch,
      'endpoint': endpoint.toString(),
    });
  }

  /// Appelé sous le verrou du moteur : validation et consommation indivisibles.
  Future<String> accept(String packet) async {
    await _authorize();
    final token = _token;
    if (token == null || !now().isBefore(_expires!)) {
      throw StateError('Enrôlement expiré ou déjà utilisé.');
    }
    final id = context.value.establishmentId;
    final tokenKey = await TransitCipher.tokenKey(token);
    final signed = await _cipher.open(packet, tokenKey, context: 'enroll:$id');
    final raw = Map<String, Object?>.from(signed['body'] as Map);
    final body = await TransitCipher.verify(
      signed,
      raw['public_key'] as String,
    );
    if (body['establishment'] != id ||
        body['sponsor'] != context.value.deviceId ||
        !{
          'android',
          'ios',
          'linux',
          'macos',
          'windows',
        }.contains(body['platform']) ||
        base64Decode(body['public_key'] as String).length != 32 ||
        (body['nonce'] as String).length != 48) {
      throw StateError('Demande d’enrôlement invalide.');
    }
    if (!(await accounts()).any((a) => a.id == _accountId)) {
      throw StateError('Compte à enrôler inactif.');
    }
    _token = null;
    await OperationVerifier(manager.db, id).device(context.value.deviceId);
    final newId = LocalWriter.newId();
    return manager.db.transaction(() async {
      await writer.insert('devices', {
        'account_id': _accountId,
        'platform': body['platform'],
        'public_key': body['public_key'],
        'enrolled_at': now().toUtc(),
        'enrolled_by': current.value.accountId,
        'label': 'Téléphone enrôlé',
      }, id: newId);
      final response = <String, Object?>{
        'establishment': id,
        'nonce': body['nonce'],
        'device': newId,
        'key': base64Encode(await (await keyStore.load(id)).extractBytes()),
        'snapshot': await JournalStore(manager.db, id).snapshot(),
      };
      return _cipher.seal(
        await TransitCipher.sign(response, keys),
        tokenKey,
        context: 'welcome:$id',
      );
    });
  }

  Future<void> join(String qr) async {
    if (!transport.supported) {
      throw UnsupportedError('Enrôlement local indisponible sur le web.');
    }
    if (context.hasValue) throw StateError('Appareil déjà rattaché.');
    final offer = Map<String, Object?>.from(jsonDecode(qr) as Map);
    final id = offer['establishment'] as String;
    final token = offer['token'] as String;
    final expires = offer['expires'] as int;
    if (offer['kind'] != 'lopitalo.enroll.v1' ||
        expires <= now().millisecondsSinceEpoch ||
        expires >
            now().add(const Duration(minutes: 5)).millisecondsSinceEpoch ||
        base64Url.decode(token).length != 32) {
      throw StateError('QR d’enrôlement expiré ou invalide.');
    }
    if (!await keys.exists()) await keys.create();
    final nonce = SecureRandom.hex(24);
    final body = <String, Object?>{
      'establishment': id,
      'sponsor': offer['device'],
      'public_key': await keys.publicKey(),
      'platform': platform,
      'nonce': nonce,
    };
    final tokenKey = await TransitCipher.tokenKey(token);
    final request = await _cipher.seal(
      await TransitCipher.sign(body, keys),
      tokenKey,
      context: 'enroll:$id',
    );
    final result = await transport.send(
      Uri.parse(offer['endpoint'] as String),
      'enroll',
      request,
    );
    final response = await TransitCipher.verify(
      await _cipher.open(result, tokenKey, context: 'welcome:$id'),
      offer['public_key'] as String,
    );
    if (response['establishment'] != id || response['nonce'] != nonce) {
      throw StateError('Réponse d’enrôlement différente.');
    }
    await manager.open();
    final journal = JournalStore(manager.db, id);
    try {
      await manager.db.transaction(() async {
        await journal.restore(
          Map<String, Object?>.from(response['snapshot'] as Map),
        );
        final sponsor = await OperationVerifier(
          manager.db,
          id,
        ).device(offer['device'] as String);
        final own = await OperationVerifier(
          manager.db,
          id,
        ).device(response['device'] as String);
        if (sponsor.publicKey != offer['public_key'] ||
            own.publicKey != await keys.publicKey()) {
          throw StateError('Identité d’enrôlement invalide.');
        }
        // Écrire les secrets avant le rattachement : un échec laisse l’appareil
        // non rattaché, sans exposer une session partiellement installée.
        await keyStore.save(id, response['key'] as String);
        await sessions.attach(
          DeviceContext(
            establishmentId: id,
            deviceId: own.id,
            deviceCode: SecureRandom.readableCode(4),
          ),
        );
      });
    } catch (_) {
      context.clear();
      await keyStore.destroy(id);
      rethrow;
    }
    writer.reset();
  }
}
