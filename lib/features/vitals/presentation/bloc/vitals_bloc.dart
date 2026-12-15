import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/usecases/watch_clinical_changes.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/vitals/domain/entities/vitals_data.dart';
import 'package:lopitalo/features/vitals/domain/usecases/vitals_usecases.dart';

part 'vitals_event.dart';
part 'vitals_state.dart';

/// État des écrans « Signes vitaux ».
class VitalsBloc extends Bloc<VitalsEvent, VitalsState> {
  VitalsBloc({
    required GetVitalsData getVitalsData,
    required RecordVitals record,
    InterpretVitalInput interpret = const InterpretVitalInput(),
    WatchClinicalChanges? watch,
  }) : _getVitalsData = getVitalsData,
       _record = record,
       _interpret = interpret,
       super(const VitalsState()) {
    on<VitalsRequested>((e, emit) {
      if (e.reset) emit(const VitalsState());
      return _load(emit);
    });
    on<VitalsEditStarted>((e, emit) {
      if (state.submitStatus == LoadStatus.loading) return;
      emit(
        state.copyWith(
          editing: () => e.entry,
          editInputs: e.entry == null
              ? []
              : [for (final f in e.entry!.inputs) _interpret(f, f.value)],
          entries: {
            for (final f in e.entry?.inputs ?? <VitalInputField>[])
              f.code: f.value,
          },
          pain: () => e.entry?.pain,
          submitStatus: LoadStatus.initial,
          submitFailure: () => null,
        ),
      );
    });
    on<VitalInputChanged>(_onInput);
    on<VitalPressureChanged>((event, emit) {
      final field =
          (state.editing == null ? state.data?.inputs : state.editInputs)
              ?.where((f) => f.code == event.code && f.pair)
              .firstOrNull;
      if (field == null) return;
      final changed = _interpret.pressure(
        field,
        event.text,
        systolic: event.systolic,
      );
      _onInput(VitalInputChanged(event.code, changed.value), emit);
    });
    on<VitalPainChanged>(_onPain);
    on<VitalsSubmitted>(_onSubmitted);
    _changes = watch
        ?.call({
          ClinicalChange.session,
          ClinicalChange.patient,
          ClinicalChange.data,
        })
        .listen((c) => add(VitalsRequested(reset: c != ClinicalChange.data)));
  }

  StreamSubscription<ClinicalChange>? _changes;

  @override
  Future<void> close() async {
    await _changes?.cancel();
    return super.close();
  }

  final GetVitalsData _getVitalsData;
  final RecordVitals _record;
  final InterpretVitalInput _interpret;

  Future<void> _load(Emitter<VitalsState> emit) async {
    emit(state.copyWith(status: LoadStatus.loading));
    final result = await _getVitalsData(NoParams());
    result.fold(
      (failure) =>
          emit(state.copyWith(status: LoadStatus.failure, failure: failure)),
      (data) => emit(
        state.copyWith(
          status: LoadStatus.success,
          data: data,
          entries: state.editing == null ? const {} : state.entries,
          pain: () => state.editing == null ? null : state.pain,
        ),
      ),
    );
  }

  void _onInput(VitalInputChanged event, Emitter<VitalsState> emit) {
    final data = state.data;
    if (data == null) return;
    final inputs = [
      for (final f in state.editing == null ? data.inputs : state.editInputs)
        f.code == event.code ? _interpret(f, event.text) : f,
    ];
    emit(
      state.copyWith(
        data: state.editing == null ? data.withInputs(inputs, data.pain) : data,
        editInputs: state.editing == null ? state.editInputs : inputs,
        entries: {...state.entries, event.code: event.text},
      ),
    );
  }

  void _onPain(VitalPainChanged event, Emitter<VitalsState> emit) =>
      emit(state.copyWith(pain: () => event.pain));

  Future<void> _onSubmitted(
    VitalsSubmitted event,
    Emitter<VitalsState> emit,
  ) async {
    final data = state.data;
    if (data == null || state.submitStatus == LoadStatus.loading) return;
    emit(
      state.copyWith(
        submitStatus: LoadStatus.loading,
        submitFailure: () => null,
      ),
    );
    final result = await _record((
      VitalsEntry(
        values: state.entries,
        pain: state.pain,
        readingId: state.editing?.id,
      ),
      state.editing == null ? data.inputs : state.editInputs,
    ));
    final failure = result.fold((f) => f, (_) => null);
    if (failure != null) {
      emit(
        state.copyWith(
          submitStatus: LoadStatus.failure,
          submitFailure: () => failure,
        ),
      );
      return;
    }
    emit(state.copyWith(editing: () => null, editInputs: const []));
    await _load(emit);
    emit(state.copyWith(submitStatus: LoadStatus.success));
  }
}
