import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/onboarding/domain/entities/onboarding_content.dart';
import 'package:lopitalo/features/onboarding/domain/usecases/get_onboarding_content.dart';

part 'onboarding_event.dart';
part 'onboarding_state.dart';

/// État des écrans « Onboarding ».
class OnboardingBloc extends Bloc<OnboardingEvent, OnboardingState> {
  OnboardingBloc({required GetOnboardingContent getOnboardingContent})
    : _getOnboardingContent = getOnboardingContent,
      super(const OnboardingState()) {
    on<OnboardingRequested>(_onRequested);
  }

  final GetOnboardingContent _getOnboardingContent;

  Future<void> _onRequested(
    OnboardingRequested event,
    Emitter<OnboardingState> emit,
  ) async {
    if (state.status == LoadStatus.loading) return;
    emit(state.copyWith(status: LoadStatus.loading));
    final result = await _getOnboardingContent(NoParams());
    result.fold(
      (failure) =>
          emit(state.copyWith(status: LoadStatus.failure, failure: failure)),
      (data) => emit(state.copyWith(status: LoadStatus.success, data: data)),
    );
  }
}
