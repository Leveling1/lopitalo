import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/features/audit/domain/entities/audit_filter.dart';
import 'package:lopitalo/features/audit/presentation/bloc/audit_bloc.dart';
import '../../../patients/patients_test_stack.dart';
import '../../audit_test_stack.dart';

void main() {
  late AuditTestStack s;
  late AuditBloc bloc;
  setUp(() async {
    s = await AuditTestStack.create();
    bloc = s.bloc();
  });
  tearDown(() async {
    await bloc.close();
    await s.dispose();
  });

  Future<AuditState> loaded() => bloc.stream.firstWhere(
    (s) => s.status == LoadStatus.success || s.status == LoadStatus.failure,
  );

  test('charge les données et filtre les consultations par compte', () async {
    expect(bloc.state.status, LoadStatus.initial);
    bloc.add(const AuditRequested());
    expect((await loaded()).data, isNotNull);
    final patients = patientsSource(s.clinic);
    final id = await patients.admit(fakeAdmission());
    await patients.openFile(id);
    bloc.add(
      AuditFilterChanged(
        AuditFilter(accountId: s.clinic.current.value.accountId),
        accesses: true,
      ),
    );
    final state = await loaded();
    expect(state.accesses, isTrue);
    expect(state.data!.events, hasLength(1));
  });

  test(
    'relit sur changement clinique et oublie les données à la déconnexion',
    () async {
      bloc.add(const AuditRequested());
      await loaded();
      final count = bloc.state.data!.events.length;
      await patientsSource(s.clinic).admit(fakeAdmission());
      s.clinic.clinical.notify(ClinicalChange.data);
      expect((await loaded()).data!.events.length, greaterThan(count));
      s.clinic.current.clear();
      s.clinic.clinical.clear();
      final state = await loaded();
      expect(state.status, LoadStatus.failure);
      expect(state.data, isNull);
      await bloc.close();
      s.clinic.clinical.notify(ClinicalChange.data);
    },
  );
  test(
    'compte avec audit.access.read seul : ouvre les consultations',
    () async {
      final a = s.clinic.current.value;
      s.clinic.current.value = CurrentAccount(
        accountId: a.accountId,
        establishmentId: a.establishmentId,
        permissions: const {Permissions.auditAccessRead},
        wholeEstablishment: true,
        unitIds: const {},
      );
      bloc.add(const AuditRequested());
      final state = await loaded();
      expect(state.status, LoadStatus.success);
      expect(state.accesses, isTrue);
      expect(state.data!.events, isEmpty);
    },
  );
}
