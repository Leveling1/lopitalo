part of 'users_bloc.dart';

class UsersState extends Equatable {
  const UsersState({this.status = LoadStatus.initial, this.data, this.failure});

  final LoadStatus status;
  final StaffData? data;
  final Failure? failure;

  UsersState copyWith({
    LoadStatus? status,
    StaffData? data,
    Failure? failure,
  }) => UsersState(
    status: status ?? this.status,
    data: data ?? this.data,
    failure: failure ?? this.failure,
  );

  @override
  List<Object?> get props => [status, data, failure];
}
