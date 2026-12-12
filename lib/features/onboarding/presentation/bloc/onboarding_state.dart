part of 'onboarding_bloc.dart';

class OnboardingState extends Equatable {
  const OnboardingState({
    this.status = LoadStatus.initial,
    this.data,
    this.failure,
  });

  final LoadStatus status;
  final OnboardingContent? data;
  final Failure? failure;

  OnboardingState copyWith({
    LoadStatus? status,
    OnboardingContent? data,
    Failure? failure,
  }) => OnboardingState(
    status: status ?? this.status,
    data: data ?? this.data,
    failure: failure ?? this.failure,
  );

  @override
  List<Object?> get props => [status, data, failure];
}
