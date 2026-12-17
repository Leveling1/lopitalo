import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/features/auth/domain/entities/access_context.dart';
import 'package:lopitalo/features/auth/domain/usecases/activate_account.dart';
import 'package:lopitalo/features/auth/domain/usecases/check_establishment_code.dart';
import 'package:lopitalo/features/auth/domain/usecases/check_invite_code.dart';
import 'package:lopitalo/features/auth/domain/usecases/get_access_context.dart';
import 'package:lopitalo/features/auth/domain/usecases/get_current_session.dart';
import 'package:lopitalo/features/auth/domain/usecases/get_start_point.dart';
import 'package:lopitalo/features/auth/domain/usecases/sign_in.dart';
import 'package:lopitalo/features/auth/domain/usecases/unlock_session.dart';
import 'package:lopitalo/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:lopitalo/features/auth/presentation/screens/auth_screen.dart';

import '../../fake_auth_repository.dart';

void main() {
  setUpAll(() async {
    final loader = FontLoader('Atkinson Hyperlegible Next')
      ..addFont(
        rootBundle.load('assets/fonts/AtkinsonHyperlegibleNext-Variable.ttf'),
      );
    await loader.load();
  });
  for (final size in [
    const Size(390, 844),
    const Size(834, 1194),
    const Size(1440, 1000),
  ]) {
    testWidgets('relit le compte après activation et préremplit sur $size', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      final repository = FakeAuthRepository()
        ..context = const Right(
          AccessContext(
            establishment: null,
            lastUser: null,
            lastIdentifier: '',
            passwordRules: [],
          ),
        );
      final bloc = AuthBloc(
        getAccessContext: GetAccessContext(repository),
        getStartPoint: GetStartPoint(repository),
        getCurrentSession: GetCurrentSession(repository),
        signIn: SignIn(repository),
        checkEstablishment: CheckEstablishmentCode(repository),
        checkInvite: CheckInviteCode(repository),
        activate: ActivateAccount(repository),
        unlock: UnlockSession(repository),
      );
      addTearDown(bloc.close);
      bloc.add(const AuthRequested());
      await bloc.stream.firstWhere((state) => state.data != null);
      // L'activation installe le compte après la lecture initiale de l'accès.
      repository.context = const Right(fakeContext);
      await tester.pumpWidget(
        BlocProvider.value(
          value: bloc,
          child: MaterialApp(theme: AppTheme.light, home: const AuthScreen()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(fakeContext.establishment!.name), findsOneWidget);
      final identifier = tester.widget<TextField>(find.byType(TextField).at(1));
      expect(identifier.controller!.text, fakeContext.lastIdentifier);
      expect(tester.takeException(), isNull);
    });

    for (final action in {
      'Inscrire mon établissement': AppRoutes.register,
      "Utiliser mon code d'invitation": AppRoutes.join,
    }.entries) {
      testWidgets('${action.key} ouvre ${action.value} sur $size', (
        tester,
      ) async {
        tester.view.reset();
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.reset);
        final repository = FakeAuthRepository();
        final bloc = AuthBloc(
          getAccessContext: GetAccessContext(repository),
          getStartPoint: GetStartPoint(repository),
          getCurrentSession: GetCurrentSession(repository),
          signIn: SignIn(repository),
          checkEstablishment: CheckEstablishmentCode(repository),
          checkInvite: CheckInviteCode(repository),
          activate: ActivateAccount(repository),
          unlock: UnlockSession(repository),
        );
        await tester.runAsync(() async {
          bloc.add(const AuthRequested());
          await Future<void>.delayed(Duration.zero);
        });
        addTearDown(bloc.close);
        final router = GoRouter(
          initialLocation: AppRoutes.auth,
          routes: [
            GoRoute(
              path: AppRoutes.auth,
              builder: (_, _) => const AuthScreen(),
            ),
            GoRoute(
              path: action.value,
              builder: (_, _) => const Scaffold(body: Text('Destination')),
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
        await tester.pump(const Duration(seconds: 1));
        final link = find.text(action.key);
        await tester.ensureVisible(link);
        await tester.pump(const Duration(seconds: 1));
        await tester.tap(link);
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('Destination'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
