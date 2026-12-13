import 'dart:async';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/usecases/watch_clinical_changes.dart';
import 'package:lopitalo/features/audit/domain/entities/audit_filter.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/features/audit/domain/entities/audit_data.dart'
    hide AuditEvent;
import 'package:lopitalo/features/audit/domain/usecases/get_audit_data.dart';

part 'audit_event.dart';
part 'audit_state.dart';

/// État des écrans « Historique ».
class AuditBloc extends Bloc<AuditEvent, AuditState> {
  AuditBloc({
    required this._getAuditLog,
    required this._getRecordAccesses,
    WatchClinicalChanges? watch,
  }) : super(const AuditState()) {
    on<AuditRequested>(_onRequested);
    on<AuditFilterChanged>((event, emit) async {
      emit(
        AuditState(
          filter: event.filter.copyWith(clearType: event.accesses),
          accesses: event.accesses,
        ),
      );
      await _load(emit);
    });
    _changes = watch
        ?.call(ClinicalChange.values.toSet())
        .listen(
          (change) => add(AuditRequested(reset: change != ClinicalChange.data)),
        );
  }
  final GetAuditLog _getAuditLog;
  final GetRecordAccesses _getRecordAccesses;
  StreamSubscription<ClinicalChange>? _changes;
  int _generation = 0;

  Future<void> _onRequested(
    AuditRequested event,
    Emitter<AuditState> emit,
  ) async {
    if (event.reset) emit(const AuditState());
    await _load(emit);
  }

  Future<void> _load(Emitter<AuditState> emit) async {
    final generation = ++_generation;
    emit(state.copyWith(status: LoadStatus.loading));
    var result = state.accesses
        ? await _getRecordAccesses(state.filter)
        : await _getAuditLog(state.filter);
    if (generation != _generation || emit.isDone) return;
    // Un compte peut lire les consultations sans lire les modifications.
    if (!state.accesses &&
        result.fold((f) => f is PermissionFailure, (_) => false)) {
      final accesses = await _getRecordAccesses(state.filter);
      if (generation != _generation || emit.isDone) return;
      if (accesses.isRight()) {
        emit(
          AuditState(
            filter: state.filter,
            accesses: true,
            status: LoadStatus.loading,
          ),
        );
        result = accesses;
      }
    }
    result.fold(
      (failure) => emit(
        AuditState(
          status: LoadStatus.failure,
          failure: failure,
          filter: state.filter,
          accesses: state.accesses,
        ),
      ),
      (data) => emit(state.copyWith(status: LoadStatus.success, data: data)),
    );
  }

  @override
  Future<void> close() async {
    ++_generation;
    await _changes?.cancel();
    return super.close();
  }
}
