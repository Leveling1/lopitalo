import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/clinical/service_field.dart';
import 'package:lopitalo/features/settings/data/data_sources/local_datasource/settings_local_datasource.dart';
import 'package:lopitalo/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:lopitalo/features/settings/domain/entities/settings_data.dart';
import 'package:lopitalo/features/settings/domain/usecases/settings_usecases.dart';

import '../../sync/data/local_engine/sync_test_stack.dart';

SettingsLocalDataSource settings(SyncTestStack stack) =>
    SettingsLocalDataSource(
      manager: stack.t.manager,
      writer: stack.t.writer,
      current: stack.current,
      context: stack.clinical,
    );

void main() {
  test(
    'les réglages de champs distincts convergent après des ajouts hors ligne',
    () async {
      final a = await SyncTestStack.owner();
      addTearDown(a.dispose);
      final b = await SyncTestStack.fresh();
      addTearDown(b.dispose);
      await b.join(a);
      b.current.value = a.current.value;

      final first = settings(a);
      final second = settings(b);
      final service = (await first.readSettingsData()).services.first;
      final saveA = SaveSettingsService(
        SettingsRepositoryImpl(first),
        a.current,
      );
      final saveB = SaveSettingsService(
        SettingsRepositoryImpl(second),
        b.current,
      );
      expect(
        (await saveA(
          SettingsServiceFieldEdit(
            service.id,
            ServiceFieldKind.vital,
            const ServiceField(
              code: '',
              label: 'Constante fictive',
              unit: 'mL',
            ),
          ),
        )).isRight(),
        isTrue,
      );
      expect(
        (await saveB(
          SettingsServiceFieldEdit(
            service.id,
            ServiceFieldKind.followup,
            const ServiceField(code: '', label: 'Rubrique fictive'),
          ),
        )).isRight(),
        isTrue,
      );

      expect(
        (await saveA(
          SettingsServiceFieldEdit(
            service.id,
            ServiceFieldKind.vital,
            const ServiceField(code: 'temp', label: 'Température'),
            measurementUnit: '°F',
          ),
        )).isRight(),
        isTrue,
      );
      await b.engine.start();
      await b.engine.exchange((await a.transport.endpoints()).first);
      final onA = (await first.readSettingsData()).services.firstWhere(
        (s) => s.id == service.id,
      );
      final onB = (await second.readSettingsData()).services.firstWhere(
        (s) => s.id == service.id,
      );
      expect(
        onA.fields[ServiceFieldKind.vital]!.map((f) => f.label),
        contains('Constante fictive'),
      );
      expect(
        onB.fields[ServiceFieldKind.followup]!.map((f) => f.label),
        contains('Rubrique fictive'),
      );
      final temperature = onB.fields[ServiceFieldKind.vital]!.firstWhere(
        (f) => f.code == 'temp',
      );
      expect(temperature.unit, '°F');
      expect(temperature.measurementCode, isNotNull);
      expect(onA.fields, onB.fields);
    },
  );
}
