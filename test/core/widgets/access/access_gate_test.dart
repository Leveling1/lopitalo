import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/access/app_access.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/widgets/access/access_gate.dart';

import '../../../support/session_fixture.dart';

class _Probe extends StatelessWidget {
  const _Probe();

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const AccessGate(action: AppAction.admitPatient, child: Text('Admettre')),
      if (context.canOpen('${AppRoutes.users}?id=fictif'))
        const Text('Personnel'),
    ],
  );
}

Future<void> _pump(WidgetTester tester, Set<String> rights) =>
    tester.pumpWidget(
      withSession(
        const Directionality(textDirection: TextDirection.ltr, child: _Probe()),
        permissions: rights,
        wholeEstablishment: false,
      ),
    );

void main() {
  testWidgets('infirmier : ni Admettre ni Personnel', (tester) async {
    await _pump(tester, TestRights.nurse);
    expect(find.text('Admettre'), findsNothing);
    expect(find.text('Personnel'), findsNothing);
  });

  testWidgets('médecin : Admettre, sans Personnel', (tester) async {
    await _pump(tester, TestRights.doctor);
    expect(find.text('Admettre'), findsOneWidget);
    expect(find.text('Personnel'), findsNothing);
  });

  testWidgets('administrateur : tout', (tester) async {
    await _pump(tester, TestRights.admin);
    expect(find.text('Admettre'), findsOneWidget);
    expect(find.text('Personnel'), findsOneWidget);
  });
}
