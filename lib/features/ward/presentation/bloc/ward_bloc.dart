import 'dart:async';
import 'package:lopitalo/core/bloc/debounce.dart';
import 'package:lopitalo/features/ward/domain/usecases/filter_ward_beds.dart';
import 'package:lopitalo/features/ward/domain/usecases/search_ward_services.dart';

import 'package:lopitalo/features/ward/domain/usecases/manage_ward_rooms.dart';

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
    required UpdateWardRoom updateRoom,
    required DeleteWardRoom deleteRoom,
    WatchClinicalChanges? watch,
  }) : _getWardPlan = getWardPlan,
       _selectBed = selectBed,
       _selectService = selectService,
       _markSeen = markSeen,
       _changeBed = changeBed,
       _setAvailable = setAvailable,
       _addRoom = addRoom,
       _updateRoom = updateRoom,
       _deleteRoom = deleteRoom,
       super(const WardState()) {
    on<WardAvailabilityFilterChanged>((e, emit) async {
      emit(state.copyWith(onlyFree: e.onlyFree));
      await _searchServices(emit);
    });
    on<WardServicesSearchChanged>((e, emit) async {
      emit(state.copyWith(serviceQuery: e.query));
      await _searchServices(emit);
    }, transformer: debounce());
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
    on<WardBedFilterChanged>((e, emit) async {
      final data = state.data;
      final rooms = data == null
          ? const <WardRoom>[]
          : await _visibleRooms(data, e.filter);
      emit(state.copyWith(bedFilter: e.filter, visibleRooms: rooms));
    });
    on<WardBedSelected>((e, emit) async {
      await _selectBed(e.bed);
      await _load(emit);
    });
    on<WardSeen>((e, emit) => _act(emit, () => _markSeen(e.admissionId)));
    on<WardTransferSelectionChanged>(
      (e, emit) => emit(
        state.copyWith(
          transferBedId: () => e.bedId,
          transferReason: e.reasonIndex,
        ),
      ),
    );
    on<WardBedChanged>(_onBedChanged);
    on<WardBedAvailabilityToggled>(
      (e, emit) => _act(emit, () => _setAvailable(e.bed)),
    );
    on<WardRoomAdded>(
      (e, emit) => _act(
        emit,
        () => _addRoom(NewRoom.series(e.name, e.prefix, e.bedCount)),
      ),
    );
    on<WardRoomUpdated>((e, emit) => _act(emit, () => _updateRoom(e.params)));
    on<WardRoomDeleted>((e, emit) => _act(emit, () => _deleteRoom(e.roomId)));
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
  final UpdateWardRoom _updateRoom;
  final DeleteWardRoom _deleteRoom;
  StreamSubscription<ClinicalChange>? _changes;

  Future<void> _load(Emitter<WardState> emit) async {
    emit(state.copyWith(status: LoadStatus.loading));
    final result = await _getWardPlan(NoParams());
    await result.fold<Future<void>>(
      (failure) async =>
          emit(state.copyWith(status: LoadStatus.failure, failure: failure)),
      (data) async {
        final rooms = await _visibleRooms(data, state.bedFilter);
        emit(
          state.copyWith(
            status: LoadStatus.success,
            data: data,
            visibleRooms: rooms,
          ),
        );
        await _searchServices(emit);
      },
    );
  }

  final SearchWardServices _search = SearchWardServices();
  final FilterWardBeds _filter = FilterWardBeds();

  Future<List<WardRoom>> _visibleRooms(
    WardPlan data,
    WardBedFilter filter,
  ) async {
    final result = await _filter(FilterWardBedsParams(data.rooms, filter));
    return result.getOrElse(() => data.rooms);
  }

  Future<void> _searchServices(Emitter<WardState> emit) async {
    final data = state.data;
    if (data == null) return;
    final result = await _search(
      SearchWardServicesParams(
        data.services,
        state.serviceQuery,
        onlyFree: state.onlyFree,
      ),
    );
    result.fold(
      (failure) => emit(state.copyWith(failure: failure)),
      (services) => emit(state.copyWith(visibleServices: services)),
    );
  }

  Future<void> _onBedChanged(
    WardBedChanged event,
    Emitter<WardState> emit,
  ) async {
    final data = state.data;
    if (data == null) return;
    final bed = data.transferBeds
        .where(
          (b) => event.bedId != null
              ? b.bedId == event.bedId
              : b.bed == event.bedLabel,
        )
        .firstOrNull;
    if (bed == null) return;
    if (event.forAdmission) {
      await _act(emit, () => _selectBed(bed));
      return;
    }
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
