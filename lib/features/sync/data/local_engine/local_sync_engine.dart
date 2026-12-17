import 'dart:async';
import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/core/database/database_manager.dart';
import 'package:lopitalo/core/database/device_context.dart';
import 'package:lopitalo/core/database/local_writer.dart';
import 'package:lopitalo/core/security/device_keys.dart';
import 'package:lopitalo/core/sync/hlc.dart';
import 'package:lopitalo/core/sync/sync_operation.dart';
import '../../domain/repositories/peer_transport.dart';
import 'enrollment_service.dart';
import 'journal_store.dart';
import 'key_agreement.dart';
import 'operation_verifier.dart';
import 'peer_channel.dart';
import 'qr_chunks.dart';
import 'transit_cipher.dart';

/// Orchestration locale, sérialisée pour préserver journal, jetons et vecteurs.
class LocalSyncEngine {
  LocalSyncEngine({
    required this.manager,
    required this.context,
    required this.keys,
    required this.keyStore,
    required this.writer,
    required this.clinical,
    required this.transport,
    required this.enrollment,
  });
  final DatabaseManager manager;
  final DeviceContextHolder context;
  final DeviceKeys keys;
  final EstablishmentKeyStore keyStore;
  final LocalWriter writer;
  final ClinicalContext clinical;
  final PeerTransport transport;
  final EnrollmentService enrollment;
  final assembler = QrAssembler();
  late final KeyAgreement agreement = KeyAgreement(
    manager: manager,
    context: context,
    keys: keys,
    keyStore: keyStore,
  );

