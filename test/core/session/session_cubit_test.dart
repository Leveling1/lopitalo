import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/core/session/session_cubit.dart';
import 'package:lopitalo/core/session/session_gate.dart';

class _Gate implements SessionGate {
  int selections = 0;
  @override
  Future<void> opened() async {}
  @override
  Future<void> selectService(String service) async {
    selections++;
  }

  @override
  Future<void> lock() async {}
  @override
  Future<void> signOut() async {}
  @override
  Future<void> paused() async {}
  @override
  Future<bool> resumed() async => false;
}

void main() {
  test(
    'service déjà choisi : actualise la session sans sélectionner par nom',
    () async {
      final gate = _Gate();
      final cubit = SessionCubit(gate);
      addTearDown(cubit.close);
      cubit.reflectService('Service fictif');
      expect(cubit.state, isNull);
      cubit.open(
        const Session(
          workspace: WorkspaceKind.care,
          initials: 'TF',
          fullName: 'Test Fictif',
          roleLabel: 'Rôle fictif',
          serviceName: 'Ancien',
          establishmentName: 'Établissement fictif',
        ),
      );
      cubit.reflectService('Service fictif');
      expect(cubit.state!.serviceName, 'Service fictif');
      expect(gate.selections, 0);
    },
  );
}
