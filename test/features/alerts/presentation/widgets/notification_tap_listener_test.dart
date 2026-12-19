import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/core/session/session_cubit.dart';
import 'package:lopitalo/features/alerts/domain/entities/notification_target.dart';
import 'package:lopitalo/features/alerts/domain/repositories/notification_taps_repository.dart';
import 'package:lopitalo/features/alerts/domain/usecases/notification_taps.dart';
import 'package:lopitalo/features/alerts/presentation/bloc/notification_taps_cubit.dart';
import 'package:lopitalo/features/alerts/presentation/widgets/notification_tap_listener.dart';

import '../../../../support/session_fixture.dart' show FakeSessionGate;

class _Repository implements NotificationTapsRepository {
  final taps = StreamController<NotificationTarget>();
  final opened = <NotificationTarget>[];
  bool accessible = true;

  @override
  Stream<NotificationTarget> watch() => taps.stream;

  @override
  Future<Either<Failure, bool>> open(NotificationTarget target) async {
    opened.add(target);
    return Right(accessible);
  }
}

const _session = Session(
  workspace: WorkspaceKind.care,
  initials: 'TP',
  fullName: 'Testeur Paul',
  roleLabel: 'Rôle fictif',
  serviceName: 'Service fictif',
  establishmentName: 'Établissement fictif',
);
const _patient = NotificationTarget.patient(
  accountId: 'compte',
  patientId: 'patient',
  admissionId: 'sejour',
);

void main() {
  late _Repository repository;
  late NotificationTapsCubit taps;
  late SessionCubit session;
  late GoRouter router;

  Future<void> start(WidgetTester tester, {String at = '/'}) async {
    repository = _Repository();
    taps = NotificationTapsCubit(
      WatchNotificationTaps(repository),
      OpenNotificationTarget(
        repository,
        CurrentAccountHolder()
          ..value = const CurrentAccount(
            accountId: 'compte',
            establishmentId: 'etablissement',
            permissions: {Permissions.patientRead},
            wholeEstablishment: true,
            unitIds: {},
          ),
      ),
    );
    session = SessionCubit(FakeSessionGate());
    router = GoRouter(
      initialLocation: at,
      routes: [
        for (final path in [
          AppRoutes.splash,
          AppRoutes.auth,
          AppRoutes.home,
          AppRoutes.patients,
          AppRoutes.patientFile,
          AppRoutes.vitalsNew,
        ])
          GoRoute(path: path, builder: (_, _) => Text('écran $path')),
      ],
    );
    addTearDown(taps.close);
    addTearDown(session.close);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: taps),
          BlocProvider.value(value: session),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          builder: (_, child) =>
              NotificationTapListener(router: router, child: child!),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  String path() => router.state.uri.path;

  testWidgets('application fermée : attend la session, puis la fiche', (
    tester,
  ) async {
    await start(tester);
    repository.taps.add(_patient);
    await tester.pumpAndSettle();
    expect(path(), AppRoutes.splash);
    expect(repository.opened, isEmpty);

    // Comme le lancement : session ouverte puis accueil, dans la foulée.
    session.open(_session);
    router.go(AppRoutes.home);
    await tester.pumpAndSettle();
    expect(path(), AppRoutes.patientFile);
    expect(repository.opened, [_patient]);

    router.pop();
    await tester.pumpAndSettle();
    expect(path(), AppRoutes.home);
    expect(repository.opened, hasLength(1));
  });

  testWidgets('session fermée : la connexion passe avant', (tester) async {
    await start(tester, at: AppRoutes.auth);
    repository.taps.add(_patient);
    await tester.pumpAndSettle();
    expect(path(), AppRoutes.auth);
    session.open(_session);
    router.go(AppRoutes.home);
    await tester.pumpAndSettle();
    expect(path(), AppRoutes.patientFile);
  });

  testWidgets('saisie en cours : fermée, le retour mène à l’accueil', (
    tester,
  ) async {
    await start(tester, at: AppRoutes.home);
    session.open(_session);
    router.push(AppRoutes.vitalsNew);
    await tester.pumpAndSettle();
    repository.taps.add(_patient);
    await tester.pumpAndSettle();
    expect(path(), AppRoutes.patientFile);
    router.pop();
    await tester.pumpAndSettle();
    expect(path(), AppRoutes.home);
    expect(router.canPop(), isFalse);
  });

  testWidgets('deux appuis de suite : chacun ouvre sa fiche', (tester) async {
    await start(tester, at: AppRoutes.home);
    session.open(_session);
    await tester.pumpAndSettle();
    const other = NotificationTarget.patient(
      accountId: 'compte',
      patientId: 'autre',
    );
    repository.taps.add(_patient);
    await tester.pumpAndSettle();
    repository.taps.add(other);
    await tester.pumpAndSettle();
    expect(path(), AppRoutes.patientFile);
    expect(repository.opened, [_patient, other]);
    router.pop();
    await tester.pumpAndSettle();
    expect(path(), AppRoutes.home);
  });

  testWidgets('sorties du jour : liste des patients', (tester) async {
    await start(tester, at: AppRoutes.home);
    session.open(_session);
    repository.taps.add(const NotificationTarget.patients(accountId: 'compte'));
    await tester.pumpAndSettle();
    expect(path(), AppRoutes.patients);
  });

  testWidgets('dossier inaccessible : reste sur l’accueil', (tester) async {
    await start(tester, at: AppRoutes.home);
    session.open(_session);
    repository.accessible = false;
    repository.taps.add(_patient);
    await tester.pumpAndSettle();
    expect(path(), AppRoutes.home);
    expect(taps.state, const NotificationTapsState());
  });
}
