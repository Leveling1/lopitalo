import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';
import 'package:lopitalo/features/users/domain/usecases/staff_usecases.dart';
import 'package:lopitalo/features/users/presentation/bloc/users_bloc.dart';

import '../../staff_test_stack.dart';

class _Publication extends PublishStaffInvitation {
  _Publication(super.repository, super.current);

  final requests = <(IssuedCode, Completer<Either<Failure, IssuedCode>>)>[];

  @override
  Future<Either<Failure, IssuedCode>> call(IssuedCode issued) {
    final response = Completer<Either<Failure, IssuedCode>>();
    requests.add((issued, response));
    return response.future;
  }
}

void main() {
  late StaffTestStack stack;
  late UsersBloc bloc;
  late _Publication publication;

  setUp(() async {
    stack = await StaffTestStack.create();
    final repository = stack.repository;
    publication = _Publication(repository, stack.current);
    bloc = UsersBloc(
      getStaffData: GetStaffData(repository, stack.current),
      createAccount: CreateStaffAccount(repository, stack.current),
      issueCode: IssueActivationCode(repository, stack.current),
      setSuspended: SetAccountSuspended(repository, stack.current),
      publishInvitation: publication,
    );
    bloc.add(const UsersRequested());
    await bloc.stream.firstWhere((s) => s.status == LoadStatus.success);
  });

  tearDown(() async {
    for (final (issued, response) in publication.requests) {
      if (!response.isCompleted) response.complete(Right(issued));
    }
    await bloc.close();
    await stack.dispose();
  });

  Future<UsersState> create() async {
    final data = bloc.state.data!;
    bloc.add(
      UsersAccountCreated(
        NewStaff(
          lastName: 'Fictif',
          firstName: 'Invitation',
          phone: null,
          roleId: data.roleIds[1],
          unitIds: {data.serviceIds.first},
        ),
      ),
    );
    return bloc.stream.firstWhere(
      (s) =>
          s.publicationStatus == LoadStatus.loading &&
          s.data!.staff.length == 2,
    );
  }

  test('code disponible pendant la publication, sans double appel', () async {
    final created = await create();
    expect(created.actionStatus, LoadStatus.success);
    expect(created.action, UsersAction.create);
    expect(created.issued, isNotNull);
    bloc.add(const UsersInvitationPublished());
    await Future<void>.delayed(Duration.zero);
    expect(publication.requests, hasLength(1));
    final (issued, response) = publication.requests.single;
    final published = bloc.stream.firstWhere(
      (s) => s.publicationStatus == LoadStatus.success,
    );
    response.complete(Right(issued.withPublication(published: true)));
    expect((await published).issued!.code, issued.code);
    expect(bloc.state.action, UsersAction.create);
  });

  test(
    'échec de publication distinct de la création, puis réessai du même code',
    () async {
      await create();
      final (issued, response) = publication.requests.single;
      final failed = bloc.stream.firstWhere(
        (s) => s.publicationStatus == LoadStatus.failure,
      );
      response.complete(Left(ConnectionFailure(message: 'Hors ligne.')));
      final state = await failed;
      expect(state.actionStatus, LoadStatus.success);
      expect(state.actionFailure, isNull);
      expect(state.publicationFailure?.message, 'Hors ligne.');
      expect(state.issued, issued);
      final retry = bloc.stream.firstWhere(
        (s) => s.publicationStatus == LoadStatus.loading,
      );
      bloc.add(const UsersInvitationPublished());
      await retry;
      expect(publication.requests.last.$1.code, issued.code);
      final published = bloc.stream.firstWhere(
        (s) => s.publicationStatus == LoadStatus.success,
      );
      publication.requests.last.$2.complete(
        Right(issued.withPublication(published: true)),
      );
      expect((await published).publicationFailure, isNull);
    },
  );

  test('la réponse d’un ancien code ne remplace pas le nouveau', () async {
    await create();
    final (old, oldResponse) = publication.requests.single;
    final renewed = bloc.stream.firstWhere(
      (s) =>
          s.issued?.code != old.code &&
          s.publicationStatus == LoadStatus.loading,
    );
    bloc.add(const UsersCodeIssued());
    final state = await renewed;
    oldResponse.complete(Right(old.withPublication(published: true)));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.issued, state.issued);
    expect(bloc.state.publicationStatus, LoadStatus.loading);
  });
}
