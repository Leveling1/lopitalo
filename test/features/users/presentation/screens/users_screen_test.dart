import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart';
import 'package:lopitalo/core/widgets/forms/app_chip.dart';
import 'package:lopitalo/core/session/session_cubit.dart';
import 'package:lopitalo/core/session/session_gate.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_icon_button.dart';
import 'package:lopitalo/core/widgets/navigation/desktop_top_bar.dart';
import 'package:lopitalo/core/widgets/overlays/app_sheet.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';
import 'package:lopitalo/features/users/domain/usecases/staff_usecases.dart';
import 'package:lopitalo/features/users/presentation/bloc/users_bloc.dart';
import 'package:lopitalo/features/users/presentation/screens/users_screen.dart';
import 'package:lopitalo/features/users/presentation/screens/user_search_screen.dart';

import '../../staff_test_stack.dart';

class _Gate implements SessionGate {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(() async {
    final loader = FontLoader('Atkinson Hyperlegible Next')
      ..addFont(
        rootBundle.load('assets/fonts/AtkinsonHyperlegibleNext-Variable.ttf'),
      );
    await loader.load();
  });
  late StaffTestStack stack;
  late UsersBloc bloc;
  late SessionCubit session;

  setUp(() async {
    stack = await StaffTestStack.create();
    final data = await stack.users.readStaff(null);
    await stack.users.createAccount(
      NewStaff(
        lastName: 'Fictif',
        firstName: 'Élodie',
        phone: null,
        roleId: data.roleIds[1],
        unitIds: {data.serviceIds.first},
      ),
    );
    final repository = stack.repository;
    bloc = UsersBloc(
      getStaffData: GetStaffData(repository, stack.current),
      createAccount: CreateStaffAccount(repository, stack.current),
      issueCode: IssueActivationCode(repository, stack.current),
      setSuspended: SetAccountSuspended(repository, stack.current),
    );
    session = SessionCubit(_Gate());
    bloc.add(const UsersRequested());
    await bloc.stream.firstWhere((state) => state.visibleStaff.length == 2);
  });
  tearDown(() async {
    await bloc.close();
    await session.close();
    await stack.dispose();
    debugDefaultTargetPlatformOverride = null;
  });

  for (final width in [390.0, 900.0, 1800.0]) {
    testWidgets('personnel : recherche et filtres à la largeur $width', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 1000);
      addTearDown(tester.view.reset);
      final router = GoRouter(
        routes: [GoRoute(path: '/', builder: (_, _) => const UsersScreen())],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider.value(value: bloc),
            BlocProvider.value(value: session),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text(bloc.state.data!.filters[1]));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pumpAndSettle();
      expect(bloc.state.visibleStaff.single.isPending, isTrue);
      await tester.tap(
        find.byWidgetPredicate((w) => w is AppChip && w.label == 'Rôle'),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pumpAndSettle();
      final role = bloc.state.data!.roles[1];
      await tester.tap(
        find.descendant(of: find.byType(AppSheet), matching: find.text(role)),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pumpAndSettle();
      expect(bloc.state.role, role);
      expect(bloc.state.visibleStaff, hasLength(1));
      await tester.tap(
        find.byWidgetPredicate((w) => w is AppChip && w.label == 'Service'),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pumpAndSettle();
      final service = bloc.state.data!.services.first;
      await tester.tap(
        find.descendant(
          of: find.byType(AppSheet),
          matching: find.text(service),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pumpAndSettle();
      expect(bloc.state.service, service);

      final search = find.byWidgetPredicate(
        (widget) => widget is AppIconButton && widget.label == 'Rechercher',
      );
      if (search.evaluate().isNotEmpty) {
        await tester.tap(search);
      } else {
        await tester.tap(
          find.descendant(
            of: find.byType(DesktopTopBar),
            matching: find.text('Rechercher une personne'),
          ),
        );
      }
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pumpAndSettle();
      expect(find.byType(UserSearchScreen), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'introuvable');
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 350)),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Aucune personne ne correspond à votre recherche.'),
        findsOneWidget,
      );
      await tester.enterText(find.byType(TextField), 'elodie');
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 350)),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Fictif Élodie'), findsOneWidget);
      expect(tester.takeException(), isNull);
      debugDefaultTargetPlatformOverride = null;
    });
  }
}
