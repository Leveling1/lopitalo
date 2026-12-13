import '../../domain/usecases/resolve_sync_conflict.dart';
import '../../domain/entities/sync_conflict.dart';
import 'dart:async';
import 'package:lopitalo/core/security/invitation_qr.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/usecases/watch_clinical_changes.dart';
import 'package:lopitalo/features/sync/domain/usecases/run_local_sync.dart';
import 'package:lopitalo/features/sync/domain/repositories/local_sync_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/sync/domain/entities/sync_data.dart';
import 'package:lopitalo/features/sync/domain/usecases/get_sync_data.dart';

part 'sync_event.dart';
part 'sync_state.dart';

/// État des écrans « Synchronisation ».
class SyncBloc extends Bloc<SyncEvent, SyncState> {
  SyncBloc(
    this._getSyncData, {
    this.runLocal,
    this.resolveConflict,
    this.watchActivity,
    WatchClinicalChanges? watch,
  }) : super(const SyncState()) {
    on<SyncRequested>(_onRequested);
    on<SyncScanOpened>((event, emit) async {
      emit(
        state.copyWith(
          complete: false,
          enrolled: false,
          message: '',
          clearInvitation: true,
        ),
      );
      await runLocal?.call(const LocalSyncParams(LocalSyncAction.resetScan));
    });
    on<LocalSyncRequested>(_onLocal);
    on<ConflictVersionSelected>((event, emit) {
      if (event.index >= 0 &&
          event.index < (state.data?.versions.length ?? 0)) {
        emit(state.copyWith(selectedVersion: event.index));
      }
    });
    on<SyncConflictResolved>(_onResolve);
    _watch = watch
        ?.call({ClinicalChange.session, ClinicalChange.data})
        .listen((_) => add(const SyncRequested()));
  }

  final GetSyncData _getSyncData;
  final RunLocalSync? runLocal;
  final ResolveSyncConflict? resolveConflict;
  final WatchSyncActivity? watchActivity;
  StreamSubscription<void>? _activity;
  Timer? _refreshTimer;
  bool _localStarted = false;
  bool _closing = false;
  int _localRun = 0;

  Future<void> _onResolve(
    SyncConflictResolved event,
    Emitter<SyncState> emit,
  ) async {
    final conflict = state.data?.conflicts.firstOrNull;
    if (state.busy || conflict == null || resolveConflict == null) return;
    emit(state.copyWith(busy: true, message: ''));
    final result = await resolveConflict!(
      ResolveSyncConflictParams(conflict, state.selectedVersion),
    );
    result.fold((f) => emit(state.copyWith(busy: false, message: f.message)), (
      _,
    ) {
      emit(
        state.copyWith(
          busy: false,
          message: 'Choix enregistré et signé.',
          selectedVersion: 0,
        ),
      );
    });
    add(const SyncRequested());
  }

  Future<void> _observe() async {
    if (_closing || _activity != null || watchActivity == null) return;
    final result = await watchActivity!(NoParams());
    if (_closing) return;
    result.fold((_) {}, (stream) {
      _activity = stream.listen(
        (_) {
          _refreshTimer?.cancel();
          _refreshTimer = Timer(const Duration(milliseconds: 100), () {
            if (!isClosed && !_closing) add(const SyncRequested());
          });
        },
        onError: (Object _) {
          if (!isClosed && !_closing) add(const SyncRequested());
        },
      );
    });
  }

  StreamSubscription<ClinicalChange>? _watch;
  Timer? _qrTimer;

  Future<void> _onLocal(
    LocalSyncRequested event,
    Emitter<SyncState> emit,
  ) async {
    if (event.action == LocalSyncAction.importQr) {
      final code = InvitationQr.code(event.value ?? '');
      if (code != null) {
        emit(
          state.copyWith(
            invitationCode: code,
            complete: true,
            enrolled: false,
            busy: false,
          ),
        );
        return;
      }
    }
    final runner = runLocal;
    if ((state.busy && event.action != LocalSyncAction.stop) ||
        runner == null) {
      return;
    }
    if (event.action == LocalSyncAction.nextQr) {
      if (state.codes.isNotEmpty) {
        emit(state.copyWith(qrIndex: (state.qrIndex + 1) % state.codes.length));
      }
      return;
    }
    final run = ++_localRun;
    emit(
      state.copyWith(busy: true, message: '', complete: false, enrolled: false),
    );
    final result = await runner(
      LocalSyncParams(event.action, value: event.value),
    );
    if (run != _localRun) return;
    result.fold(
      (failure) => emit(
        state.copyWith(busy: false, message: failure.message, complete: false),
      ),
      (value) => emit(
        state.copyWith(
          busy: false,
          accounts: value.accounts,
          codes: value.codes.isEmpty ? null : value.codes,
          qrIndex: value.codes.isEmpty ? null : 0,
          message: value.message,
          complete: value.complete,
          enrolled: value.enrolled,
        ),
      ),
    );
    if (event.action == LocalSyncAction.exportQr ||
        event.action == LocalSyncAction.enroll) {
      _qrTimer?.cancel();
      if (state.codes.length > 1) {
        _qrTimer = Timer.periodic(
          const Duration(seconds: 2),
          (_) => add(const LocalSyncRequested(LocalSyncAction.nextQr)),
        );
      }
    }
    if ((event.action == LocalSyncAction.importQr ||
            event.action == LocalSyncAction.exchange) &&
        state.complete) {
      add(const SyncRequested());
    }
  }

  @override
  Future<void> close() async {
    _closing = true;
    _qrTimer?.cancel();
    _refreshTimer?.cancel();
    await _activity?.cancel();
    await _watch?.cancel();
    await runLocal?.call(const LocalSyncParams(LocalSyncAction.stop));
    return super.close();
  }

  Future<void> _onRequested(
    SyncRequested event,
    Emitter<SyncState> emit,
  ) async {
    if (_closing || state.status == LoadStatus.loading) return;
    emit(state.copyWith(status: LoadStatus.loading));
    final result = await _getSyncData(NoParams());
    if (_closing) return;
    if (!_localStarted && result.isRight()) {
      final local = await runLocal?.call(
        const LocalSyncParams(LocalSyncAction.start),
      );
      if (_closing) return;
      local?.fold(
        (failure) => emit(state.copyWith(message: failure.message)),
        (_) => _localStarted = true,
      );
    }
    if (result.isRight()) {
      await _observe();
    } else {
      await _activity?.cancel();
      _activity = null;
      _localStarted = false;
      await runLocal?.call(const LocalSyncParams(LocalSyncAction.stop));
    }
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: LoadStatus.failure,
          failure: failure,
          clearData: true,
        ),
      ),
      (data) => emit(
        state.copyWith(
          status: LoadStatus.success,
          data: data,
          selectedVersion:
              state.data?.conflicts.firstOrNull == data.conflicts.firstOrNull
              ? state.selectedVersion
              : 0,
        ),
      ),
    );
  }
}
