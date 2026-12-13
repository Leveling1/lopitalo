import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/navigation/app_navigation.dart';
import 'package:lopitalo/core/routes/app_routes.dart';

import '../../support/session_fixture.dart';

void main() {
  for (final (role, rights, whole, tabs) in [
    (
      'administrateur',
      TestRights.admin,
      true,
      ['Accueil', 'Services', 'Personnel', 'Patients'],
    ),
    (
      'direction',
      TestRights.direction,
      true,
      ['Accueil', 'Services', 'Personnel', 'Patients'],
    ),
    ('médecin', TestRights.doctor, false, ['Accueil', 'Services', 'Patients']),
    ('infirmier', TestRights.nurse, false, ['Accueil', 'Services', 'Patients']),
    ('laborantin', TestRights.lab, false, ['Accueil', 'Laboratoire']),
  ]) {
    test('onglets selon les droits : $role', () {
      final nav = AppNavigation.of(
        fakeSession(rights, wholeEstablishment: whole),
      );
      for (final items in [nav.phone, nav.tablet]) {
        expect(items.map((d) => d.label), tabs);
      }
      expect(
        nav.desktop.expand((g) => g.items).any((d) => d.id == AppRoutes.alerts),
        isFalse,
      );
    });
  }

  test('ordinateur : un infirmier ne voit ni Personnel ni Historique', () {
    final nav = AppNavigation.of(
      fakeSession(TestRights.nurse, wholeEstablishment: false),
    );
    final labels = nav.desktop.expand((g) => g.items).map((d) => d.label);
    expect(labels, contains('Transmissions'));
    expect(labels, contains('Paramètres'));
    expect(labels, isNot(contains('Personnel')));
    expect(labels, isNot(contains('Historique')));
  });

  test('ordinateur : un laborantin ne voit pas les soins', () {
    final nav = AppNavigation.of(
      fakeSession(TestRights.lab, wholeEstablishment: false),
    );
    final labels = nav.desktop.expand((g) => g.items).map((d) => d.label);
    expect(labels, containsAll(['Accueil', 'Laboratoire', 'Paramètres']));
    expect(labels, isNot(contains('Patients')));
    expect(labels, isNot(contains('Services')));
  });

  test('plan et actions des lits restent dans l’onglet Services', () {
    expect(AppNavigation.selectedFor(AppRoutes.services), AppRoutes.services);
    expect(AppNavigation.selectedFor(AppRoutes.ward), AppRoutes.services);
    expect(AppNavigation.selectedFor(AppRoutes.changeBed), AppRoutes.services);
    expect(AppNavigation.selectedFor(AppRoutes.rooms), AppRoutes.services);
    expect(AppNavigation.selectedFor(AppRoutes.patients), AppRoutes.patients);
  });
}
