import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/lab/domain/entities/lab_data.dart';
import 'package:lopitalo/features/lab/domain/usecases/get_lab_data.dart';

part 'lab_event.dart';
part 'lab_state.dart';

/// État des écrans « Laboratoire ».
class LabBloc extends Bloc<LabEvent, LabState> {
  LabBloc(this._getLabData) : super(const LabState()) {
    on<LabRequested>(_onRequested);
  }

  final GetLabData _getLabData;

  Future<void> _onRequested(LabRequested event, Emitter<LabState> emit) async {
    if (state.status == LoadStatus.loading) return;
    emit(state.copyWith(status: LoadStatus.loading));
    final result = await _getLabData(NoParams());
    result.fold(
      (failure) =>
          emit(state.copyWith(status: LoadStatus.failure, failure: failure)),
      (data) => emit(state.copyWith(status: LoadStatus.success, data: data)),
    );
  }
}
