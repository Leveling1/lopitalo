import 'dart:async';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/usecases/watch_clinical_changes.dart';
import 'package:dartz/dartz.dart' show Either, Unit;
import 'package:lopitalo/core/bloc/debounce.dart';
import 'package:lopitalo/features/users/domain/usecases/filter_staff.dart';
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
    WatchClinicalChanges? watch,
    PublishStaffInvitation? publishInvitation,
    UpdateStaffAssignment? updateAssignment,
  }) : _getStaffData = getStaffData,
       _createAccount = createAccount,
       _issueCode = issueCode,
       _setSuspended = setSuspended,
       _publishInvitation = publishInvitation,
       super(const UsersState()) {
    on<UsersInvitationPublished>(_onPublishInvitation);
    on<UsersAssignmentUpdated>((e, emit) async {
      final member = state.data?.selected;
      if (member == null || updateAssignment == null) return;
      await _act(
        emit,
        UsersAction.assignment,
        () => updateAssignment(
          StaffAssignment(
            accountId: member.id,
            roleId: e.roleId,
            unitIds: e.unitIds,
          ),
        ),
      );
    });
    on<UsersSearchChanged>((e, emit) async {
      emit(state.copyWith(query: e.query));
      await _filter(emit);
    }, transformer: debounce());
    on<UsersFiltersChanged>((e, emit) async {
      emit(
        state.copyWith(staffStatus: e.status, role: e.role, service: e.service),
      );
      await _filter(emit);
    });
    on<UsersRequested>((e, emit) {
      if (e.reset) emit(const UsersState());
      return _load(emit);
    }, transformer: (events, mapper) => events.asyncExpand(mapper));
    on<UsersMemberSelected>((e, emit) => _load(emit, selectedId: e.accountId));
    on<UsersAccountCreated>(
      (e, emit) => _issue(
        emit,
        () => _createAccount(e.staff),
        action: UsersAction.create,
      ),
    );
    on<UsersCodeIssued>(_onCodeIssued);
    on<UsersSuspensionToggled>(_onSuspension);
    _changes = watch
        ?.call({ClinicalChange.session, ClinicalChange.data})
        .listen(
          (change) =>
              add(UsersRequested(reset: change == ClinicalChange.session)),
        );
  }

  StreamSubscription<ClinicalChange>? _changes;

  @override
  Future<void> close() async {
    await _changes?.cancel();
    return super.close();
  }

  final GetStaffData _getStaffData;
  final CreateStaffAccount _createAccount;
  final IssueActivationCode _issueCode;
  final SetAccountSuspended _setSuspended;
  final PublishStaffInvitation? _publishInvitation;

  Future<void> _onPublishInvitation(
    UsersInvitationPublished event,
    Emitter<UsersState> emit,
  ) async {
    final issued = state.issued;
    final publish = _publishInvitation;
    if (issued == null ||
        publish == null ||
        state.publicationStatus == LoadStatus.loading) {
      return;
    }
    emit(
      state.copyWith(
        publicationStatus: LoadStatus.loading,
        publicationFailure: () => null,
      ),
    );
    final result = await publish(issued);
    // Une réponse tardive ne remplace pas un nouveau code ou une autre session.
    if (state.issued != issued) return;
    result.fold(
      (failure) => emit(
        state.copyWith(
          publicationStatus: LoadStatus.failure,
          publicationFailure: () => failure,
        ),
      ),
      (published) => emit(
        state.copyWith(
          issued: published,
          publicationStatus: published.published
              ? LoadStatus.success
              : LoadStatus.failure,
        ),
      ),
    );
  }

  Future<void> _load(Emitter<UsersState> emit, {String? selectedId}) async {
    final id = selectedId ?? state.selectedId;
    emit(state.copyWith(status: LoadStatus.loading, selectedId: id));
    final result = await _getStaffData(id);
    await result.fold<Future<void>>(
      (failure) async =>
          emit(state.copyWith(status: LoadStatus.failure, failure: failure)),
      (data) async {
        emit(state.copyWith(status: LoadStatus.success, data: data));
        await _filter(emit);
      },
    );
  }

  final FilterStaff _filterStaff = FilterStaff();

  Future<void> _filter(Emitter<UsersState> emit) async {
    final data = state.data;
    if (data == null) return;
    final result = await _filterStaff(
      FilterStaffParams(
        staff: data.staff,
        query: state.query,
        status: state.staffStatus,
        role: state.role,
        service: state.service,
      ),
    );
    result.fold(
      (failure) => emit(state.copyWith(failure: failure)),
      (members) => emit(state.copyWith(visibleStaff: members)),
    );
  }

  Future<void> _onCodeIssued(
    UsersCodeIssued event,
    Emitter<UsersState> emit,
  ) async {
    final member = state.data?.selected;
    if (member == null) return;
    await _issue(emit, () => _issueCode(member.id), action: UsersAction.code);
  }

  Future<void> _issue(
    Emitter<UsersState> emit,
    Future<Either<Failure, IssuedCode>> Function() run, {
    required UsersAction action,
  }) async {
    if (state.actionStatus == LoadStatus.loading) return;
    emit(
      state.copyWith(
        actionStatus: LoadStatus.loading,
        action: action,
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
            publicationStatus: LoadStatus.initial,
            publicationFailure: () => null,
          ),
        );
        if (_publishInvitation != null) {
          add(const UsersInvitationPublished());
        }
        await _load(emit);
      },
    );
  }

  Future<void> _onSuspension(
    UsersSuspensionToggled event,
    Emitter<UsersState> emit,
  ) async {
    final member = state.data?.selected;
    if (member == null) return;
    await _act(
      emit,
      UsersAction.suspension,
      () => _setSuspended(
        SuspensionParams(member.id, suspended: !member.isDisabled),
      ),
    );
  }

  /// Action sans code à montrer : suspension, rôle et services.
  Future<void> _act(
    Emitter<UsersState> emit,
    UsersAction action,
    Future<Either<Failure, Unit>> Function() run,
  ) async {
    if (state.actionStatus == LoadStatus.loading) return;
    emit(
      state.copyWith(
        actionStatus: LoadStatus.loading,
        action: action,
        actionFailure: () => null,
      ),
    );
    final result = await run();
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
