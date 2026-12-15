import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/features/sync/data/background/push_notifications.dart';
import '../../../../support/clinic_stack.dart';

void main() {
  test('seul le signal minimal autorise un réveil', () {
    expect(isSyncSignal({'kind': 'sync_v1'}), isTrue);
    expect(isSyncSignal({'kind': 'sync_v1', 'patient': 'fictif'}), isFalse);
    expect(isSyncSignal({}), isFalse);
  });
  test(
    'une session fermée dissocie le jeton sans viser un autre appareil',
    () async {
      final stack = await ClinicStack.create();
      addTearDown(stack.dispose);
      final service = PushNotifications(stack.t.manager, stack.clinical);
      final device = stack.t.context.value;
      final id = stack.current.value.accountId;
      expect(await service.registration(device.deviceId, id), isNull);
      await stack.t.manager.db.customStatement(
        'UPDATE local_session SET account_id=NULL, unlocked_until=NULL',
      );
      expect(await service.registration(device.deviceId, id), '');
      expect(await service.registration('autre', id), isNull);
    },
  );
}
