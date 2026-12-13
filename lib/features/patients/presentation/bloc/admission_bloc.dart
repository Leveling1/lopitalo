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

final class AdmissionDischargeDateChanged extends AdmissionEvent {
  const AdmissionDischargeDateChanged(this.date);
  final DateTime? date;
}

class AdmissionState extends Equatable {
  const AdmissionState({this.step = 0, this.failure, this.plannedDischargeAt});
  final DateTime? plannedDischargeAt;
  final int step;
  final Failure? failure;

  @override
  List<Object?> get props => [step, failure, plannedDischargeAt];
}

/// Navigation de l'assistant, validée par le domaine.
class AdmissionBloc extends Bloc<AdmissionEvent, AdmissionState> {
  AdmissionBloc({ValidateAdmissionStep? validate})
    : super(const AdmissionState()) {
    on<AdmissionDischargeDateChanged>(
      (event, emit) => emit(
        AdmissionState(step: state.step, plannedDischargeAt: event.date),
      ),
    );
    final validator = validate ?? ValidateAdmissionStep();
    on<AdmissionNext>((event, emit) async {
      if (state.step >= 2 || event.step != state.step) return;
      final step = state.step;
      emit(
        AdmissionState(
          step: step,
          plannedDischargeAt: state.plannedDischargeAt,
        ),
      );
      final result = await validator(
        AdmissionStepParams(step, event.admission),
      );
      if (state.step != step) return;
      result.fold(
        (failure) => emit(
          AdmissionState(
            step: state.step,
            failure: failure,
            plannedDischargeAt: state.plannedDischargeAt,
          ),
        ),
        (_) => emit(
          AdmissionState(
            step: state.step + 1,
            plannedDischargeAt: state.plannedDischargeAt,
          ),
        ),
      );
    });
    on<AdmissionBack>((event, emit) {
      if (state.step > 0) {
        emit(
          AdmissionState(
            step: state.step - 1,
            plannedDischargeAt: state.plannedDischargeAt,
          ),
        );
      }
    });
  }
}
