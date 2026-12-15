import 'dart:async';
import 'package:dartz/dartz.dart' show Either, Right;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/database/services/clinical_reader.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/errors/exeptions.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/core/session/session_cubit.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/core/usecases/watch_clinical_changes.dart';
import 'package:lopitalo/features/auth/data/repositories/auth_session_gate.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/surfaces/qr_card.dart';
import 'package:lopitalo/features/users/data/data_sources/remote_datasource/users_remote_datasource.dart';
import 'package:lopitalo/features/users/data/repositories/users_repository_impl.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';
import 'package:lopitalo/features/users/domain/usecases/staff_usecases.dart';
import 'package:lopitalo/features/users/presentation/bloc/users_bloc.dart';
import 'package:lopitalo/features/users/presentation/screens/user_activation_screen.dart';
import 'package:lopitalo/features/users/presentation/screens/user_detail_screen.dart';

import '../../staff_test_stack.dart';

class _CurrentSession extends UseCase<Session, NoParams> {
  _CurrentSession(this.read);
  final Future<Session> Function() read;
  @override
  Future<Either<Failure, Session>> call(NoParams params) async =>
      Right(await read());
}

class _SlowRemote implements UsersRemoteDataSource {
  final started = Completer<void>();
  final response = Completer<void>();
  bool offline = true;
  int publications = 0;

  @override
  Future<void> publishInvitation(
    String code,
    DateTime expiresAt,
    Map<String, Object?> snapshot,
  ) async {
    publications++;
    if (!started.isCompleted) started.complete();
    await response.future;
    if (offline) {
      throw ConnectionExeption(message: 'Invitation non publiée. Hors ligne.');
    }
  }

  @override
  Future<void> revokeInvitation(String id) async {}
}

