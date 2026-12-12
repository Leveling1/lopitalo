import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/settings/domain/entities/settings_data.dart';
import 'package:lopitalo/features/settings/domain/usecases/get_settings_data.dart';

part 'settings_event.dart';
part 'settings_state.dart';

/// État des écrans « Paramètres ».
class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  SettingsBloc(this._getSettingsData) : super(const SettingsState()) {
    on<SettingsRequested>(_onRequested);
  }

  final GetSettingsData _getSettingsData;

  Future<void> _onRequested(
    SettingsRequested event,
    Emitter<SettingsState> emit,
  ) async {
    if (state.status == LoadStatus.loading) return;
    emit(state.copyWith(status: LoadStatus.loading));
    final result = await _getSettingsData(NoParams());
    result.fold(
      (failure) =>
          emit(state.copyWith(status: LoadStatus.failure, failure: failure)),
      (data) => emit(state.copyWith(status: LoadStatus.success, data: data)),
    );
  }
}
