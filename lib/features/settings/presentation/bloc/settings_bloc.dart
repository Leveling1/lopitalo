import 'dart:async';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:dartz/dartz.dart' show Either, Unit;
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/core/usecases/watch_clinical_changes.dart';
import 'package:lopitalo/features/settings/domain/entities/settings_data.dart';
import 'package:lopitalo/features/settings/domain/usecases/get_settings_data.dart';
import 'package:lopitalo/features/settings/domain/usecases/settings_usecases.dart';
part 'settings_event.dart';
part 'settings_state.dart';

class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  SettingsBloc({
    required GetSettingsData getData,
    required SaveSettingsService saveService,
    required SavePriorities savePriorities,
    required SaveSettingsRole saveRole,
    required SetSettingsTextSize setTextSize,
    required SaveShiftHours saveShifts,
    required WatchClinicalChanges watch,
  }) : _saveService = saveService,
       _getData = getData,
       _savePriorities = savePriorities,
       _saveRole = saveRole,
       _setTextSize = setTextSize,
       _saveShifts = saveShifts,
       super(const SettingsState()) {
    on<SettingsEvent>(
      _onEvent,
      transformer: (events, mapper) => events.asyncExpand(mapper),
    );
    _changes = watch({ClinicalChange.session, ClinicalChange.data}).listen(
      (change) =>
          add(SettingsRequested(reset: change == ClinicalChange.session)),
    );
  }
  final SaveSettingsService _saveService;
  final GetSettingsData _getData;
  final SavePriorities _savePriorities;
  final SaveSettingsRole _saveRole;
  final SetSettingsTextSize _setTextSize;
  final SaveShiftHours _saveShifts;
  late final StreamSubscription<ClinicalChange> _changes;

  Future<void> _onEvent(
    SettingsEvent event,
    Emitter<SettingsState> emit,
  ) async {
    switch (event) {
      case SettingsServiceSaved():
        await _act(emit, () => _saveService(event.service));
      case SettingsPriorityFieldChanged():
        final saved = state.data?.levels
            .where((p) => p.id == event.id)
            .firstOrNull;
        final old = state.priorityDrafts[event.id] ?? saved;
        if (old == null) return;
        final delay = event.delay == null
            ? old.delayMinutes
            : event.delay!.trim().isEmpty
            ? null
            : int.tryParse(event.delay!) ?? -1;
        final level = AlarmLevel(
          event.name ?? old.label,
          event.tone == null
              ? old.tone
              : PriorityTone.values.byName(event.tone!),
          delay == null ? 'Aucune' : '$delay min',
          id: old.id,
          delayMinutes: delay,
        );
        emit(
          state.copyWith(
            priorityDrafts: {...state.priorityDrafts, level.id: level},
            actionStatus: LoadStatus.initial,
            clearFailure: true,
          ),
        );
      case SettingsRolePermissionChanged():
        final role = state.roleDraft;
        if (role == null) return;
        final codes = {...role.permissions};
        event.value ? codes.add(event.code) : codes.remove(event.code);
        emit(
          state.copyWith(
            roleDraft: role.copyWith(permissions: codes),
            actionStatus: LoadStatus.initial,
            clearFailure: true,
          ),
        );
      case SettingsMatrixPermissionChanged():
        final role = state.data?.roleItems
            .where((r) => r.id == event.id)
            .firstOrNull;
        if (role == null) return;
        final codes = {...role.permissions};
        final code = Permissions.catalog[event.index].code;
        event.value ? codes.add(code) : codes.remove(code);
        await _act(emit, () => _saveRole(role.copyWith(permissions: codes)));
      case SettingsShiftHourChanged():
        emit(
          state.copyWith(
            dayHour: event.day ? int.tryParse(event.hour) : null,
            nightHour: event.day ? null : int.tryParse(event.hour),
            actionStatus: LoadStatus.initial,
            clearFailure: true,
          ),
        );
      case SettingsRequested():
        if (event.reset) emit(const SettingsState());
        await _load(emit);
      case SettingsPriorityEdited():
        emit(
          state.copyWith(
            priorityDrafts: {
              ...state.priorityDrafts,
              event.level.id: event.level,
            },
            actionStatus: LoadStatus.initial,
            clearFailure: true,
          ),
        );
      case SettingsPrioritiesSaved():
        await _act(
          emit,
          () => _savePriorities(state.priorityDrafts.values.toList()),
        );
      case SettingsRoleSelected():
        final role = state.data?.roleItems
            .where((r) => r.id == event.id)
            .firstOrNull;
        emit(
          state.copyWith(
            roleDraft: role,
            actionStatus: LoadStatus.initial,
            clearFailure: true,
          ),
        );
      case SettingsRoleEdited():
        emit(
          state.copyWith(
            roleDraft: event.role,
            actionStatus: LoadStatus.initial,
            clearFailure: true,
          ),
        );
      case SettingsRoleSaved():
        final role = state.roleDraft;
        if (role != null) await _act(emit, () => _saveRole(role));
      case SettingsTextSizeChanged():
        await _act(emit, () => _setTextSize(event.size));
      case SettingsShiftEdited():
        emit(
          state.copyWith(
            dayHour: event.day,
            nightHour: event.night,
            actionStatus: LoadStatus.initial,
            clearFailure: true,
          ),
        );
      case SettingsShiftsSaved():
        await _act(
          emit,
          () => _saveShifts((
            state.dayHour ?? state.data!.dayShiftHour,
            state.nightHour ?? state.data!.nightShiftHour,
          )),
        );
    }
  }

  Future<void> _load(Emitter<SettingsState> emit) async {
    emit(state.copyWith(status: LoadStatus.loading, clearFailure: true));
    final result = await _getData(NoParams());
    result.fold(
      (f) => emit(state.copyWith(status: LoadStatus.failure, failure: f)),
      (data) => emit(state.copyWith(status: LoadStatus.success, data: data)),
    );
  }

  Future<void> _act(
    Emitter<SettingsState> emit,
    Future<Either<Failure, Unit>> Function() run,
  ) async {
    emit(state.copyWith(actionStatus: LoadStatus.loading, clearFailure: true));
    final result = await run();
    final failure = result.fold((f) => f, (_) => null);
    if (failure != null) {
      emit(state.copyWith(actionStatus: LoadStatus.failure, failure: failure));
      return;
    }
    emit(
      SettingsState(
        data: state.data,
        status: state.status,
        actionStatus: LoadStatus.success,
      ),
    );
    await _load(emit);
  }

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }
}
