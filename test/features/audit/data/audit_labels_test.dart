import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/features/audit/data/models/audit_labels.dart';

void main() {
  test('le verbe s’accorde avec le nom', () {
    String label(String table, String action) =>
        AuditLabels.action(table, action, const {});
    expect(label('exam_requests', 'update'), 'Demande d’examen modifiée');
    expect(label('exam_request_events', 'insert'), 'Étape d’examen ajoutée');
    expect(label('patients', 'insert'), 'Fiche patient ajoutée');
    expect(label('medical_history', 'insert'), 'Antécédent ajouté');
    expect(label('beds', 'update'), 'Lit modifié');
    expect(label('vital_readings', 'update'), 'Constantes modifiées');
  });
}
