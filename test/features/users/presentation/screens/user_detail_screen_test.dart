import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/forms/app_chip.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';
import 'package:lopitalo/features/users/domain/usecases/staff_usecases.dart';
import 'package:lopitalo/features/users/presentation/bloc/users_bloc.dart';
import 'package:lopitalo/features/users/presentation/screens/user_detail_screen.dart';
import 'package:lopitalo/features/users/presentation/screens/user_edit_screen.dart';
import 'package:lopitalo/features/users/presentation/screens/user_new_screen.dart';
import 'package:lopitalo/features/users/presentation/widgets/staff_account_actions.dart';

import '../../staff_test_stack.dart';

void main() {
  late StaffTestStack stack;
  late UsersBloc bloc;
  late String accountId;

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
      updateAssignment: UpdateStaffAssignment(repository, stack.current),
    );
    bloc.add(const UsersRequested());
    final loaded = await bloc.stream.firstWhere(
      (state) => state.visibleStaff.length == 2,
    );
    accountId = loaded.visibleStaff
        .firstWhere((m) => m.name.contains('Fictif'))
        .id;
    bloc.add(UsersMemberSelected(accountId));
    await bloc.stream.firstWhere((s) => s.data?.pending.id == accountId);
  });
  tearDown(() async {
    await bloc.close();
    await stack.dispose();
  });

  testWidgets('trois points masqués ; la feuille des actions fonctionne', (
    tester,
  ) async {
    final router = GoRouter(
      routes: [GoRoute(path: '/', builder: (_, _) => const UserDetailScreen())],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      BlocProvider.value(
        value: bloc,
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(StaffAccountSheet), findsNothing);

    expect(find.bySemanticsLabel('Plus'), findsNothing);

    final member = bloc.state.data!.pending;
    StaffAccountSheet.show(
      tester.element(find.byType(UserDetailScreen)),
      member,
    );
    await tester.pumpAndSettle();
    final sheet = find.byType(StaffAccountSheet);
    expect(sheet, findsOneWidget);
    expect(
      find.descendant(of: sheet, matching: find.text('Suspendre le compte')),
      findsOneWidget,
    );

    await tester.tap(
      find.descendant(of: sheet, matching: find.text('Suspendre le compte')),
    );
    await tester.pumpAndSettle();
    expect(find.byType(StaffAccountSheet), findsNothing);
    // Confirmation d'abord : « Annuler » ne suspend rien.
    expect(find.byType(SuspendAccountSheet), findsOneWidget);
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(find.byType(SuspendAccountSheet), findsNothing);
    expect(bloc.state.data!.pending.isDisabled, isFalse);
  });

  testWidgets('suspendre depuis la page demande une confirmation', (
    tester,
  ) async {
    final router = GoRouter(
      routes: [GoRoute(path: '/', builder: (_, _) => const UserDetailScreen())],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      BlocProvider.value(
        value: bloc,
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Suspendre le compte'), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Suspendre le compte'));
    await tester.pumpAndSettle();
    expect(find.byType(SuspendAccountSheet), findsOneWidget);
    expect(bloc.state.data!.pending.isDisabled, isFalse);
    await tester.tap(find.text('Suspendre'));
    await tester.pumpAndSettle();
    expect(find.byType(SuspendAccountSheet), findsNothing);
    await tester.runAsync(
      () => bloc.stream.firstWhere((s) => s.data?.pending.isDisabled ?? false),
    );
  });

  testWidgets('« Changer le rôle ou les services » ouvre le compte prérempli', (
    tester,
  ) async {
    final member = bloc.state.data!.pending;
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const UserDetailScreen()),
        GoRoute(
          path: AppRoutes.userNew,
          builder: (_, _) => const UserNewScreen(),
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
    expect(find.text(member.line), findsWidgets);
    await tester.tap(find.text('Changer le rôle ou les services'));
    await tester.pumpAndSettle();
    expect(find.byType(UserEditScreen), findsOneWidget);
    expect(find.text('Nouveau compte'), findsNothing);
    final roleChip = tester.widget<AppChip>(
      find.widgetWithText(AppChip, member.roleNames.single),
    );
    expect(roleChip.selected, isTrue);
    final serviceChip = tester.widget<AppChip>(
      find.widgetWithText(AppChip, member.serviceNames.single),
    );
    expect(serviceChip.selected, isTrue);

    final data = bloc.state.data!;
    final other = data.roles.firstWhere((r) => r != member.roleNames.single);
    await tester.tap(find.widgetWithText(AppChip, other));
    await tester.pump();
    await tester.tap(find.text('Enregistrer les changements'));
    await tester.runAsync(
      () => bloc.stream.firstWhere(
        (s) => s.data?.pending.roleNames.contains(other) ?? false,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(UserEditScreen), findsNothing);
    expect(find.byType(UserDetailScreen), findsOneWidget);
  });
}
