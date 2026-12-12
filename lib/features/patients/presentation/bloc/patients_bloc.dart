import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';
import 'package:lopitalo/features/patients/domain/usecases/get_patients_data.dart';

part 'patients_event.dart';
part 'patients_state.dart';

/// État des écrans « Patients ».
class PatientsBloc extends Bloc<PatientsEvent, PatientsState> {
  PatientsBloc(this._getPatientsData) : super(const PatientsState()) {
    on<PatientsRequested>(_onRequested);
  }

  final GetPatientsData _getPatientsData;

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
}
