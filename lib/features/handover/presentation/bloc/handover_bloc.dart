import 'dart:async';

import 'package:dartz/dartz.dart' show Either, Unit;
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/core/usecases/watch_clinical_changes.dart';
import 'package:lopitalo/features/handover/domain/entities/handover_data.dart';
import 'package:lopitalo/features/handover/domain/usecases/handover_usecases.dart';

part 'handover_event.dart';
part 'handover_state.dart';

/// État des écrans « Transmissions ».
class HandoverBloc extends Bloc<HandoverEvent, HandoverState> {
  HandoverBloc({
    required GetHandoverData getHandoverData,
    required AddHandover addHandover,
    required SetTaskDone setTaskDone,
    required OpenTaskPatient openTask,
    WatchClinicalChanges? watch,
  }) : _getHandoverData = getHandoverData,
       _addHandover = addHandover,
       _setTaskDone = setTaskDone,
       _openTask = openTask,
       super(const HandoverState()) {
    on<HandoverRequested>((e, emit) {
      if (e.reset) emit(const HandoverState());
      return _load(emit);
    });
    on<HandoverTabChanged>(
      (e, emit) => emit(state.copyWith(showDone: e.showDone)),
    );
    on<HandoverAdded>((e, emit) => _act(emit, () => _addHandover(e.entry)));
    on<HandoverTaskToggled>(
      (e, emit) => _act(emit, () => _setTaskDone((e.task.id, !e.task.done))),
    );
    on<HandoverTaskOpened>((e, emit) async {
      await _openTask(e.task);
    });
    _changes = watch
        ?.call({
          ClinicalChange.session,
          ClinicalChange.unit,
          ClinicalChange.patient,
          ClinicalChange.data,
        })
        .listen(
          (c) => add(HandoverRequested(reset: c == ClinicalChange.session)),
        );
  }

  final GetHandoverData _getHandoverData;
  final AddHandover _addHandover;
  final SetTaskDone _setTaskDone;
  final OpenTaskPatient _openTask;
  StreamSubscription<ClinicalChange>? _changes;

  Future<void> _load(Emitter<HandoverState> emit) async {
    emit(state.copyWith(status: LoadStatus.loading));
    final result = await _getHandoverData(NoParams());
    result.fold(
      (failure) =>
          emit(state.copyWith(status: LoadStatus.failure, failure: failure)),
      (data) => emit(state.copyWith(status: LoadStatus.success, data: data)),
    );
  }

  Future<void> _act(
    Emitter<HandoverState> emit,
    Future<Either<Failure, Unit>> Function() run,
  ) async {
    if (state.actionStatus == LoadStatus.loading) return;
    emit(
      state.copyWith(
        actionStatus: LoadStatus.loading,
        actionFailure: () => null,
      ),
    );
    final result = await run();
    final failure = result.fold((f) => f, (_) => null);
    if (failure != null) {
      emit(
        state.copyWith(
          actionStatus: LoadStatus.failure,
          actionFailure: () => failure,
        ),
      );
      return;
    }
    await _load(emit);
    emit(state.copyWith(actionStatus: LoadStatus.success));
  }

  @override
  Future<void> close() async {
    await _changes?.cancel();
    return super.close();
  }
}
