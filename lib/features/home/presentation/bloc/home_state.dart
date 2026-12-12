part of 'home_bloc.dart';

class HomeState extends Equatable {
  const HomeState({this.status = LoadStatus.initial, this.data, this.failure});

  final LoadStatus status;
  final HomeOverview? data;
  final Failure? failure;

  HomeState copyWith({
    LoadStatus? status,
    HomeOverview? data,
    Failure? failure,
  }) => HomeState(
    status: status ?? this.status,
    data: data ?? this.data,
    failure: failure ?? this.failure,
  );

  @override
  List<Object?> get props => [status, data, failure];
}
