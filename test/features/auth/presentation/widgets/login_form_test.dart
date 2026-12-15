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
  Future<Either<Failure, Session>> signIn(String id, String pw) {
    calls++;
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
                establishmentName: 'Établissement fictif',
                initialIdentifier: 'TST-atesteur',
                onSubmit: (id, password) =>
                    bloc.add(AuthSignInRequested(id, password)),
                onChangeEstablishment: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField).last, 'MotDePasse1');
    await tester.tap(find.byType(AppButton));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byType(AppButton));
    await tester.pump();
    expect(repository.calls, 1);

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
}
