import 'dart:async';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/features/sync/data/backend/backend_sync_exception.dart';
import 'package:lopitalo/features/sync/data/background/backend_sync_scheduler.dart';
import 'package:lopitalo/features/sync/data/repositories/backend_sync_repository_impl.dart';
import 'package:lopitalo/features/sync/domain/usecases/run_backend_sync.dart';
import '../../../../support/clinic_stack.dart';
import '../backend/backend_sync_test.dart' show FakeBackend;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ClinicStack c;
  late FakeBackend backend;
  late BackendSyncScheduler scheduler;
  setUp(() async {
    c = await ClinicStack.create();
    backend = FakeBackend();
    final repository = BackendSyncRepositoryImpl(
      manager: c.t.manager,
      context: c.t.context,
      backend: backend,
      clinical: c.clinical,
      writer: c.t.writer,
    );
    scheduler = BackendSyncScheduler(
      RunBackendSync(repository),
      c.t.manager,
      c.t.context,
      c.clinical,
    );
  });
  tearDown(() async {
    await scheduler.stop();
    await c.dispose();
  });
  test('une écriture déclenche le transport sans ouvrir un écran', () async {
    await scheduler.start();
    await Future<void>.delayed(const Duration(milliseconds: 700));
    final sent = Completer<void>();
    backend.respond = (r) async {
      if (r.operations.any((o) => o.table == 'patients') && !sent.isCompleted)
        sent.complete();
      return backend.page(r);
    };
    await c.t.writer.insert('patients', {
      'provisional_number': 'P-FICTIF-AUTO',
      'last_name': 'Dossier fictif',
      'first_name': 'Test',
    });
    await sent.future.timeout(const Duration(seconds: 5));
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await scheduler.stop();
    final count = backend.requests.length;
    await c.t.writer.insert('patients', {
      'provisional_number': 'P-FICTIF-STOP',
      'last_name': 'Dossier fictif',
      'first_name': 'Test',
    });
    await Future<void>.delayed(const Duration(milliseconds: 700));
    expect(backend.requests.length, count);
  });
  test(
    'une coupure respecte le délai de reprise, un retour au premier plan réessaie',
    () async {
      backend.respond = (_) async =>
          throw const BackendSyncException('Hors ligne');
      await scheduler.start();
      expect(backend.requests, hasLength(1));
      await c.t.writer.insert('patients', {
        'provisional_number': 'P-FICTIF-RETRY',
        'last_name': 'Dossier fictif',
        'first_name': 'Test',
      });
      await Future<void>.delayed(const Duration(milliseconds: 700));
      expect(backend.requests, hasLength(1));
      final resumed = Completer<void>();
      backend.respond = (r) async {
        if (!resumed.isCompleted) resumed.complete();
        return backend.page(r);
      };
      final refresh = c.clinical.changes.firstWhere(
        (e) => e == ClinicalChange.data,
      );
      scheduler.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await refresh.timeout(const Duration(seconds: 5));
      await resumed.future.timeout(const Duration(seconds: 5));
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(backend.requests.length, greaterThan(1));
    },
  );
}
