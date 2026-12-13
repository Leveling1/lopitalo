import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/access/app_access.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/routes/app_routes.dart';

import '../../support/session_fixture.dart';

AppAccess _access(Set<String> rights, {bool whole = false}) =>
    AppAccess(permissions: rights, wholeEstablishment: whole);

void main() {
  test('accueil selon les droits, jamais selon le nom du rôle', () {
    expect(
      _access(TestRights.admin, whole: true).workspace,
      WorkspaceKind.direction,
    );
    expect(
      _access(TestRights.direction, whole: true).workspace,
      WorkspaceKind.direction,
    );
    expect(_access(TestRights.doctor).workspace, WorkspaceKind.care);
    expect(_access(TestRights.nurse).workspace, WorkspaceKind.care);
    expect(_access(TestRights.lab).workspace, WorkspaceKind.lab);
    // Consulter les examens sans voir les patients : accueil laboratoire.
    expect(_access({'lab.read'}).workspace, WorkspaceKind.lab);
    // Gérer le personnel d'un seul service : accueil des soins.
    expect(
      _access({...TestRights.doctor, 'users.manage'}).workspace,
      WorkspaceKind.care,
    );
  });

  test('actions : une seule permission suffit', () {
    final nurse = _access(TestRights.nurse);
    expect(nurse.allows(AppAction.recordVitals), isTrue);
    expect(nurse.allows(AppAction.writeHandover), isTrue);
    expect(nurse.allows(AppAction.markSeen), isTrue);
    expect(nurse.allows(AppAction.admitPatient), isFalse);
    expect(nurse.allows(AppAction.requestExam), isFalse);
    expect(nurse.allows(AppAction.writeCare), isFalse);
    expect(AppAccess.none.allows(AppAction.readPatients), isFalse);
  });

  test('écrans : interdits sans le droit, ouverts sinon', () {
    final nurse = _access(TestRights.nurse);
    expect(nurse.allowsRoute(AppRoutes.home), isTrue);
    expect(nurse.allowsRoute(AppRoutes.settings), isTrue);
    expect(nurse.allowsRoute(AppRoutes.sync), isTrue);
    expect(nurse.allowsRoute(AppRoutes.patients), isTrue);
    expect(nurse.allowsRoute(AppRoutes.vitalsNew), isTrue);
    expect(nurse.allowsRoute(AppRoutes.admission), isFalse);
    expect(nurse.allowsRoute(AppRoutes.users), isFalse);
    expect(nurse.allowsRoute(AppRoutes.audit), isFalse);
    expect(nurse.allowsRoute(AppRoutes.labEntry), isFalse);

    final lab = _access(TestRights.lab);
    expect(lab.allowsRoute(AppRoutes.lab), isTrue);
    expect(lab.allowsRoute(AppRoutes.labEntry), isTrue);
    expect(lab.allowsRoute(AppRoutes.patients), isFalse);
    expect(lab.allowsRoute(AppRoutes.services), isFalse);

    final admin = _access(TestRights.admin, whole: true);
    for (final route in AccessRules.routes.keys) {
      expect(admin.allowsRoute(route), isTrue, reason: route);
    }
  });
}
