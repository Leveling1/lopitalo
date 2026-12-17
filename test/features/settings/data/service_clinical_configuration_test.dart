import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/clinical/service_field.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/features/patients/data/data_sources/local_datasource/patients_local_datasource.dart';
import 'package:lopitalo/features/patients/domain/entities/clinical_followup.dart';
import 'package:lopitalo/features/settings/domain/entities/settings_data.dart';
import 'package:lopitalo/features/settings/domain/usecases/settings_usecases.dart';
import 'package:lopitalo/features/vitals/data/data_sources/local_datasource/vitals_local_datasource.dart';

import '../../patients/patients_test_stack.dart';
import '../settings_test_stack.dart';

void main() {
  late SettingsTestStack stack;
  late SaveSettingsService save;
  late String service;

  setUp(() async {
    stack = await SettingsTestStack.create();
    save = SaveSettingsService(stack.repository, stack.clinic.current);
    service = (await stack.clinic.reader.activeUnit())!.id;
  });
  tearDown(() => stack.dispose());

  test(
    'ajoute, corrige et retire les champs en conservant les relevés',
    () async {
      final patients = patientsSource(stack.clinic);
      final vitals = VitalsLocalDataSource(
        manager: stack.clinic.t.manager,
        writer: stack.clinic.t.writer,
        reader: stack.clinic.reader,
        context: stack.clinic.clinical,
        current: stack.clinic.current,
      );
      final admission = await patients.admit(fakeAdmission());
      await vitals.record({'temp': (37, null)});
      final vitalKind = ServiceFieldKind.vital;
      final followupKind = ServiceFieldKind.followup;
      Future<void> change(ServiceFieldKind kind, ServiceField field) async {
        final result = await save(
          SettingsServiceFieldEdit(service, kind, field),
        );
        expect(result.isRight(), isTrue, reason: result.toString());
      }

      await change(
        vitalKind,
        const ServiceField(
          code: '',
          label: 'Mesure fictive',
          unit: 'mL',
          decimals: 1,
        ),
      );
      await change(
        followupKind,
        const ServiceField(code: '', label: 'Rubrique fictive'),
      );
      final services = (await stack.source.readSettingsData()).services;
      final care = services.firstWhere((s) => s.id == service);
      final other = services.firstWhere(
        (s) => s.id != service && s.kind == 'care',
      );
      final measure = care.fields[vitalKind]!.firstWhere(
        (f) => f.label == 'Mesure fictive',
      );
      final rubric = care.fields[followupKind]!.firstWhere(
        (f) => f.label == 'Rubrique fictive',
      );
      expect(
        other.fields[vitalKind]!.map((f) => f.code),
        isNot(contains(measure.code)),
      );
      expect(
        other.fields[followupKind]!.map((f) => f.code),
        isNot(contains(rubric.code)),
      );

      final initial = (await vitals.readData()).inputs.firstWhere(
        (f) => f.code == measure.code,
      );
      expect(initial.unit, 'mL');
      expect(initial.decimals, 1);
      final section = (await patients.readData(
        admission,
      )).selected!.clinicalSections.firstWhere((s) => s.code == rubric.code);
      await patients.addClinicalFollowup(
        ClinicalFollowupInput(admission, {section: 'Texte fictif'}),
      );
      await vitals.record({measure.code: (12.5, null)});

      await change(
        vitalKind,
        ServiceField(code: measure.code, label: 'Mesure corrigée'),
      );
      await change(
        followupKind,
        ServiceField(code: rubric.code, label: 'Rubrique corrigée'),
      );
      expect(
        (await vitals.readData()).inputs
            .firstWhere((f) => f.code == measure.code)
            .label,
        'Mesure corrigée',
      );
      final edited = (await patients.readData(admission)).selected!;
      expect(edited.clinicalHistory.single.section.label, 'Rubrique corrigée');
      expect(edited.clinicalHistory.single.content, 'Texte fictif');

      await change(
        vitalKind,
        const ServiceField(code: 'temp', label: 'Température', enabled: false),
      );
      await change(
        vitalKind,
        ServiceField(
          code: measure.code,
          label: 'Mesure corrigée',
          enabled: false,
        ),
      );
      await change(
        followupKind,
        ServiceField(
          code: rubric.code,
          label: 'Rubrique corrigée',
          enabled: false,
        ),
      );
      final lastVitals = await vitals.readData();
      expect(
        lastVitals.inputs.map((f) => f.code),
        isNot(contains(measure.code)),
      );
      expect(lastVitals.inputs.map((f) => f.code), isNot(contains('temp')));
      expect(lastVitals.history.first.details.single.$2, '12,5 mL');
      expect(
        lastVitals.series
            .firstWhere((s) => s.code == measure.code)
            .values
            ?.last,
        12.5,
      );
      await expectLater(
        vitals.record({measure.code: (1, null)}),
        throwsA(isA<VitalFieldUnavailableException>()),
      );
      final lastFile = (await patients.readData(admission)).selected!;
      expect(
        lastFile.clinicalSections.map((s) => s.code),
        isNot(contains(rubric.code)),
      );
      expect(lastFile.clinicalHistory.single.content, 'Texte fictif');
      await expectLater(
        patients.addClinicalFollowup(
          ClinicalFollowupInput(admission, {section: 'Saisie périmée'}),
        ),
        throwsA(isA<PatientActionException>()),
      );
      final entry = lastFile.clinicalHistory.single;
      await patients.addClinicalFollowup(
        ClinicalFollowupInput(admission, {
          entry.section: 'Correction fictive',
        }, editEntryId: entry.id),
      );
      expect(
        (await patients.readData(
          admission,
        )).selected!.clinicalHistory.single.content,
        'Correction fictive',
      );
    },
  );

  test(
    'change l’unité du service sans réétiqueter les relevés ni les normes',
    () async {
      final clinic = stack.clinic;
      final patients = patientsSource(clinic);
      await patients.admit(fakeAdmission());
      final vitals = VitalsLocalDataSource(
        manager: clinic.t.manager,
        writer: clinic.t.writer,
        reader: clinic.reader,
        context: clinic.clinical,
        current: clinic.current,
      );
      const temp = ServiceField(code: 'temp', label: 'Température');
      await vitals.record({'temp': (38.5, null)});
      final oldReading = (await vitals.readData()).history.single;

      final result = await save(
        SettingsServiceFieldEdit(
          service,
          ServiceFieldKind.vital,
          temp,
          measurementUnit: ' °F ',
        ),
      );
      expect(result.isRight(), isTrue, reason: result.toString());
      final fields = (await stack.source.readSettingsData()).services;
      final current = fields.firstWhere((s) => s.id == service);
      final other = fields.firstWhere(
        (s) => s.id != service && s.kind == 'care',
      );
      ServiceField temperature(SettingsService s) =>
          s.fields[ServiceFieldKind.vital]!.firstWhere((f) => f.code == 'temp');
      expect(temperature(current).unit, '°F');
      expect(temperature(other).unit, '°C');

      final data = await vitals.readData();
      final input = data.inputs.firstWhere((f) => f.unit == '°F');
      expect(input.range.normalHigh, isNull);
      expect(input.placeholder, '—');
      await expectLater(
        vitals.record({'temp': (38, null)}),
        throwsA(isA<VitalFieldUnavailableException>()),
      );
      await vitals.record({input.code: (99.5, null)});
      await vitals.record({'temp': (37.8, null)}, readingId: oldReading.id);
      final after = await vitals.readData();
      expect(
        after.history.map((r) => r.details.single.$2),
        containsAll(['99,5 °F', '37,8 °C']),
      );
      final graphs = after.series.where(
        (s) => ServiceField.fieldCode(s.code) == 'temp',
      );
      expect(graphs.map((s) => s.unit), containsAll(['°F', '°C']));
      expect(graphs.every((s) => s.measuredTimes?.length == 1), isTrue);
      expect(graphs.firstWhere((s) => s.unit == '°F').values, [99.5]);
      expect(graphs.firstWhere((s) => s.unit == '°C').values, [37.8]);

      expect(
        (await save(
          SettingsServiceFieldEdit(
            service,
            ServiceFieldKind.vital,
            temp,
            measurementUnit: '',
          ),
        )).isRight(),
        isTrue,
      );
      final cleared = (await vitals.readData()).inputs.firstWhere(
        (f) => f.label == 'Température',
      );
      expect(cleared.unit, isEmpty);
      expect(
        (await save(
          SettingsServiceFieldEdit(
            service,
            ServiceFieldKind.vital,
            temp,
            measurementUnit: '°C',
          ),
        )).isRight(),
        isTrue,
      );
      final restored = (await vitals.readData()).inputs.firstWhere(
        (f) => f.code == 'temp',
      );
      expect(restored.placeholder, '37,8');
      expect(restored.range.normalHigh, 37.5);
    },
  );

  test(
    'refuse un compte sans droit de réglage et un champ d’un autre service',
    () async {
      const kind = ServiceFieldKind.followup;
      const field = ServiceField(code: '', label: 'Rubrique fictive');
      final edit = SettingsServiceFieldEdit(service, kind, field);
      stack.permissions({Permissions.organizationManage});
      expect(
        (await save(edit)).fold((f) => f, (_) => null),
        isA<PermissionFailure>(),
      );
      stack.permissions({
        Permissions.organizationManage,
        Permissions.settingsManage,
      });
      expect((await save(edit)).isRight(), isTrue);
      final services = (await stack.source.readSettingsData()).services;
      final first = services.firstWhere((s) => s.id == service);
      final other = services.firstWhere(
        (s) => s.id != service && s.kind == 'care',
      );
      final configured = first.fields[kind]!.firstWhere(
        (f) => f.label == field.label,
      );
      expect(
        (await save(
          SettingsServiceFieldEdit(other.id, kind, configured),
        )).fold((f) => f, (_) => null),
        isA<ValidationFailure>(),
      );
    },
  );
}
