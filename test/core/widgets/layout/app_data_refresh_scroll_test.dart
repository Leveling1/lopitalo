import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/layout/app_data_refresh.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';

Future<void> pumpPage(
  WidgetTester tester, {
  required Widget body,
  required Future<void> Function() refresh,
  TargetPlatform platform = TargetPlatform.android,
}) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.light.copyWith(platform: platform),
    home: AppRefreshScope(
      refresh: refresh,
      busy: false,
      message: 'Données à jour',
      child: AppPage(body: body),
    ),
  ),
);

Widget longList(ScrollController controller) => ListView.builder(
  controller: controller,
  itemExtent: 64,
  itemCount: 60,
  itemBuilder: (_, index) => Text('Élément fictif $index'),
);

void main() {
  testWidgets('Android garde les limites du scroll pendant le tirage', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    var calls = 0;
    await pumpPage(
      tester,
      body: longList(controller),
      refresh: () async => calls++,
    );

    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(ListView)),
    );
    await gesture.moveBy(const Offset(0, 300));
    await tester.pump();
    expect(controller.offset, controller.position.minScrollExtent);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(calls, 1);

    controller.jumpTo(controller.position.maxScrollExtent);
    await tester.pump();
    final bottomGesture = await tester.startGesture(
      tester.getCenter(find.byType(ListView)),
    );
    await bottomGesture.moveBy(const Offset(0, -300));
    await tester.pump();
    expect(controller.offset, controller.position.maxScrollExtent);
    await bottomGesture.up();
    await tester.pumpAndSettle();
    expect(calls, 1);
  });

  testWidgets('iOS revient en haut après le rebond de rafraîchissement', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    var calls = 0;
    await pumpPage(
      tester,
      platform: TargetPlatform.iOS,
      body: longList(controller),
      refresh: () async => calls++,
    );
    await tester.drag(find.byType(ListView), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(controller.offset, closeTo(0, 0.1));
    expect(calls, 1);
  });

  testWidgets('une liste imbriquée ne rafraîchit pas toute la page', (
    tester,
  ) async {
    var calls = 0;
    await pumpPage(
      tester,
      refresh: () async => calls++,
      body: ListView(
        children: [
          SizedBox(
            height: 250,
            child: ListView(
              key: const Key('nested'),
              primary: false,
              children: const [Text('Liste secondaire fictive')],
            ),
          ),
          const SizedBox(height: 1200),
        ],
      ),
    );
    await tester.drag(find.byKey(const Key('nested')), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(calls, 0);
  });

  testWidgets('revenir en haut en un geste ne lance pas le refresh', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    var calls = 0;
    await pumpPage(
      tester,
      body: longList(controller),
      refresh: () async => calls++,
    );
    controller.jumpTo(200);
    await tester.pump();
    await tester.drag(find.byType(ListView), const Offset(0, 500));
    await tester.pumpAndSettle();
    expect(controller.offset, 0);
    expect(calls, 0);

    await tester.drag(find.byType(ListView), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(calls, 1);
  });

  testWidgets('le scroll reste disponible pendant une actualisation', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    final pending = Completer<void>();
    var calls = 0;
    await pumpPage(
      tester,
      body: longList(controller),
      refresh: () {
        calls++;
        return pending.future;
      },
    );
    await tester.drag(find.byType(ListView), const Offset(0, 400));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(calls, 1);
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pump(const Duration(seconds: 1));
    final offset = controller.offset;
    expect(offset, greaterThan(0));
    expect(calls, 1);

    pending.complete();
    await tester.pumpAndSettle();
    expect(controller.offset, closeTo(offset, 0.1));
    expect(tester.takeException(), isNull);
  });
}
