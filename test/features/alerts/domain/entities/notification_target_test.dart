import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/features/alerts/domain/entities/notification_target.dart';

void main() {
  test('aller-retour de chaque destination', () {
    for (final target in const [
      NotificationTarget.patient(
        accountId: 'compte',
        patientId: 'patient',
        admissionId: 'sejour',
      ),
      NotificationTarget.patient(accountId: 'compte', patientId: 'patient'),
      NotificationTarget.patients(accountId: 'compte'),
    ]) {
      expect(NotificationTarget.decode(target.encode()), target);
    }
  });

  test('contenu absent, ancien ou inconnu : aucune destination', () {
    for (final payload in [
      '',
      'texte',
      '[]',
      '42',
      '{}',
      '{"kind":"patient","account":"compte"}',
      '{"kind":"autre","account":"compte","patient":"p"}',
      '{"kind":"patients"}',
      '{"kind":"patient","account":1,"patient":"p"}',
    ]) {
      expect(NotificationTarget.decode(payload), isNull, reason: payload);
    }
  });
}
