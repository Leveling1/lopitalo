import 'package:lopitalo/features/sync/data/data_sources/local_datasource/sync_local_datasource.dart';
import 'package:lopitalo/features/sync/data/repositories/sync_repository_impl.dart';
import 'dart:async';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/database/services/local_session_store.dart';
import 'package:lopitalo/features/sync/data/local_engine/enrollment_service.dart';
import 'package:lopitalo/features/sync/data/local_engine/local_sync_engine.dart';
import 'package:lopitalo/features/sync/data/local_engine/transit_cipher.dart';
import 'package:lopitalo/features/sync/domain/repositories/peer_transport.dart';
import '../../../../core/database/test_database.dart';
import '../../../../support/clinic_stack.dart';

class MemoryTransport implements PeerTransport {
  MemoryTransport(this.port);
  final int port;
  static final handlers = <int, Future<String> Function(String, String)>{};
  final controller = StreamController<Uri>.broadcast();
  @override
  bool get supported => true;
  @override
  Stream<Uri> get peers => controller.stream;
  @override
  Future<List<Uri>> endpoints() async => [Uri.parse('http://127.0.0.1:$port')];
  @override
  Future<int> start(
    String deviceId,
    Future<String> Function(String, String) handler,
  ) async {
    handlers[port] = handler;
    return port;
  }

  @override
  Future<String> send(Uri peer, String path, String body) =>
      handlers[peer.port]!(path, body);
  @override
  Future<void> stop() async {
    handlers.remove(port);
  }
}

class SyncTestStack {
  SyncTestStack(this.t, this.current, this.clinical, int port) {
    transport = MemoryTransport(port);
    store = EstablishmentKeyStore(t.secrets);
    enrollment = EnrollmentService(
      manager: t.manager,
      context: t.context,
      current: current,
      keys: t.keys,
      keyStore: store,
      writer: t.writer,
      sessions: LocalSessionStore(t.manager, t.context),
      transport: transport,
      platform: 'android',
    );
    engine = LocalSyncEngine(
      manager: t.manager,
      context: t.context,
      keys: t.keys,
      keyStore: store,
      writer: t.writer,
      clinical: clinical,
      transport: transport,
      enrollment: enrollment,
    );
  }
  final TestDatabase t;
  final CurrentAccountHolder current;
  final ClinicalContext clinical;
  late final MemoryTransport transport;
  late final EstablishmentKeyStore store;
  late final EnrollmentService enrollment;
  late final LocalSyncEngine engine;
  static Future<SyncTestStack> owner() async {
    final clinic = await ClinicStack.create();
    return SyncTestStack(clinic.t, clinic.current, clinic.clinical, 10001);
  }

  static Future<SyncTestStack> fresh() async {
    final t = await TestDatabase.create(deviceId: 'fresh');
    t.context.clear();
    return SyncTestStack(t, CurrentAccountHolder(), ClinicalContext(), 10002);
  }

  SyncLocalDataSource get datasource => SyncLocalDataSource(
    manager: t.manager,
    context: t.context,
    writer: t.writer,
  );
  SyncRepositoryImpl get repository => SyncRepositoryImpl(datasource);

  Future<String> patient() => t.writer.insert('patients', {
    'provisional_number': 'P-${t.context.value.deviceCode}-0001',
    'last_name': 'Fictif',
    'first_name': 'Exemple',
  });

  Future<void> join(SyncTestStack owner) async {
    await engine.importQr(await owner.offer());
    t.context.value = t.context.value.withAccount(
      owner.t.context.value.accountId,
    );
  }

  Future<String> offer() async {
    await engine.start();
    return engine.createEnrollment((await transport.endpoints()).first);
  }

  Future<void> dispose() async {
    await engine.stop();
    await transport.controller.close();
    await t.dispose();
  }
}
