import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/navigation/app_navigation.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/session/session.dart';

void main() {
  for (final workspace in WorkspaceKind.values) {
    test('quatre onglets dans l’ordre pour ${workspace.name}', () {
      final nav = AppNavigation.of(
        Session(
          workspace: workspace,
          initials: 'TF',
          fullName: 'Test Fictif',
          roleLabel: 'Rôle de test',
          serviceName: 'Service de test',
          establishmentName: 'Établissement fictif',
          alertCount: 4,
        ),
      );
      for (final items in [nav.phone, nav.tablet]) {
        expect(items.map((d) => d.label), [
          'Accueil',
          'Services',
          'Personnel',
          'Patients',
        ]);
        expect(items.map((d) => d.id), [
          AppRoutes.home,
          AppRoutes.services,
          AppRoutes.users,
          AppRoutes.patients,
        ]);
      }
      expect(
        nav.desktop.expand((g) => g.items).any((d) => d.id == AppRoutes.alerts),
        isFalse,
      );
    });
  }
  test('plan et actions des lits restent dans l’onglet Services', () {
    expect(AppNavigation.selectedFor(AppRoutes.services), AppRoutes.services);
    expect(AppNavigation.selectedFor(AppRoutes.ward), AppRoutes.services);
    expect(AppNavigation.selectedFor(AppRoutes.changeBed), AppRoutes.services);
    expect(AppNavigation.selectedFor(AppRoutes.rooms), AppRoutes.services);
    expect(AppNavigation.selectedFor(AppRoutes.patients), AppRoutes.patients);
  });
}
