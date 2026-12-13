import 'dart:async';

import 'package:dartz/dartz.dart' show Either, Unit;
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/core/usecases/watch_clinical_changes.dart';
import 'package:lopitalo/features/ward/domain/entities/ward_plan.dart';
import 'package:lopitalo/features/ward/domain/usecases/ward_usecases.dart';

part 'ward_event.dart';
part 'ward_state.dart';

/// État des écrans « Plan des lits ».
class WardBloc extends Bloc<WardEvent, WardState> {
  WardBloc({
    required GetWardPlan getWardPlan,
    required SelectWardBed selectBed,
    required SelectWardService selectService,
    required MarkBedSeen markSeen,
    required ChangeBed changeBed,
    required SetBedAvailable setAvailable,
    required AddWardRoom addRoom,
    WatchClinicalChanges? watch,
  }) : _getWardPlan = getWardPlan,
       _selectBed = selectBed,
       _selectService = selectService,
       _markSeen = markSeen,
       _changeBed = changeBed,
       _setAvailable = setAvailable,
       _addRoom = addRoom,
       super(const WardState()) {
    on<WardRequested>((e, emit) {
      if (e.reset) emit(const WardState());
      return _load(emit);
    });
    on<WardServiceSelected>((e, emit) async {
      if (state.serviceStatus == LoadStatus.loading) return;
      emit(state.copyWith(serviceStatus: LoadStatus.loading));
      final result = await _selectService(e.unitId);
      await result.fold<Future<void>>(
        (failure) async => emit(
          state.copyWith(serviceStatus: LoadStatus.failure, failure: failure),
        ),
        (_) async {
          await _load(emit);
          emit(
            state.copyWith(
              serviceStatus: state.status == LoadStatus.success
                  ? LoadStatus.success
                  : LoadStatus.failure,
            ),
          );
        },
      );
    });
    on<WardBedSelected>((e, emit) async {
      await _selectBed(e.bed);
      await _load(emit);
    });
    on<WardSeen>((e, emit) => _act(emit, () => _markSeen(e.admissionId)));
    on<WardBedChanged>(_onBedChanged);
    on<WardBedAvailabilityToggled>(
      (e, emit) => _act(emit, () => _setAvailable(e.bed)),
    );
    on<WardRoomAdded>(
      (e, emit) => _act(emit, () => _addRoom(NewRoom(e.name, e.beds))),
    );
    _changes = watch
        ?.call({
          ClinicalChange.session,
          ClinicalChange.unit,
          ClinicalChange.patient,
          ClinicalChange.data,
        })
        .listen((c) => add(WardRequested(reset: c == ClinicalChange.session)));
  }

  final GetWardPlan _getWardPlan;
  final SelectWardBed _selectBed;
  final SelectWardService _selectService;
  final MarkBedSeen _markSeen;
  final ChangeBed _changeBed;
  final SetBedAvailable _setAvailable;
  final AddWardRoom _addRoom;
  StreamSubscription<ClinicalChange>? _changes;

  Future<void> _load(Emitter<WardState> emit) async {
    emit(state.copyWith(status: LoadStatus.loading));
    final result = await _getWardPlan(NoParams());
    result.fold(
      (failure) =>
          emit(state.copyWith(status: LoadStatus.failure, failure: failure)),
      (data) => emit(state.copyWith(status: LoadStatus.success, data: data)),
    );
  }

  Future<void> _onBedChanged(
    WardBedChanged event,
    Emitter<WardState> emit,
  ) async {
    final data = state.data;
    if (data == null) return;
    final bed = data.transferBeds
        .where((b) => b.bed == event.bedLabel)
        .firstOrNull;
    if (bed == null) return;
    final reason =
        data.transferReasons[event.reasonIndex.clamp(
          0,
          data.transferReasons.length - 1,
        )];
    await _act(emit, () => _changeBed(ChangeBedParams(bed, reason)));
  }

  Future<void> _act(
    Emitter<WardState> emit,
    Future<Either<Failure, Unit>> Function() run,
  ) async {
    if (state.actionStatus == LoadStatus.loading) return;
    emit(
      state.copyWith(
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

  @override
  Future<void> close() async {
    await _changes?.cancel();
    return super.close();
  }
}
