import 'package:lopitalo/features/ward/domain/usecases/ward_usecases.dart';
import 'package:lopitalo/features/patients/domain/entities/patient_scope.dart';
import 'package:dartz/dartz.dart' show Either;
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'dart:async';

import 'package:lopitalo/core/bloc/debounce.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/core/usecases/watch_clinical_changes.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';
import 'package:lopitalo/features/patients/domain/usecases/patient_usecases.dart';
import 'package:lopitalo/features/patients/domain/usecases/search_patients.dart';

import 'package:lopitalo/features/patients/domain/entities/clinical_followup.dart';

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
    required AddClinicalFollowup addClinicalFollowup,
    required UpdatePatient updatePatient,
    SelectWardService? selectAdmissionService,
    SearchPatients? searchPatients,
    WatchClinicalChanges? watch,
  }) : _getPatientsData = getPatientsData,
       _openFile = openFile,
       _admit = admit,
       _markSeen = markSeen,
       _discharge = discharge,
       _addClinicalFollowup = addClinicalFollowup,
       _updatePatient = updatePatient,
       _searchPatients = searchPatients ?? SearchPatients(),
       super(const PatientsState()) {
    on<PatientsRequested>((e, emit) {
      if (e.reset) {
        _scope = null;
        emit(const PatientsState());
      }
      if (e.scope != null) {
        _scope = e.scope;
        emit(const PatientsState());
      }
      return _load(emit);
    });
    on<PatientsFilterChanged>((e, emit) {
      final service = e.serviceId ?? _scope?.unitId ?? '';
      _scope = PatientScope(
        hospital: service.isEmpty,
        unitId: service.isEmpty ? null : service,
        period: _scope?.period ?? '',
        archived: e.archived ?? _scope?.archived ?? false,
      );
      return _load(emit);
    });
    on<AdmissionServiceSelected>((e, emit) async {
      if (selectAdmissionService == null) return;
      await _act(
        emit,
        PatientAction.service,
        () => selectAdmissionService(e.serviceId),
      );
    });
    on<PatientsSearchChanged>(_onSearchChanged, transformer: debounce());
    on<PatientSelected>(_onSelected);
    on<PatientFileOpened>(_onFileOpened);
    on<PatientAdmitted>(
      (e, emit) => _act(emit, PatientAction.admit, () => _admit(e.admission)),
    );
    on<PatientSeen>(_onSeen);
    on<ClinicalFollowupAdded>(
      (e, emit) => _act(
        emit,
        PatientAction.clinical,
        () => _addClinicalFollowup(e.input),
      ),
    );
    on<PatientUpdated>(
      (e, emit) =>
          _act(emit, PatientAction.edit, () => _updatePatient(e.input)),
    );
    on<PatientDischarged>(_onDischarged);
    _changes = watch
        ?.call({
          ClinicalChange.session,
          ClinicalChange.unit,
          ClinicalChange.patient,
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

  PatientScope? _scope;
  final GetPatientsData _getPatientsData;
  final OpenPatientFile _openFile;
  final AdmitPatient _admit;
  final MarkPatientSeen _markSeen;
  final DischargePatient _discharge;
  final AddClinicalFollowup _addClinicalFollowup;
  final SearchPatients _searchPatients;
  final UpdatePatient _updatePatient;

  int _loadVersion = 0;
  Future<void> _lastLoad = Future.value();
  bool _openingFile = false;

  /// Relit les données. Au retour, [state] est à jour : une lecture dépassée
  /// attend la plus récente au lieu de rendre la main avec l'ancien patient.
  Future<void> _load(Emitter<PatientsState> emit) async {
    final version = ++_loadVersion;
    final done = Completer<void>();
    _lastLoad = done.future;
    try {
      await _read(emit, version);
    } finally {
      done.complete();
    }
    if (version != _loadVersion) await _lastLoad;
  }

  Future<void> _read(Emitter<PatientsState> emit, int version) async {
    emit(state.copyWith(status: LoadStatus.loading));
    final result = await _getPatientsData(_scope ?? NoParams());
    if (version != _loadVersion || emit.isDone) return;
    await result.fold<Future<void>>(
      (failure) async =>
          emit(state.copyWith(status: LoadStatus.failure, failure: failure)),
      (data) async {
        emit(
          state.copyWith(
            status: LoadStatus.success,
            data: data,
            selectedId: data.selected?.admissionId,
          ),
        );
        await _onSearchChanged(PatientsSearchChanged(state.query), emit);
      },
    );
  }

  Future<void> _onSearchChanged(
    PatientsSearchChanged event,
    Emitter<PatientsState> emit,
  ) async {
    emit(state.copyWith(query: event.query));
    final data = state.data;
    if (data == null) return;
    final result = await _searchPatients(
      SearchPatientsParams(patients: data.patients, query: event.query),
    );
    if (!identical(state.data, data) || emit.isDone) return;
    result.fold(
      (failure) => emit(state.copyWith(failure: failure)),
      (found) => emit(state.copyWith(query: event.query, results: found)),
    );
  }

  Future<void> _onSelected(
    PatientSelected event,
    Emitter<PatientsState> emit,
  ) async {
    _openingFile = true;
    emit(state.copyWith(opening: true));
    try {
      await _openFile(OpenFileParams(event.admissionId));
      await _load(emit);
    } finally {
      _openingFile = false;
      if (!emit.isDone) emit(state.copyWith(opening: false));
    }
  }

  /// La fiche s'affiche : trace l'ouverture. Si la liste montrait encore un
  /// autre patient, le bon dossier est relu avant d'afficher quoi que ce soit.
  Future<void> _onFileOpened(
    PatientFileOpened event,
    Emitter<PatientsState> emit,
  ) async {
    if (_openingFile) return;
    final shown = state.data?.selected?.admissionId;
    final result = await _openFile(OpenFileParams.shown(shown));
    final opened = result.fold((_) => shown, (id) => id);
    if (opened == state.data?.selected?.admissionId) return;
    emit(state.copyWith(opening: true));
    await _load(emit);
    if (!_openingFile) emit(state.copyWith(opening: false));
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
}
