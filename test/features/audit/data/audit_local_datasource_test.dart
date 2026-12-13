import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/features/audit/domain/entities/audit_filter.dart';
import 'package:lopitalo/features/audit/data/data_sources/local_datasource/audit_local_datasource.dart';
import '../audit_test_stack.dart';
import '../../patients/patients_test_stack.dart';

void main() {
  late AuditTestStack s;
  setUp(() async => s = await AuditTestStack.create());
  tearDown(() => s.dispose());

  test(
    'résout admission, auteur, appareil et anciennes valeurs du journal',
    () async {
      final clinic = s.clinic;
      final admission = await patientsSource(clinic).admit(fakeAdmission());
      final db = clinic.t.manager.db;
      final priority = (await db.select(db.priorityLevels).get()).first;
      await clinic.t.writer.update('admissions', admission, {
        'priority_level_id': priority.id,
      });
      final data = await s.source.readAuditData();
      final event = data.events.firstWhere((e) => e.action == 'Admission de');
      expect(event.record, 'Testeur Paul');
      expect(event.author, isNotEmpty);
      expect(event.accountId, clinic.current.value.accountId);
      expect(event.device, isNotEmpty);
      expect(event.tableName, 'admissions');
      expect(event.operation, 'insert');
      final changed = data.events.firstWhere(
        (e) => e.action == 'Priorité modifiée',
      );
      expect(changed.change!.$1, contains('Prioritaire'));
      expect(changed.change!.$2, contains(priority.name));
      expect(
        data.recordEvents.every(
          (e) => e.patientId == clinic.clinical.patientId,
        ),
        isTrue,
      );
      expect(
        data.events.map((e) => e.detail).join(),
        isNot(contains('password_hash')),
      );
    },
  );

  test('consultations séparées et recherche par identifiant de compte', () async {
    final clinic = s.clinic;
    final patients = patientsSource(clinic);
    final admission = await patients.admit(fakeAdmission());
    await patients.openFile(admission);
    final other = await clinic.t.writer.insert('accounts', {
      'username': 'test-autre',
      'last_name': 'Fictif',
      'first_name': 'Autre',
    });
    final context = clinic.t.context.value;
    await clinic.t.manager.db.customStatement(
      'INSERT INTO record_access_logs (id, establishment_id, patient_id, account_id, device_id, opened_at, context, signature) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
      [
        'other-access',
        context.establishmentId,
        clinic.clinical.patientId,
        other,
        context.deviceId,
        DateTime.now().toUtc().toIso8601String(),
        'export',
        'test',
      ],
    );
    final log = await s.source.readAuditData();
    expect(log.events.any((e) => e.tableName == 'record_access_logs'), isFalse);
    final data = await s.source.readAuditData(
      AuditFilter(accountId: other),
      true,
    );
    expect(data.events, hasLength(1));
    expect(data.events.single.action, 'Dossier exporté');
    expect(data.events.single.author, 'Fictif Autre');
    expect(data.events.single.record, 'Testeur Paul');
    final byAccount = (await s.getByAccount(
      other,
    )).getOrElse(() => throw StateError('échec'));
    expect(byAccount.events, data.events);
    expect(
      (await s.source.readAuditData(
        const AuditFilter(accountId: 'absent'),
        true,
      )).events,
      isEmpty,
    );
  });

  test(
    'filtres patient, séjour et période ; aucune écriture pendant la lecture',
    () async {
      final patients = patientsSource(s.clinic);
      final first = await patients.admit(fakeAdmission());
      final patient = s.clinic.clinical.patientId!;
      await patients.admit(
        fakeAdmission(lastName: 'Fictif', firstName: 'Deux'),
      );
      final db = s.clinic.t.manager.db;
      final before = await db.select(db.ops).get();
      final history = await s.source.readAuditData(
        AuditFilter(admissionId: first),
      );
      expect(history.events, isNotEmpty);
      expect(history.events.every((e) => e.admissionId == first), isTrue);
      final patientHistory = await s.source.readAuditData(
        AuditFilter(patientId: patient),
      );
      expect(
        patientHistory.events.every((e) => e.patientId == patient),
        isTrue,
      );
      final future = DateTime.now().add(const Duration(days: 1));
      expect(
        (await s.source.readAuditData(AuditFilter(since: future))).events,
        isEmpty,
      );
      expect(
        (await s.source.readAuditData(
          AuditFilter(until: DateTime(2000)),
        )).events,
        isEmpty,
      );
      expect(await db.select(db.ops).get(), before);
    },
  );

  test(
    'périmètre du service : aucun événement global ou patient non autorisé',
    () async {
      await patientsSource(s.clinic).admit(fakeAdmission());
      final a = s.clinic.current.value;
      s.clinic.current.value = CurrentAccount(
        accountId: a.accountId,
        establishmentId: a.establishmentId,
        permissions: a.permissions,
        wholeEstablishment: false,
        unitIds: const {'autre-service'},
      );
      expect((await s.source.readAuditData()).events, isEmpty);
      expect(
        (await s.source.readAuditData(const AuditFilter(), true)).events,
        isEmpty,
      );
      final unit = (await s.clinic.reader.careUnits());
      expect(unit, isEmpty);
    },
  );

  test(
    'opération inconnue et JSON invalide : repli lisible sans secret',
    () async {
      final db = s.clinic.t.manager.db;
      final op = (await db.select(db.ops).get()).last;
      await db.customStatement(
        'INSERT INTO ops SELECT ?, establishment_id, hlc, device_id, account_id, ?, row_id, action, ?, schema_version, signature, server_received_at FROM ops WHERE id = ?',
        ['unknown-op', 'future_table', '{invalid', op.id],
      );
      final event = (await s.source.readAuditData()).events.firstWhere(
        (e) => e.id == 'unknown-op',
      );
      expect(event.action, 'Élément ajouté');
      expect(event.detail, isNull);
    },
  );
  test('constantes et valeurs liées : même patient et même séjour', () async {
    final clinic = s.clinic;
    final admission = await patientsSource(clinic).admit(fakeAdmission());
    final patient = clinic.clinical.patientId!;
    final reading = await clinic.t.writer.insert('vital_readings', {
      'patient_id': patient,
      'admission_id': admission,
      'taken_at': DateTime.now(),
    });
    final parameter =
        (await clinic.t.manager.db
                .select(clinic.t.manager.db.vitalParameters)
                .get())
            .first;
    await clinic.t.writer.insert('vital_values', {
      'reading_id': reading,
      'parameter_id': parameter.id,
      'value_num': 38.5,
    });
    final data = await s.source.readAuditData(
      AuditFilter(admissionId: admission, type: 'Relevés'),
    );
    expect(data.events, hasLength(2));
    expect(
      data.events.every(
        (e) => e.patientId == patient && e.admissionId == admission,
      ),
      isTrue,
    );
    expect(data.events.map((e) => e.action), contains('Constantes saisies'));
    expect(data.events.first.detail, contains('38.5'));
  });

  test(
    'horloge injectée : périodes et affichage indépendants de la date réelle',
    () async {
      await patientsSource(s.clinic).admit(fakeAdmission());
      final source = AuditLocalDataSource(
        manager: s.clinic.t.manager,
        current: s.clinic.current,
        context: s.clinic.clinical,
        now: () => DateTime(2100, 1, 8),
      );
      expect(
        (await source.readAuditData(
          const AuditFilter(period: AuditPeriod.today),
        )).events,
        isEmpty,
      );
      expect(
        (await source.readAuditData(
          const AuditFilter(period: AuditPeriod.week),
        )).events,
        isEmpty,
      );
      expect((await source.readAuditData()).events, isNotEmpty);
      final stay = s.clinic.clinical.admissionId!;
      s.clinic.clinical.clear();
      final history = (await s.getStay(
        stay,
      )).getOrElse(() => throw StateError('échec'));
      expect(history.recordEvents, isNotEmpty);
      expect(history.patient, 'Testeur Paul');
    },
  );
}
