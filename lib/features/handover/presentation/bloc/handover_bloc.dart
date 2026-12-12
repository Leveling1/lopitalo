import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/handover/domain/entities/handover_data.dart';
import 'package:lopitalo/features/handover/domain/usecases/get_handover_data.dart';

part 'handover_event.dart';
part 'handover_state.dart';

/// État des écrans « Transmissions ».
class HandoverBloc extends Bloc<HandoverEvent, HandoverState> {
  HandoverBloc(this._getHandoverData) : super(const HandoverState()) {
    on<HandoverRequested>(_onRequested);
  }

  final GetHandoverData _getHandoverData;

  Future<void> _onRequested(
    HandoverRequested event,
    Emitter<HandoverState> emit,
  ) async {
    if (state.status == LoadStatus.loading) return;
    emit(state.copyWith(status: LoadStatus.loading));
    final result = await _getHandoverData(NoParams());
    result.fold(
      (failure) =>
          emit(state.copyWith(status: LoadStatus.failure, failure: failure)),
      (data) => emit(state.copyWith(status: LoadStatus.success, data: data)),
    );
  }
}