void main() {
  late StaffTestStack stack;
  late UsersBloc bloc;
  late _SlowRemote remote;
  late SessionCubit session;

  setUp(() async {
    stack = await StaffTestStack.create();
    final data = await stack.users.readStaff(null);
    final issued = await stack.users.createAccount(
      NewStaff(
        lastName: 'Fictif',
        firstName: 'Élodie',
        phone: '+243000000001',
        roleId: data.roleIds[1],
        unitIds: {data.serviceIds.first},
      ),
    );
    remote = _SlowRemote();
    final clinical = ClinicalContext();
    final repository = UsersRepositoryImpl(stack.users, remote);
    bloc = UsersBloc(
      getStaffData: GetStaffData(repository, stack.current),
      createAccount: CreateStaffAccount(repository, stack.current),
      issueCode: IssueActivationCode(repository, stack.current),
      setSuspended: SetAccountSuspended(repository, stack.current),
      publishInvitation: PublishStaffInvitation(repository, stack.current),
      watch: WatchClinicalChanges(clinical),
    );
    session = SessionCubit(
      AuthSessionGate(
        stack.auth,
        clinical,
        ClinicalReader(stack.t.manager, clinical, stack.current),
      ),
      refresh: _CurrentSession(stack.auth.currentSession),
    );
    final opened = bloc.stream.firstWhere(
      (s) => s.status == LoadStatus.success,
    );
    session.open(await stack.auth.currentSession());
    await opened;
    bloc.add(UsersMemberSelected(issued.accountId));
    await bloc.stream.firstWhere((s) => s.status == LoadStatus.success);
  });

  tearDown(() async {
    if (!remote.response.isCompleted) remote.response.complete();
    await session.close();
    await bloc.close();
    await stack.dispose();
  });

  testWidgets(
    'code absent : explication et retour au personnel sans historique',
    (tester) async {
      final router = GoRouter(
        initialLocation: AppRoutes.userActivation,
        routes: [
          GoRoute(
            path: AppRoutes.users,
            builder: (_, _) => const Scaffold(body: Text('Personnel fictif')),
          ),
          GoRoute(
            path: AppRoutes.userActivation,
            builder: (_, _) => const UserActivationScreen(),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        BlocProvider.value(
          value: bloc,
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Ce code n’est plus disponible.'),
        findsOneWidget,
      );
      await tester.tap(find.bySemanticsLabel('Retour'));
      await tester.pumpAndSettle();
      expect(find.text('Personnel fictif'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final size in [
    const Size(402, 874),
    const Size(834, 1194),
    const Size(1440, 900),
  ]) {
    testWidgets(
      'QR immédiat, réseau lent puis réessai sans renavigation : $size',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final router = GoRouter(
          routes: [
            GoRoute(path: '/', builder: (_, _) => const UserDetailScreen()),
            GoRoute(
              path: AppRoutes.userActivation,
              builder: (_, _) => const UserActivationScreen(),
            ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          BlocProvider.value(
            value: bloc,
            child: MaterialApp.router(
              theme: AppTheme.light,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text("Créer un nouveau code d'activation"),
          200,
        );
        await tester.tap(find.text("Créer un nouveau code d'activation"));
        await tester.pump();
        await tester.runAsync(
          () => remote.started.future.timeout(const Duration(seconds: 3)),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(UserActivationScreen), findsOneWidget);
        expect(
          find.text('Publication de l’invitation en cours…'),
          findsOneWidget,
        );
        final code = bloc.state.issued!.code;
        expect(
          tester.widget<QrCard>(find.byType(QrCard)).data,
          bloc.state.issued!.qrPayload,
        );
        expect(remote.response.isCompleted, isFalse);
        expect(remote.publications, 1);
        expect(tester.takeException(), isNull);
        final qrPosition = tester.getTopLeft(find.byType(QrCard));
        final validityPosition = tester.getTopLeft(
          find.text(bloc.state.issued!.validity),
        );

        await tester.runAsync(() async {
          final failed = bloc.stream.firstWhere(
            (s) => s.publicationStatus == LoadStatus.failure,
          );
          remote.response.complete();
          await failed;
        });
        await tester.pumpAndSettle();
        expect(
          find.text('Invitation non publiée. Hors ligne.'),
          findsOneWidget,
        );
        expect(find.byType(QrImageView), findsOneWidget);
        expect(tester.getTopLeft(find.byType(QrCard)), qrPosition);
        expect(
          tester.getTopLeft(find.text(bloc.state.issued!.validity)),
          validityPosition,
          reason:
              'La publication ne doit pas déplacer les informations du code.',
        );
        remote.offline = false;
        await tester.ensureVisible(find.text('Publier l’invitation en ligne'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Publier l’invitation en ligne'));
        await tester.runAsync(
          () => bloc.stream
              .firstWhere((s) => s.publicationStatus == LoadStatus.success)
              .timeout(const Duration(seconds: 3)),
        );
        await tester.pumpAndSettle();
        expect(bloc.state.issued!.code, code);
        expect(bloc.state.action, UsersAction.code);
        expect(remote.publications, 2);
        expect(find.byType(QrImageView), findsOneWidget);
        tester
            .state<ScrollableState>(
              find
                  .descendant(
                    of: find.byType(UserActivationScreen),
                    matching: find.byType(Scrollable),
                  )
                  .first,
            )
            .position
            .jumpTo(0);
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(find.byType(QrCard)), qrPosition);
        expect(
          tester.getTopLeft(find.text(bloc.state.issued!.validity)),
          validityPosition,
          reason: 'La réussite ne doit pas déplacer les informations du code.',
        );
        await tester.runAsync(session.refreshSession);
        await tester.pumpAndSettle();
        expect(
          bloc.state.issued?.code,
          code,
          reason: 'Le rafraîchissement des droits ne doit pas effacer le QR.',
        );
        expect(find.byType(QrImageView), findsOneWidget);
        await tester.tap(find.bySemanticsLabel('Retour'));
        await tester.pumpAndSettle();
        expect(find.byType(UserDetailScreen), findsOneWidget);
        expect(find.byType(UserActivationScreen), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
