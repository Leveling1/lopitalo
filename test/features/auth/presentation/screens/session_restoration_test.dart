import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/session/session_cubit.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/features/auth/domain/entities/start_point.dart';
import 'package:lopitalo/features/auth/domain/usecases/activate_account.dart';
import 'package:lopitalo/features/auth/domain/usecases/check_establishment_code.dart';
import 'package:lopitalo/features/auth/domain/usecases/check_invite_code.dart';
import 'package:lopitalo/features/auth/domain/usecases/get_access_context.dart';
import 'package:lopitalo/features/auth/domain/usecases/get_current_session.dart';
import 'package:lopitalo/features/auth/domain/usecases/get_start_point.dart';
import 'package:lopitalo/features/auth/domain/usecases/sign_in.dart';
import 'package:lopitalo/features/auth/domain/usecases/unlock_session.dart';
import 'package:lopitalo/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:lopitalo/features/auth/presentation/widgets/start_gate.dart';

import '../../../../support/session_fixture.dart' show FakeSessionGate;
import '../../fake_auth_repository.dart';

class _Repository extends FakeAuthRepository {
  bool fails = true;

  @override
  Future<Either<Failure, StartPoint>> getStartPoint() async =>
      fails ? const Left(StorageFailure()) : const Right(StartPoint.home);
}

void main() {
  testWidgets(
    'une lecture échouée propose un réessai puis restaure la session',
    (tester) async {
      final repository = _Repository();
      final auth = AuthBloc(
        getAccessContext: GetAccessContext(repository),
        getStartPoint: GetStartPoint(repository),
        getCurrentSession: GetCurrentSession(repository),
        signIn: SignIn(repository),
        checkEstablishment: CheckEstablishmentCode(repository),
        checkInvite: CheckInviteCode(repository),
        activate: ActivateAccount(repository),
        unlock: UnlockSession(repository),
      )..add(const AuthStartRequested());
      final session = SessionCubit(FakeSessionGate());
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const StartGate()),
          GoRoute(
            path: AppRoutes.home,
            builder: (_, _) => const Text('Accueil restauré'),
          ),
        ],
      );
      addTearDown(auth.close);
      addTearDown(session.close);
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider.value(value: auth),
            BlocProvider.value(value: session),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
            builder: (_, child) => MediaQuery(
              data: const MediaQueryData(disableAnimations: true),
              child: child!,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Réessayer'), findsOneWidget);
      expect(router.routeInformationProvider.value.uri.path, '/');
      repository.fails = false;
      await tester.tap(find.text('Réessayer'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Accueil restauré'), findsOneWidget);
      expect(session.state, fakeSession);
    },
  );
}
