import 'package:dartz/dartz.dart' show Either;
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'dart:async';

import 'package:lopitalo/core/bloc/debounce.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/usecases/watch_clinical_changes.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';
import 'package:lopitalo/features/patients/domain/usecases/patient_usecases.dart';
import 'package:lopitalo/features/patients/domain/usecases/search_patients.dart';

part 'patients_event.dart';
part 'patients_state.dart';

/// État des écrans « Patients ».
class PatientsBloc extends Bloc<PatientsEvent, PatientsState> {
  PatientsBloc({
    required GetPatientsData getPatientsData,
    required OpenPatientFile openFile,
    required AdmitPatient admit,
    required MarkPatientSeen markSeen,
    required DischargePatient discharge,
    SearchPatients? searchPatients,
    WatchClinicalChanges? watch,
  }) : _getPatientsData = getPatientsData,
       _openFile = openFile,
       _admit = admit,
       _markSeen = markSeen,
       _discharge = discharge,
       _searchPatients = searchPatients ?? SearchPatients(),
       super(const PatientsState()) {
    on<PatientsRequested>((e, emit) {
      if (e.reset) emit(const PatientsState());
      return _load(emit);
    });
    on<PatientsSearchChanged>(_onSearchChanged, transformer: debounce());
    on<PatientSelected>(_onSelected);
    on<PatientFileOpened>((e, emit) => _trace());
    on<PatientAdmitted>(
      (e, emit) => _act(emit, PatientAction.admit, () => _admit(e.admission)),
    );
    on<PatientSeen>(_onSeen);
    on<PatientDischarged>(_onDischarged);
    _changes = watch
        ?.call({
          ClinicalChange.session,
          ClinicalChange.unit,
          ClinicalChange.data,
        })
        .listen(
          (c) => add(PatientsRequested(reset: c == ClinicalChange.session)),
        );
  }

  StreamSubscription<ClinicalChange>? _changes;

  @override
  Future<void> close() async {
    await _changes?.cancel();
    return super.close();
  }

  final GetPatientsData _getPatientsData;
  final OpenPatientFile _openFile;
  final AdmitPatient _admit;
  final MarkPatientSeen _markSeen;
  final DischargePatient _discharge;
  final SearchPatients _searchPatients;

  Future<void> _load(Emitter<PatientsState> emit) async {
    emit(state.copyWith(status: LoadStatus.loading));
    final result = await _getPatientsData(state.selectedId);
    result.fold(
      (failure) =>
          emit(state.copyWith(status: LoadStatus.failure, failure: failure)),
      (data) => emit(
        state.copyWith(
          status: LoadStatus.success,
          data: data,
          results: _filter(data.patients),
        ),
      ),
    );
  }

  List<PatientRow>? _filter(List<PatientRow> patients) =>
      state.query.isEmpty ? null : state.results;

  Future<void> _onSearchChanged(
    PatientsSearchChanged event,
    Emitter<PatientsState> emit,
  ) async {
    final data = state.data;
    if (data == null) return;
    final result = await _searchPatients(
      SearchPatientsParams(patients: data.patients, query: event.query),
    );
    result.fold(
      (failure) => emit(state.copyWith(failure: failure)),
      (found) => emit(state.copyWith(query: event.query, results: found)),
    );
  }

  Future<void> _onSelected(
    PatientSelected event,
    Emitter<PatientsState> emit,
  ) async {
    emit(state.copyWith(selectedId: event.admissionId));
    await _load(emit);
    await _trace();
  }

  /// Trace l'ouverture de la fiche affichée.
  Future<void> _trace() async {
    final file = state.data?.selected;
    if (file != null) await _openFile(file);
  }

  Future<void> _onSeen(PatientSeen event, Emitter<PatientsState> emit) async {
    final file = state.data?.selected;
    if (file == null) return;
    await _act(emit, PatientAction.seen, () => _markSeen(file.admissionId));
  }

  Future<void> _onDischarged(
    PatientDischarged event,
    Emitter<PatientsState> emit,
  ) async {
    final file = state.data?.selected;
    if (file == null) return;
    await _act(
      emit,
      PatientAction.discharge,
      () => _discharge(DischargeParams(file.admissionId, event.kind)),
    );
  }

  Future<void> _act<T>(
    Emitter<PatientsState> emit,
    PatientAction action,
    Future<Either<Failure, T>> Function() run,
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
    final admitted = result.fold((_) => null, (v) => v is String ? v : null);
    if (failure != null) {
      emit(
        state.copyWith(
          actionStatus: LoadStatus.failure,
          actionFailure: () => failure,
        ),
      );
      return;
    }
    if (admitted != null) emit(state.copyWith(selectedId: admitted));
    await _load(emit);
    emit(state.copyWith(actionStatus: LoadStatus.success));
  }
}
