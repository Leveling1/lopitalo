import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/bloc/debounce.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';
import 'package:lopitalo/features/patients/domain/usecases/get_patients_data.dart';
import 'package:lopitalo/features/patients/domain/usecases/search_patients.dart';

part 'patients_event.dart';
part 'patients_state.dart';

/// État des écrans « Patients ».
class PatientsBloc extends Bloc<PatientsEvent, PatientsState> {
  PatientsBloc(this._getPatientsData, [SearchPatients? searchPatients])
    : _searchPatients = searchPatients ?? SearchPatients(),
      super(const PatientsState()) {
    on<PatientsRequested>(_onRequested);
    on<PatientsSearchChanged>(_onSearchChanged, transformer: debounce());
  }

  final GetPatientsData _getPatientsData;
  final SearchPatients _searchPatients;

  Future<void> _onRequested(
    PatientsRequested event,
    Emitter<PatientsState> emit,
  ) async {
    if (state.status == LoadStatus.loading) return;
    emit(state.copyWith(status: LoadStatus.loading));
    final result = await _getPatientsData(NoParams());
    result.fold(
      (failure) =>
          emit(state.copyWith(status: LoadStatus.failure, failure: failure)),
      (data) => emit(state.copyWith(status: LoadStatus.success, data: data)),
    );
  }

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
}
