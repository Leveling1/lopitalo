import 'dart:async';

import 'package:dartz/dartz.dart' show Either, Unit;
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/watch_clinical_changes.dart';
import 'package:lopitalo/features/lab/domain/entities/lab_data.dart';
import 'package:lopitalo/features/lab/domain/usecases/lab_usecases.dart';

part 'lab_event.dart';
part 'lab_state.dart';

/// État des écrans « Laboratoire ».
class LabBloc extends Bloc<LabEvent, LabState> {
  LabBloc({
    required GetLabData getLabData,
    required RequestExams requestExams,
    required ReceiveSample receiveSample,
    required RecordLabResult recordResult,
    InterpretLabInput interpret = const InterpretLabInput(),
    WatchClinicalChanges? watch,
  }) : _getLabData = getLabData,
       _requestExams = requestExams,
       _receiveSample = receiveSample,
       _recordResult = recordResult,
       _interpret = interpret,
       super(const LabState()) {
    on<LabRequested>((e, emit) {
      if (e.reset) emit(const LabState());
      return _load(emit);
    });
    on<LabFilterChanged>((e, emit) => emit(state.copyWith(filter: e.filter)));
    on<LabRequestSelected>((e, emit) {
      if (e.requestId == state.selectedId) return null;
      emit(
        state.copyWith(
          selectedId: () => e.requestId,
          values: const {},
          comment: '',
        ),
      );
      return _load(emit);
    });
    on<LabValueChanged>((e, emit) {
      final values = {...state.values, e.parameterId: e.text};
      emit(
        state.copyWith(values: values, data: _withValues(state.data, values)),
      );
    });
    on<LabCommentChanged>((e, emit) => emit(state.copyWith(comment: e.text)));
    on<LabSampleReceived>((e, emit) {
      final id = state.data?.entry?.requestId;
      if (id == null) return null;
      return _act(emit, LabAction.receive, () => _receiveSample(id));
    });
    on<LabResultSubmitted>((e, emit) {
      final entry = state.data?.entry;
      if (entry == null) return null;
      return _act(
        emit,
        LabAction.result,
        () => _recordResult(LabResultInput(entry, state.comment)),
      );
    });
    on<LabExamsOrdered>(
      (e, emit) => _act(
        emit,
        LabAction.order,
        () => _requestExams(ExamOrder(e.examTypeIds, urgent: e.urgent)),
      ),
    );
    _changes = watch
        ?.call({
          ClinicalChange.session,
          ClinicalChange.patient,
          ClinicalChange.data,
        })
        .listen((c) => add(LabRequested(reset: c == ClinicalChange.session)));
  }

  final GetLabData _getLabData;
  final RequestExams _requestExams;
  final ReceiveSample _receiveSample;
  final RecordLabResult _recordResult;
  final InterpretLabInput _interpret;
  StreamSubscription<ClinicalChange>? _changes;

  /// Remet les valeurs tapées dans les champs de la demande saisie.
  LabData? _withValues(LabData? data, Map<String, String> values) {
    final entry = data?.entry;
    if (data == null || entry == null || values.isEmpty) return data;
    return data.withEntry(
      entry.withParams([
        for (final p in entry.params)
          values.containsKey(p.id) ? _interpret(p, values[p.id]!) : p,
      ]),
    );
  }

  Future<void> _load(Emitter<LabState> emit) async {
    emit(state.copyWith(status: LoadStatus.loading));
    final result = await _getLabData(state.selectedId);
    result.fold(
      (failure) =>
          emit(state.copyWith(status: LoadStatus.failure, failure: failure)),
      (data) {
        final id = data.entry?.requestId;
        // Une autre demande est saisie : les valeurs tapées sont oubliées.
        final same = id == state.selectedId;
        final values = same ? state.values : const <String, String>{};
        emit(
          state.copyWith(
            status: LoadStatus.success,
            data: _withValues(data, values),
            selectedId: () => id,
            values: values,
            comment: same ? state.comment : '',
          ),
        );
      },
    );
  }

  Future<void> _act(
    Emitter<LabState> emit,
    LabAction action,
    Future<Either<Failure, Unit>> Function() run,
  ) async {
    if (state.actionStatus == LoadStatus.loading) return;
    emit(
      state.copyWith(
        action: action,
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
    if (action == LabAction.result) {
      emit(state.copyWith(values: const {}, comment: ''));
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
