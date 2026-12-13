import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/features/home/domain/entities/home_overview.dart';
import 'package:lopitalo/features/home/presentation/widgets/direction_home_view.dart';

import '../../../../support/session_fixture.dart';

const overview = HomeOverview(
  todos: [],
  serviceFigures: [],
  tasksDeadline: '',
  tasks: [],
  labReminder: '',
  urgentQueue: [],
  pendingQueue: [],
  inProgressCount: 0,
  directionFigures: [
    HomeFigure('0', 'patients'),
    HomeFigure('2', 'lits libres'),
    HomeFigure('0', 'alertes'),
  ],
  occupancy: [ServiceOccupancy('Service fictif', 0, 2, unitId: 'unit-test')],
  todayFigures: [HomeFigure('0', 'Admissions'), HomeFigure('0', 'Sorties')],
  kpis: [],
  flow: DailyFlow(days: [], admissions: [], discharges: [], summary: ''),
  openAlerts: [],
);

void main() {
  for (final (label, destination) in [
    ('patients', '${AppRoutes.patients}?scope=hospital'),
    ('lits libres', '${AppRoutes.services}?filter=free'),
    ('alertes', '${AppRoutes.alerts}?scope=hospital'),
    ('Service fictif', '${AppRoutes.ward}?unit=unit-test'),
    ('Admissions', '${AppRoutes.patients}?scope=hospital&period=admissions'),
    ('Sorties', '${AppRoutes.archives}?scope=hospital&period=discharges'),
  ]) {
    testWidgets('$label ouvre la destination filtrée même à zéro', (
      tester,
    ) async {
      final router = GoRouter(
        initialLocation: AppRoutes.home,
        routes: [
          GoRoute(
            path: AppRoutes.home,
            builder: (_, _) =>
                const Scaffold(body: DirectionHomeView(data: overview)),
          ),
          for (final path in [
            AppRoutes.patients,
            AppRoutes.services,
            AppRoutes.alerts,
            AppRoutes.ward,
            AppRoutes.archives,
          ])
            GoRoute(
              path: path,
              builder: (_, state) => Scaffold(body: Text(state.uri.toString())),
            ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        withSession(
          MaterialApp.router(theme: AppTheme.light, routerConfig: router),
          permissions: TestRights.direction,
        ),
      );
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(find.text(destination), findsOneWidget);
    });
  }
}
