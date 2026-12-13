part of 'home_bloc.dart';

class HomeState extends Equatable {
  const HomeState({
    this.status = LoadStatus.initial,
    this.data,
    this.failure,
    this.examStatus = LoadStatus.initial,
  });

  final LoadStatus status;
  final LoadStatus examStatus;
  final HomeOverview? data;
  final Failure? failure;

  HomeState copyWith({
    LoadStatus? status,
    LoadStatus? examStatus,
    HomeOverview? data,
    Failure? failure,
  }) => HomeState(
    status: status ?? this.status,
    examStatus: examStatus ?? this.examStatus,
    data: data ?? this.data,
    failure: failure ?? this.failure,
  );

  @override
  List<Object?> get props => [status, data, failure, examStatus];
}
