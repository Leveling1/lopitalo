import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/ward/domain/entities/ward_plan.dart';
import 'package:lopitalo/features/ward/domain/usecases/get_ward_plan.dart';

part 'ward_event.dart';
part 'ward_state.dart';

/// État des écrans « Plan des lits ».
class WardBloc extends Bloc<WardEvent, WardState> {
  WardBloc(this._getWardPlan) : super(const WardState()) {
    on<WardRequested>(_onRequested);
  }

  final GetWardPlan _getWardPlan;

  Future<void> _onRequested(
    WardRequested event,
    Emitter<WardState> emit,
  ) async {
    if (state.status == LoadStatus.loading) return;
    emit(state.copyWith(status: LoadStatus.loading));
    final result = await _getWardPlan(NoParams());
    result.fold(
      (failure) =>
          emit(state.copyWith(status: LoadStatus.failure, failure: failure)),
      (data) => emit(state.copyWith(status: LoadStatus.success, data: data)),
    );
  }
}
