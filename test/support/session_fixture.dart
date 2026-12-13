import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/access/app_access.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/core/session/session_cubit.dart';
import 'package:lopitalo/core/session/session_gate.dart';

/// Droits des rôles du modèle de départ, pour les tests d'interface.
abstract final class TestRights {
  static final admin = {for (final p in Permissions.catalog) p.code};
  static const doctor = {
    Permissions.patientRead,
    Permissions.patientAdmit,
    Permissions.vitalsWrite,
    Permissions.careWrite,
    Permissions.notesWrite,
    Permissions.labRead,
    Permissions.labRequest,
    Permissions.alarmsManage,
    Permissions.auditRead,
  };
  static const nurse = {
    Permissions.patientRead,
    Permissions.vitalsWrite,
    Permissions.notesWrite,
    Permissions.labRead,
  };
  static const lab = {Permissions.labRead, Permissions.labResultWrite};
  static const direction = {
    Permissions.patientRead,
    Permissions.labRead,
    Permissions.usersManage,
    Permissions.devicesManage,
    Permissions.auditRead,
    Permissions.auditAccessRead,
  };
}

/// Session fictive avec ces droits.
Session fakeSession(Set<String> permissions, {bool wholeEstablishment = true}) {
  final access = AppAccess(
    permissions: permissions,
    wholeEstablishment: wholeEstablishment,
  );
  return Session(
    workspace: access.workspace,
    initials: 'TF',
    fullName: 'Test Fictif',
    roleLabel: 'Rôle de test',
    serviceName: 'Service de test',
    establishmentName: 'Établissement fictif',
    access: access,
  );
}

class FakeSessionGate implements SessionGate {
  @override
  Future<void> opened() async {}
  @override
  Future<void> selectService(String service) async {}
  @override
  Future<void> lock() async {}
  @override
  Future<void> signOut() async {}
  @override
  Future<void> paused() async {}
  @override
  Future<bool> resumed() async => false;
}

/// Place [child] sous une session ouverte avec ces droits (tous par défaut).
Widget withSession(
  Widget child, {
  Set<String>? permissions,
  bool wholeEstablishment = true,
}) => BlocProvider<SessionCubit>(
  create: (_) => SessionCubit(FakeSessionGate())
    ..open(
      fakeSession(
        permissions ?? TestRights.admin,
        wholeEstablishment: wholeEstablishment,
      ),
    ),
  child: child,
);
