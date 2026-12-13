import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';
import 'package:lopitalo/features/users/domain/usecases/staff_usecases.dart';
import 'package:lopitalo/features/users/presentation/bloc/users_bloc.dart';

import '../../staff_test_stack.dart';

void main() {
  late StaffTestStack s;
  late UsersBloc bloc;

  setUp(() async {
    s = await StaffTestStack.create();
    final r = s.repository;
    bloc = UsersBloc(
      getStaffData: GetStaffData(r, s.current),
      createAccount: CreateStaffAccount(r, s.current),
      issueCode: IssueActivationCode(r, s.current),
      setSuspended: SetAccountSuspended(r, s.current),
    );
  });
  tearDown(() async {
    await bloc.close();
    await s.dispose();
  });

  Future<UsersState> next(bool Function(UsersState) test) =>
      bloc.stream.firstWhere(test);

  test('charge le personnel', () async {
    bloc.add(const UsersRequested());
    final state = await next((x) => x.status == LoadStatus.success);
    expect(state.data!.staff, hasLength(1));
  });

  test('crée un compte : code montré et fiche affichée', () async {
    bloc.add(const UsersRequested());
    final loaded = await next((x) => x.status == LoadStatus.success);
    final data = loaded.data!;
    bloc.add(
      UsersAccountCreated(
        NewStaff(
          lastName: 'Nouveau',
          firstName: 'Bob',
          phone: null,
          roleId: data.roleIds[1],
          unitIds: {data.serviceIds.first},
        ),
      ),
    );
    final created = await next(
      (x) => x.issued != null && x.data!.staff.length == 2,
    );
    expect(created.issued!.code, hasLength(6));
    expect(created.data!.selected.id, created.issued!.accountId);
  });

  test('refuse de suspendre son propre compte', () async {
    bloc.add(const UsersRequested());
    await next((x) => x.status == LoadStatus.success);
    bloc.add(const UsersSuspensionToggled());
    final state = await next((x) => x.actionStatus == LoadStatus.failure);
    expect(state.actionFailure!.message, contains('propre compte'));
  });
}
