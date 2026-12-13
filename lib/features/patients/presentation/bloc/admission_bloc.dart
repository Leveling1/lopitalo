import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';
import 'package:lopitalo/features/patients/domain/usecases/validate_admission_step.dart';

sealed class AdmissionEvent {
  const AdmissionEvent();
}

final class AdmissionNext extends AdmissionEvent {
  const AdmissionNext(this.admission, {required this.step});
  final int step;
  final NewAdmission admission;
}

final class AdmissionBack extends AdmissionEvent {
  const AdmissionBack();
}

class AdmissionState extends Equatable {
  const AdmissionState({this.step = 0, this.failure});
  final int step;
  final Failure? failure;

  @override
  List<Object?> get props => [step, failure];
}

/// Navigation de l'assistant, validée par le domaine.
class AdmissionBloc extends Bloc<AdmissionEvent, AdmissionState> {
  AdmissionBloc({ValidateAdmissionStep? validate})
    : super(const AdmissionState()) {
    final validator = validate ?? ValidateAdmissionStep();
    on<AdmissionNext>((event, emit) async {
      if (state.step >= 2 || event.step != state.step) return;
      final step = state.step;
      emit(AdmissionState(step: step));
      final result = await validator(
        AdmissionStepParams(step, event.admission),
      );
      if (state.step != step) return;
      result.fold(
        (failure) => emit(AdmissionState(step: state.step, failure: failure)),
        (_) => emit(AdmissionState(step: state.step + 1)),
      );
    });
    on<AdmissionBack>((event, emit) {
      if (state.step > 0) emit(AdmissionState(step: state.step - 1));
    });
  }
}
