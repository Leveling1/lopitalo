import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/vitals/domain/entities/vitals_data.dart';
import 'package:lopitalo/features/vitals/domain/usecases/get_vitals_data.dart';

part 'vitals_event.dart';
part 'vitals_state.dart';

/// État des écrans « Signes vitaux ».
class VitalsBloc extends Bloc<VitalsEvent, VitalsState> {
  VitalsBloc(this._getVitalsData) : super(const VitalsState()) {
    on<VitalsRequested>(_onRequested);
  }

  final GetVitalsData _getVitalsData;

  Future<void> _onRequested(
    VitalsRequested event,
    Emitter<VitalsState> emit,
  ) async {
    if (state.status == LoadStatus.loading) return;
    emit(state.copyWith(status: LoadStatus.loading));
    final result = await _getVitalsData(NoParams());
    result.fold(
      (failure) =>
          emit(state.copyWith(status: LoadStatus.failure, failure: failure)),
      (data) => emit(state.copyWith(status: LoadStatus.success, data: data)),
    );
  }
}