  /// Pairs avec qui la clé de partage est déjà commune.
  final Set<Uri> _agreed = {};
  PeerChannel? _channel;
  Future<void> _tail = Future.value();
  StreamSubscription<Uri>? _peers;
  Timer? _timer;
  final Set<Uri> _known = {};
  final Set<Uri> _active = {};
  List<Uri> get knownPeers => List.unmodifiable(_known);
  int port = 0;
  bool get supported => transport.supported;
  Future<T> _serial<T>(Future<T> Function() action) {
    final result = _tail.then((_) => action());
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  JournalStore get journal =>
      JournalStore(manager.db, context.value.establishmentId);
  Future<PeerChannel> _getChannel() async {
    final device = context.value;
    await OperationVerifier(
      manager.db,
      device.establishmentId,
    ).device(device.deviceId);
    if (_channel?.deviceId == device.deviceId) return _channel!;
    await enrollment.ensureKey();
    return _channel = PeerChannel(
      establishmentId: device.establishmentId,
      deviceId: device.deviceId,
      keys: keys,
      key: await keyStore.load(device.establishmentId),
      verifier: OperationVerifier(manager.db, device.establishmentId),
    );
  }

  Future<void> start() async {
    if (!supported || !context.hasValue || _peers != null) return;
    _peers = transport.peers.listen((peer) {
      if (_known.length < 32 || _known.contains(peer)) {
        _known.add(peer);
        _tryExchange(peer);
      }
    });
    try {
      port = await transport.start(
        context.value.deviceId,
        (path, body) => _serial(
          () => switch (path) {
            'enroll' => enrollment.accept(body),
            'key' => agreement.respond(body, onChanged: _forgetKey),
            _ => _respond(body),
          },
        ),
      );
      _timer = Timer.periodic(const Duration(seconds: 30), (_) {
        for (final peer in _known) {
          _tryExchange(peer);
        }
      });
    } catch (_) {
      await stop();
      rethrow;
    }
  }

  void _forgetKey() {
    _channel = null;
    _agreed.clear();
  }

  void _tryExchange(Uri peer) {
    if (!_active.add(peer)) return;
    unawaited(
      exchange(
        peer,
      ).catchError((Object _) => 0).whenComplete(() => _active.remove(peer)),
    );
  }

  Future<void> stop() async {
    _timer?.cancel();
    _timer = null;
    await _peers?.cancel();
    _peers = null;
    await transport.stop();
    _known.clear();
    _forgetKey();
    port = 0;
  }

  Future<String> createEnrollment(Uri endpoint, {String? accountId}) => _serial(
    () async {
      if (!supported) {
        throw UnsupportedError('Partage local indisponible sur le web.');
      }
      await start();
      if (endpoint.port != port) throw StateError('Port du serveur différent.');
      return enrollment.offer(endpoint, accountId: accountId);
    },
  );
  Future<SyncOperation?> _revocationFor(String peer) async {
    final db = manager.db;
    final device = await (db.select(
      db.devices,
    )..where((d) => d.id.equals(peer))).getSingle();
    final account = await (db.select(
      db.accounts,
    )..where((a) => a.id.equals(device.accountId ?? ''))).getSingleOrNull();
    final table = (device.revokedAt != null || device.deletedAt != null)
        ? 'devices'
        : (account?.status == 'disabled' || account?.deletedAt != null)
        ? 'accounts'
        : null;
    if (table == null) return null;
    final row = table == 'devices' ? peer : device.accountId!;
    final field = table == 'devices'
        ? (device.revokedAt != null ? 'revoked_at' : 'deleted_at')
        : (account?.deletedAt != null ? 'deleted_at' : 'status');
    final version =
        await (db.select(db.fieldVersions)..where(
              (v) =>
                  v.targetTable.equals(table) &
                  v.rowId.equals(row) &
                  v.field.equals(field),
            ))
            .getSingle();
    final operation =
        await (db.select(db.ops)..where(
              (o) =>
                  o.targetTable.equals(table) &
                  o.rowId.equals(row) &
                  o.hlc.equals(version.hlc),
            ))
            .getSingle();
    return JournalStore.operation(operation);
  }

  Future<String> _respond(String packet) async {
    final channel = await _getChannel();
    final raw = await channel.cipher.open(
      packet,
      channel.key,
      context: channel.establishmentId,
    );
    final purpose = (raw['body'] as Map)['purpose'] as String;
    if (!{'request', 'push'}.contains(purpose)) {
      throw StateError('Message inattendu.');
    }
    final body = await channel.unpack(packet, purpose, allowRevoked: true);
    final notice = await _revocationFor(body['device'] as String);
    if (notice != null) {
      return channel.pack('revoked', {
        'operations': [notice.toJson()],
      }, replyTo: body['nonce'] as String);
    }
    final payload = Map<String, Object?>.from(body['payload'] as Map);
    if (purpose == 'request') {
      final vector = Map<String, String>.from(payload['vector'] as Map);
      final batch = await journal.batch(vector, peerDigests: _digests(payload));
      return channel.pack('response', {
        'vector': batch.vector,
        'known': await journal.vector(),
        'digests': await journal.digests(),
        'more': batch.more,
        'operations': batch.operations.map((o) => o.toJson()).toList(),
      }, replyTo: body['nonce'] as String);
    }
    final received = await _receive(
      payload['operations'] as List,
      certified: Map<String, String>.from(payload['vector'] as Map),
    );
    await _record(body['device'] as String, 'lan', 0, received);
    return channel.pack('ack', {
      'received': received,
    }, replyTo: body['nonce'] as String);
  }

  Map<String, String> _digests(Map payload) =>
      Map<String, String>.from(payload['digests'] as Map? ?? const {});

  /// Échange complet avec un pair : d'abord la clé commune, puis le journal,
  /// en plusieurs lots s'il est long.
  Future<int> exchange(Uri peer) async {
    if (!supported) return 0;
    final disagreement = await _agree(peer);
    try {
      var received = 0;
      for (var i = 0; i < _maxBatches; i++) {
        final (count, more) = await _exchangeOnce(peer);
        received += count;
        if (!more) break;
      }
      return received;
    } catch (_) {
      // Révoqué pendant l'échange : tout est effacé, rien à revérifier.
      if (!context.hasValue) rethrow;
      // La clé du pair a pu changer : la revérifier au prochain essai.
      _agreed.remove(peer);
      if (disagreement != null) throw disagreement;
      rethrow;
    }
  }

  static const _maxBatches = 50;

  /// Rend l'échec de l'accord si ce téléphone a déjà une clé : l'échange est
  /// tenté quand même. C'est le cas d'un téléphone révoqué, qui doit encore
  /// recevoir sa révocation, ou d'un pair resté sur une ancienne version.
  Future<Object?> _agree(Uri peer) async {
    if (_agreed.contains(peer)) return null;
    try {
      final changed = await agreement.agree(
        (packet) => transport.send(peer, 'key', packet),
      );
      if (changed) _forgetKey();
      _agreed.add(peer);
      return null;
    } catch (error) {
      try {
        await keyStore.load(context.value.establishmentId);
      } on StateError {
        throw error;
      }
      return error;
    }
  }

  // Ne pas garder le verrou SQL pendant une requête : deux téléphones peuvent
  // commencer l’échange en même temps et doivent pouvoir répondre chacun.
  Future<(int, bool)> _exchangeOnce(Uri peer) async {
    final prepared = await _serial(() async {
      final channel = await _getChannel();
      final request = await channel.pack('request', {
        'vector': await journal.vector(),
        'digests': await journal.digests(),
      });
      return (channel, request, await _nonce(channel, request));
    });
    final response = await transport.send(peer, 'exchange', prepared.$2);
    final push = await _serial(() async {
      final channel = prepared.$1;
      final raw = await channel.cipher.open(
        response,
        channel.key,
        context: channel.establishmentId,
      );
      if ((raw['body'] as Map)['purpose'] == 'revoked') {
        final notice = await channel.unpack(
          response,
          'revoked',
          replyTo: prepared.$3,
        );
        await _receive((notice['payload'] as Map)['operations'] as List);
        throw StateError('Échange refusé par le pair.');
      }
      final body = await channel.unpack(
        response,
        'response',
        replyTo: prepared.$3,
      );
      final payload = body['payload'] as Map;
      final vector = Map<String, String>.from(payload['vector'] as Map);
      final received = await _receive(
        payload['operations'] as List,
        certified: vector,
      );
      final batch = await journal.batch(
        Map<String, String>.from(payload['known'] as Map? ?? vector),
        peerDigests: _digests(payload),
      );
      final outgoing = batch.operations;
      final packet = await channel.pack('push', {
        'vector': batch.vector,
        'operations': outgoing.map((o) => o.toJson()).toList(),
      });
      return (
        packet,
        await _nonce(channel, packet),
        received,
        outgoing.length,
        body['device'] as String,
        payload['more'] == true && received > 0,
        batch.more,
      );
    });
    final ack = await transport.send(peer, 'exchange', push.$1);
    // Continuer seulement si le dernier lot a fait avancer les choses : une
    // modification que le pair refuse ne doit pas être renvoyée en boucle.
    final accepted = await _serial(() async {
      final body = await prepared.$1.unpack(ack, 'ack', replyTo: push.$2);
      await _record(push.$5, 'lan', push.$4, push.$3);
      return (body['payload'] as Map)['received'] as int;
    });
    return (push.$3, push.$6 || (push.$7 && accepted > 0));
  }

  Future<String> _nonce(PeerChannel channel, String packet) async =>
      ((await channel.cipher.open(
                packet,
                channel.key,
                context: channel.establishmentId,
              ))['body']
              as Map)['nonce']
          as String;

  Future<int> _receive(List values, {Map<String, String>? certified}) async {
    final ops = values
        .map((v) => SyncOperation.fromJson(Map<String, Object?>.from(v as Map)))
        .toList();
    final count = await manager.db.transaction(() async {
      final (count, refused) = await journal.receiveEach(ops);
      if (certified != null) {
        final local = await journal.vector();
        for (final entry in certified.entries) {
          // Une modification refusée laisse un trou : redemander la suite au
          // prochain échange plutôt que de croire ce journal complet.
          if (refused.contains(entry.key)) continue;
          final hlc = Hlc.parse(entry.value);
          if (hlc.node != entry.key || hlc.toString() != entry.value) {
            throw StateError('Vecteur invalide.');
          }
          // Un préfixe certifié ne peut avancer que si sa dernière opération
          // est présente. Les imports QR ne certifient aucun préfixe.
          final last =
              await (manager.db.select(manager.db.ops)..where(
                    (o) =>
                        o.deviceId.equals(entry.key) &
                        o.hlc.equals(entry.value),
                  ))
                  .getSingleOrNull();
          if (last == null) continue;
          if (!local.containsKey(entry.key) ||
              hlc.compareTo(Hlc.parse(local[entry.key]!)) > 0) {
            await manager.db
                .into(manager.db.syncState)
                .insertOnConflictUpdate(
                  SyncStateCompanion.insert(
                    originDeviceId: entry.key,
                    lastHlc: entry.value,
                  ),
                );
          }
        }
      }
      return count;
    });
    final own = context.value;
    final device = await (manager.db.select(
      manager.db.devices,
    )..where((d) => d.id.equals(own.deviceId))).getSingle();
    final account = own.accountId == null
        ? null
        : await (manager.db.select(
            manager.db.accounts,
          )..where((a) => a.id.equals(own.accountId!))).getSingleOrNull();
    if (device.revokedAt != null ||
        device.deletedAt != null ||
        account?.status == 'disabled' ||
        account?.deletedAt != null) {
      await keys.destroy();
      await keyStore.destroy(own.establishmentId);
      await manager.destroy();
      context.clear();
      enrollment.current.clear();
      writer.reset();
      clinical.clear();
      await stop();
      throw StateError('Cet appareil a été révoqué.');
    }
    final clock = await writer.clock();
    for (final op in ops) {
      clock.receive(Hlc.parse(op.hlc));
    }
    if (count > 0) clinical.notify(ClinicalChange.data);
    return count;
  }

  Future<List<String>> exportQr() => _serial(() async {
    if (!supported) {
      throw UnsupportedError('Partage local indisponible sur le web.');
    }
    final channel = await _getChannel();
    final operations = await journal.missing({});
    // Le QR transporte un journal complet, chiffré et signé ; le lecteur
    // connaît déjà les clés des appareils grâce à l’enrôlement.
    return QrChunks.split(
      await channel.pack('qr', {
        'operations': operations.map((o) => o.toJson()).toList(),
      }),
    );
  });
  Future<int?> importQr(String value) => _serial(() async {
    if (!supported) {
      throw UnsupportedError('Partage local indisponible sur le web.');
    }
    if ((jsonDecode(value) as Map)['kind'] == 'lopitalo.enroll.v1') {
      await enrollment.join(value);
      await start();
      return 0;
    }
    final packet = await assembler.add(value);
    if (packet == null) return null;
    final body = await (await _getChannel()).unpack(packet, 'qr');
    final received = await _receive(
      (body['payload'] as Map)['operations'] as List,
    );
    await _record(body['device'] as String, 'qr', 0, received);
    return received;
  });
  Future<void> _record(String peer, String via, int sent, int received) async {
    await manager.db
        .into(manager.db.syncPeers)
        .insertOnConflictUpdate(
          SyncPeersCompanion.insert(
            peerDeviceId: peer,
            lastExchangeAt: DateTime.now(),
            transport: via,
            sentCount: Value(sent),
            receivedCount: Value(received),
          ),
        );
    clinical.notify(ClinicalChange.data);
  }
}
