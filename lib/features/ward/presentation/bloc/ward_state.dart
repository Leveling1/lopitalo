part of 'ward_bloc.dart';

class WardState extends Equatable {
  const WardState({
    this.transferBedId,
    this.transferReason = 0,
    this.serviceStatus = LoadStatus.initial,
    this.onlyFree = false,
    this.serviceQuery = '',
    this.visibleServices = const [],
    this.status = LoadStatus.initial,
    this.data,
    this.failure,
    this.actionStatus = LoadStatus.initial,
    this.actionFailure,
    this.bedFilter = WardBedFilter.all,
    this.visibleRooms = const [],
  });

  final String? transferBedId;
  final int transferReason;
  final bool onlyFree;
  final String serviceQuery;
  final List<WardService> visibleServices;
  final LoadStatus status;
  final LoadStatus serviceStatus;
  final WardPlan? data;
  final Failure? failure;

  /// Dernière action (vu, changement de lit, salle…) et son résultat.
  final LoadStatus actionStatus;
  final Failure? actionFailure;

  /// Filtre choisi sur le plan et salles qui en résultent.
  final WardBedFilter bedFilter;
  final List<WardRoom> visibleRooms;

  WardBed? get selectedTransferBed {
    final id = transferBedId ?? data?.transferToId;
    return data?.transferBeds.where((bed) => bed.bedId == id).firstOrNull;
  }

  WardState copyWith({
    String? Function()? transferBedId,
    int? transferReason,
    bool? onlyFree,
    String? serviceQuery,
    List<WardService>? visibleServices,
    LoadStatus? status,
    LoadStatus? serviceStatus,
    WardPlan? data,
    Failure? failure,
    LoadStatus? actionStatus,
    Failure? Function()? actionFailure,
    WardBedFilter? bedFilter,
    List<WardRoom>? visibleRooms,
  }) => WardState(
    transferBedId: transferBedId != null ? transferBedId() : this.transferBedId,
    transferReason: transferReason ?? this.transferReason,
    onlyFree: onlyFree ?? this.onlyFree,
    serviceQuery: serviceQuery ?? this.serviceQuery,
    visibleServices: visibleServices ?? this.visibleServices,
    status: status ?? this.status,
    serviceStatus: serviceStatus ?? this.serviceStatus,
    data: data ?? this.data,
    failure: failure ?? this.failure,
    actionStatus: actionStatus ?? this.actionStatus,
    actionFailure: actionFailure != null ? actionFailure() : this.actionFailure,
    bedFilter: bedFilter ?? this.bedFilter,
    visibleRooms: visibleRooms ?? this.visibleRooms,
  );

  @override
  List<Object?> get props => [
    transferBedId,
    transferReason,
    onlyFree,
    serviceQuery,
    visibleServices,
    status,
    serviceStatus,
    data,
    failure,
    actionStatus,
    actionFailure,
    bedFilter,
    visibleRooms,
  ];
}
