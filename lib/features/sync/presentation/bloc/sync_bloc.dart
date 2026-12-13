import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/usecases/watch_clinical_changes.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import '../../domain/entities/sync_data.dart';
import '../../domain/usecases/get_sync_data.dart';
import '../../domain/usecases/run_local_sync.dart';
import '../../domain/repositories/local_sync_repository.dart';
part 'sync_event.dart';
part 'sync_state.dart';

class SyncBloc extends Bloc<SyncEvent, SyncState> {
  SyncBloc(this._getSyncData, {this.runLocal, WatchClinicalChanges? watch})
    : super(const SyncState()) {
    on<SyncRequested>(_onRequested);
    on<LocalSyncRequested>(_onLocal);
    on<SyncScanOpened>((event, emit) async {
      emit(state.copyWith(complete: false, enrolled: false, message: ''));
      await runLocal?.call(const LocalSyncParams(LocalSyncAction.resetScan));
    });
    _watch = watch
        ?.call({ClinicalChange.session, ClinicalChange.data})
        .listen((_) => add(const SyncRequested()));
  }
  final GetSyncData _getSyncData;
  final RunLocalSync? runLocal;
  StreamSubscription<ClinicalChange>? _watch;
  Timer? _qrTimer;
  Future<void> _onLocal(
    LocalSyncRequested event,
    Emitter<SyncState> emit,
  ) async {
    final runner = runLocal;
    if (state.busy || runner == null) return;
    if (event.action == LocalSyncAction.nextQr) {
      if (state.codes.isNotEmpty) {
        emit(state.copyWith(qrIndex: (state.qrIndex + 1) % state.codes.length));
      }
      return;
    }
    emit(
      state.copyWith(busy: true, message: '', complete: false, enrolled: false),
    );
    final result = await runner(
      LocalSyncParams(event.action, value: event.value),
    );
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
    if (event.action == LocalSyncAction.importQr && state.complete) {
      add(const SyncRequested());
    }
  }

  @override
  Future<void> close() async {
    _qrTimer?.cancel();
    await _watch?.cancel();
    await runLocal?.call(const LocalSyncParams(LocalSyncAction.stop));
    return super.close();
  }

  Future<void> _onRequested(
    SyncRequested event,
    Emitter<SyncState> emit,
  ) async {
    if (state.status == LoadStatus.loading) return;
    emit(state.copyWith(status: LoadStatus.loading));
    final result = await _getSyncData(NoParams());
    await runLocal?.call(
      LocalSyncParams(
        result.isRight() ? LocalSyncAction.start : LocalSyncAction.stop,
      ),
    );
    result.fold(
      (failure) =>
          emit(state.copyWith(status: LoadStatus.failure, failure: failure)),
      (data) => emit(state.copyWith(status: LoadStatus.success, data: data)),
    );
  }
}
