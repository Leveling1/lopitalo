import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/alerts/domain/entities/alerts_data.dart';
import 'package:lopitalo/features/alerts/domain/usecases/get_alerts_data.dart';

part 'alerts_event.dart';
part 'alerts_state.dart';

/// État des écrans « Alertes ».
class AlertsBloc extends Bloc<AlertsEvent, AlertsState> {
  AlertsBloc(this._getAlertsData) : super(const AlertsState()) {
    on<AlertsRequested>(_onRequested);
  }

  final GetAlertsData _getAlertsData;

  Future<void> _onRequested(
    AlertsRequested event,
    Emitter<AlertsState> emit,
  ) async {
    if (state.status == LoadStatus.loading) return;
    emit(state.copyWith(status: LoadStatus.loading));
    final result = await _getAlertsData(NoParams());
    result.fold(
      (failure) =>
          emit(state.copyWith(status: LoadStatus.failure, failure: failure)),
      (data) => emit(state.copyWith(status: LoadStatus.success, data: data)),
    );
  }
}
