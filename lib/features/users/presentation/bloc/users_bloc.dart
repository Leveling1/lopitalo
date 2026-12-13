import 'package:dartz/dartz.dart' show Either;
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';
import 'package:lopitalo/features/users/domain/usecases/staff_usecases.dart';

part 'users_event.dart';
part 'users_state.dart';

/// État des écrans « Personnel ».
class UsersBloc extends Bloc<UsersEvent, UsersState> {
  UsersBloc({
    required GetStaffData getStaffData,
    required CreateStaffAccount createAccount,
    required IssueActivationCode issueCode,
    required SetAccountSuspended setSuspended,
  }) : _getStaffData = getStaffData,
       _createAccount = createAccount,
       _issueCode = issueCode,
       _setSuspended = setSuspended,
       super(const UsersState()) {
    on<UsersRequested>((e, emit) => _load(emit));
    on<UsersMemberSelected>((e, emit) => _load(emit, selectedId: e.accountId));
    on<UsersAccountCreated>(
      (e, emit) => _issue(emit, () => _createAccount(e.staff)),
    );
    on<UsersCodeIssued>(_onCodeIssued);
    on<UsersSuspensionToggled>(_onSuspension);
  }

  final GetStaffData _getStaffData;
  final CreateStaffAccount _createAccount;
  final IssueActivationCode _issueCode;
  final SetAccountSuspended _setSuspended;

  Future<void> _load(Emitter<UsersState> emit, {String? selectedId}) async {
    final id = selectedId ?? state.selectedId;
    emit(state.copyWith(status: LoadStatus.loading, selectedId: id));
    final result = await _getStaffData(id);
    result.fold(
      (failure) =>
          emit(state.copyWith(status: LoadStatus.failure, failure: failure)),
      (data) => emit(state.copyWith(status: LoadStatus.success, data: data)),
    );
  }

  Future<void> _onCodeIssued(
    UsersCodeIssued event,
    Emitter<UsersState> emit,
  ) async {
    final member = state.data?.selected;
    if (member == null) return;
    await _issue(emit, () => _issueCode(member.id));
  }

  Future<void> _issue(
    Emitter<UsersState> emit,
    Future<Either<Failure, IssuedCode>> Function() run,
  ) async {
    if (state.actionStatus == LoadStatus.loading) return;
    emit(
      state.copyWith(
        actionStatus: LoadStatus.loading,
        actionFailure: () => null,
      ),
    );
    final result = await run();
    await result.fold(
      (failure) async => emit(
        state.copyWith(
          actionStatus: LoadStatus.failure,
          actionFailure: () => failure,
        ),
      ),
      (issued) async {
        emit(
          state.copyWith(
            actionStatus: LoadStatus.success,
            issued: issued,
            selectedId: issued.accountId,
          ),
        );
        await _load(emit);
      },
    );
  }

  Future<void> _onSuspension(
    UsersSuspensionToggled event,
    Emitter<UsersState> emit,
  ) async {
    final member = state.data?.selected;
    if (member == null || state.actionStatus == LoadStatus.loading) return;
    emit(
      state.copyWith(
        actionStatus: LoadStatus.loading,
        actionFailure: () => null,
      ),
    );
    final result = await _setSuspended(
      SuspensionParams(member.id, suspended: !member.isDisabled),
    );
    result.fold(
      (failure) => emit(
        state.copyWith(
          actionStatus: LoadStatus.failure,
          actionFailure: () => failure,
        ),
      ),
      (_) => emit(state.copyWith(actionStatus: LoadStatus.success)),
    );
    await _load(emit);
  }
}
