import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/features/auth/domain/usecases/activate_account.dart';
import 'package:lopitalo/features/auth/domain/usecases/check_establishment_code.dart';
import 'package:lopitalo/features/auth/domain/usecases/check_invite_code.dart';
import 'package:lopitalo/features/auth/domain/usecases/get_access_context.dart';
import 'package:lopitalo/features/auth/domain/usecases/get_current_session.dart';
import 'package:lopitalo/features/auth/domain/usecases/get_start_point.dart';
import 'package:lopitalo/features/auth/domain/usecases/sign_in.dart';
import 'package:lopitalo/features/auth/domain/usecases/unlock_session.dart';
import 'package:lopitalo/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:lopitalo/features/auth/presentation/widgets/login_form.dart';

import '../../fake_auth_repository.dart';

class _PendingAuthRepository extends FakeAuthRepository {
  var response = Completer<Either<Failure, Session>>();
  var calls = 0;

  @override
  Future<Either<Failure, Session>> signIn(
    String id,
    String pw, {
    String? establishmentCode,
  }) {
    calls++;
    lastEstablishmentCode = establishmentCode;
    return response.future;
  }
}

void main() {
  testWidgets('connexion : chargement, échec puis nouvelle tentative', (
    tester,
  ) async {
    final repository = _PendingAuthRepository();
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
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BlocProvider.value(
          value: bloc,
          child: Scaffold(
            body: SingleChildScrollView(
              child: LoginForm(
                establishmentCode: 'TST42',
                initialIdentifier: 'TESTEUR FICTIF ALICE',
                ownerDevice: false,
                onSubmit: (id, password, code) => bloc.add(
                  AuthSignInRequested(id, password, establishmentCode: code),
                ),
                onInvite: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'MotDePasse1');
    await tester.tap(find.byType(AppButton));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byType(AppButton));
    await tester.pump();
    expect(repository.calls, 1);
    expect(repository.lastEstablishmentCode, 'TST42');

    repository.response.complete(
      const Left(CredentialsFailure('Identifiants fictifs incorrects.')),
    );
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(
      tester.widget<AppButton>(find.byType(AppButton)).onPressed,
      isNotNull,
    );

    repository.response = Completer<Either<Failure, Session>>();
    await tester.tap(find.byType(AppButton));
    await tester.pump();
    expect(repository.calls, 2);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    repository.response.complete(const Right(fakeSession));
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('le code de l’établissement ouvre la suite du formulaire ; le '
      'créateur n’en a pas besoin', (tester) async {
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
    addTearDown(bloc.close);
    String? sentCode = 'rien';
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BlocProvider.value(
          value: bloc,
          child: Scaffold(
            body: SingleChildScrollView(
              child: LoginForm(
                establishmentCode: '',
                initialIdentifier: '',
                ownerDevice: false,
                onSubmit: (_, _, code) => sentCode = code,
                onInvite: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Identifiant'), findsNothing);
    expect(find.text('Se connecter'), findsNothing);

    await tester.enterText(find.byType(TextField), 'zzzzz');
    await tester.pumpAndSettle();
    expect(find.text('Établissement inconnu.'), findsOneWidget);
    expect(find.text('Identifiant'), findsNothing);

    await tester.enterText(find.byType(TextField), 'tst42');
    await tester.pumpAndSettle();
    expect(find.text('Hôpital de Test'), findsOneWidget);
    expect(find.text('Identifiant'), findsOneWidget);

    await tester.tap(find.text('Créateur'));
    await tester.pumpAndSettle();
    expect(find.text('Adresse e-mail'), findsOneWidget);
    expect(find.text("Code de l'établissement"), findsNothing);
    await tester.tap(find.text('Se connecter'));
    expect(sentCode, isNull);

    // Le code déjà saisi est gardé au retour.
    await tester.tap(find.text('Personnel'));
    await tester.pumpAndSettle();
    expect(find.text('Hôpital de Test'), findsOneWidget);
  });
}
