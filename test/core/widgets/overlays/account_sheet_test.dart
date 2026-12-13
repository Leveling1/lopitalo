import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/core/session/session_cubit.dart';
import 'package:lopitalo/core/session/session_gate.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/overlays/account_sheet.dart';
import 'package:lopitalo/features/auth/presentation/screens/join_screen.dart';

class _Gate implements SessionGate {
  @override
  Future<void> opened() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _session = Session(
  workspace: WorkspaceKind.care,
  initials: 'TF',
  fullName: 'Test Fictif',
  roleLabel: 'Rôle fictif',
  serviceName: 'Service fictif',
  establishmentName: 'Établissement fictif',
);

void main() {
  for (final size in [
    const Size(390, 844),
    const Size(834, 1194),
    const Size(1440, 1000),
  ]) {
    for (final systemBack in [false, true]) {
      testWidgets(
        'changer d’établissement puis retour '
        '${systemBack ? 'système' : 'flèche'} préserve la page et la session sur $size',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = size;
          addTearDown(tester.view.reset);
          final session = SessionCubit(_Gate())..open(_session);
          addTearDown(session.close);
          final router = GoRouter(
            initialLocation: AppRoutes.home,
            routes: [
              ShellRoute(
                builder: (_, _, child) => child,
                routes: [
                  GoRoute(
                    path: AppRoutes.home,
                    builder: (_, _) => const _PreviousPage(),
                  ),
                ],
              ),
              GoRoute(
                path: AppRoutes.join,
                builder: (_, _) => const JoinScreen(),
              ),
            ],
          );
          addTearDown(router.dispose);
          await tester.pumpWidget(
            BlocProvider.value(
              value: session,
              child: MaterialApp.router(
                theme: AppTheme.light,
                routerConfig: router,
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextField), 'État conservé');
          await tester.tap(find.text('Compte'));
          await tester.pumpAndSettle();
          expect(find.text('Service affiché'), findsNothing);
          expect(find.text('Service fictif'), findsNothing);
          await tester.tap(find.text("Changer d'établissement"));
          await tester.pumpAndSettle();

          expect(find.text('Rejoindre mon établissement'), findsOneWidget);
          expect(router.canPop(), isTrue);
          expect(session.state, same(_session));
          if (systemBack) {
            await tester.binding.handlePopRoute();
          } else {
            await tester.tap(find.bySemanticsLabel('Retour'));
          }
          await tester.pumpAndSettle();

          expect(find.text('État conservé'), findsOneWidget);
          expect(find.byType(AccountSheet), findsNothing);
          expect(
            router.routeInformationProvider.value.uri.path,
            AppRoutes.home,
          );
          expect(session.state, same(_session));
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}

class _PreviousPage extends StatelessWidget {
  const _PreviousPage();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        const TextField(),
        TextButton(
          onPressed: () => AccountSheet.show(context),
          child: const Text('Compte'),
        ),
      ],
    ),
  );
}
