import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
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
import 'package:lopitalo/features/auth/presentation/screens/invite_code_screen.dart';
import '../../fake_auth_repository.dart';

class _Repository extends FakeAuthRepository {
  _Repository() {
    context = const Right(
      AccessContext(
        establishment: null,
        lastUser: null,
        lastIdentifier: '',
        passwordRules: [],
      ),
    );
  }
  @override
  Future<Either<Failure, InvitedAccount>> checkInvite(String code) async =>
      const Right(
        InvitedAccount(
          initials: 'FI',
          fullName: 'Fictif Invitation',
          roleLabel: 'Rôle fictif',
          serviceName: 'Service fictif',
          identifier: 'FICTIF-invite',
          inviteCode: 'FICT12',
          establishment: EstablishmentRef(
            name: 'Établissement distant fictif',
            place: 'Ville fictive',
          ),
        ),
      );
}

void main() {
  testWidgets('le code refusé propose la connexion avec le mot de passe', (
    tester,
  ) async {
    final repo = FakeAuthRepository();
    final bloc = AuthBloc(
      getAccessContext: GetAccessContext(repo),
      getStartPoint: GetStartPoint(repo),
      getCurrentSession: GetCurrentSession(repo),
      signIn: SignIn(repo),
      checkEstablishment: CheckEstablishmentCode(repo),
      checkInvite: CheckInviteCode(repo),
      activate: ActivateAccount(repo),
      unlock: UnlockSession(repo),
    );
    addTearDown(bloc.close);
    final router = GoRouter(
      initialLocation: AppRoutes.invite,
      routes: [
        GoRoute(
          path: AppRoutes.invite,
          builder: (_, _) => const InviteCodeScreen(initialCode: 'FICT12'),
        ),
        GoRoute(
          path: AppRoutes.auth,
          builder: (_, _) =>
              const Scaffold(body: Text('Connexion par mot de passe')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      BlocProvider.value(
        value: bloc,
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Code incorrect.'), findsOneWidget);
    expect(find.textContaining('Ce code sert une seule fois'), findsOneWidget);
    expect(
      find.textContaining('le code de votre établissement'),
      findsOneWidget,
    );
    await tester.tap(find.text('Se connecter'));
    await tester.pumpAndSettle();
    expect(find.text('Connexion par mot de passe'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final size in [
    const Size(390, 844),
    const Size(834, 1194),
    const Size(1440, 1000),
  ]) {
    testWidgets(
      'le QR préremplit, affiche l’établissement et invalide une saisie modifiée sur $size',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.reset);
        final repo = _Repository();
        final bloc = AuthBloc(
          getAccessContext: GetAccessContext(repo),
          getStartPoint: GetStartPoint(repo),
          getCurrentSession: GetCurrentSession(repo),
          signIn: SignIn(repo),
          checkEstablishment: CheckEstablishmentCode(repo),
          checkInvite: CheckInviteCode(repo),
          activate: ActivateAccount(repo),
          unlock: UnlockSession(repo),
        );
        addTearDown(bloc.close);
        await tester.pumpWidget(
          BlocProvider.value(
            value: bloc,
            child: MaterialApp(
              theme: AppTheme.light,
              home: const InviteCodeScreen(initialCode: 'FICT12'),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Établissement distant fictif'), findsOneWidget);
        expect(find.text('Fictif Invitation'), findsOneWidget);
        AppButton confirm() => tester.widget<AppButton>(
          find.byWidgetPredicate(
            (w) => w is AppButton && w.label == "C'est bien moi",
          ),
        );
        expect(confirm().onPressed, isNotNull);
        await tester.enterText(find.byType(TextField), 'FICT1');
        await tester.pumpAndSettle();
        expect(confirm().onPressed, isNull);
        expect(find.text('Fictif Invitation'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
