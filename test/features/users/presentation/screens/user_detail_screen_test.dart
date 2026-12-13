import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';
import 'package:lopitalo/features/users/domain/usecases/staff_usecases.dart';
import 'package:lopitalo/features/users/presentation/bloc/users_bloc.dart';
import 'package:lopitalo/features/users/presentation/screens/user_detail_screen.dart';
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
    await tester.runAsync(
      () => bloc.stream.firstWhere((s) => s.data?.pending.isDisabled ?? false),
    );
  });
}
