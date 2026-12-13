import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';
import 'package:lopitalo/features/establishment/domain/usecases/get_registration_draft.dart';

import '../../domain/usecases/edit_registration.dart';
import '../../domain/entities/registration_validation.dart';
import '../../domain/usecases/validate_registration_step.dart';
import '../../domain/usecases/save_registration.dart';
import '../../domain/usecases/submit_registration.dart';

part 'establishment_event.dart';
part 'establishment_state.dart';

/// État des écrans « Inscription d'un établissement ».
class EstablishmentBloc extends Bloc<EstablishmentEvent, EstablishmentState> {
  EstablishmentBloc(
    this._getRegistrationDraft, {
    this._save,
    this._submit,
    this._verify,
    this._resend,
  }) : super(const EstablishmentState()) {
    on<EstablishmentEvent>((event, emit) async {
      switch (event) {
        case EstablishmentRequested():
          await _onRequested(event, emit);
        case RegistrationStepRequested():
          if (state.data == null ||
              state.busy ||
              event.step < 0 ||
              event.step > 5) {
            return;
          }
          if (event.step <= state.step) {
            emit(state.copyWith(step: event.step, message: ''));
          } else {
            final result = await _validateStep((state.data!, event.step));
            result.fold(
              (f) {
                emit(
                  state.copyWith(
                    message: f.message,
                    fieldErrors: f is RegistrationValidation ? f.errors : {},
                    step: f is RegistrationValidation ? f.step : null,
                  ),
                );
              },
              (_) => emit(
                state.copyWith(step: event.step, message: '', fieldErrors: {}),
              ),
            );
          }
        case RegistrationEdited():
          await _onEdited(event, emit);
        case RegistrationPasswordChanged():
          _password = event.value;
          emit(
            state.copyWith(
              message: '',
              fieldErrors: {...state.fieldErrors}..remove('password'),
            ),
          );
        case RegistrationSubmitted():
          await _onSubmitted(event, emit);
        case RegistrationVerified():
          await _onVerified(event, emit);
        case RegistrationResent():
          await _onResent(event, emit);
      }
    }, transformer: (events, mapper) => events.asyncExpand(mapper));
  }

  final SaveRegistration? _save;
  final SubmitRegistration? _submit;
  final VerifyRegistration? _verify;
  final ResendRegistration? _resend;
  final _edit = EditRegistration();
  final _validateStep = ValidateRegistrationStep();
  String _password = '';

  Future<void> _onEdited(
    RegistrationEdited event,
    Emitter<EstablishmentState> emit,
  ) async {
    if (state.data == null || state.busy) return;
    final result = await _edit(
      RegistrationEdit(
        state.data!,
        event.field,
        event.value,
        index: event.index,
      ),
    );
    await result.fold(
      (failure) async => emit(
        state.copyWith(
          message: failure.message,
          fieldErrors: failure is RegistrationValidation ? failure.errors : {},
        ),
      ),
      (data) async {
        emit(
          state.copyWith(
            data: data,
            message: '',
            fieldErrors: {...state.fieldErrors}
              ..remove(switch (event.field) {
                RegistrationField.newService ||
                RegistrationField.addService => 'services',
                RegistrationField.country => 'country',
                _ => event.field.name,
              }),
            editRevision: state.editRevision + 1,
          ),
        );
        final saved = await _save?.call(data);
        saved?.fold(
          (f) => emit(
            state.copyWith(
              message: 'La sauvegarde locale a échoué. Réessayez.',
            ),
          ),
          (_) {},
        );
      },
    );
  }

  Future<void> _onSubmitted(
    RegistrationSubmitted event,
    Emitter<EstablishmentState> emit,
  ) async {
    if (state.busy || state.data == null || _submit == null) return;
    emit(state.copyWith(busy: true, message: ''));
    final result = await _submit(
      SubmitRegistrationParams(state.data!, _password),
    );
    result.fold(
      (f) => emit(
        state.copyWith(
          busy: false,
          message: f.message,
          fieldErrors: f is RegistrationValidation ? f.errors : {},
          step: f is RegistrationValidation ? f.step : null,
        ),
      ),
      (done) {
        if (done) _password = '';
        emit(state.copyWith(busy: false, submitted: true, completed: done));
      },
    );
  }

  Future<void> _onVerified(
    RegistrationVerified event,
    Emitter<EstablishmentState> emit,
  ) async {
    if (state.busy || state.data == null || _verify == null) return;
    emit(state.copyWith(busy: true, message: ''));
    final result = await _verify((state.data!, event.code));
    result.fold((f) => emit(state.copyWith(busy: false, message: f.message)), (
      _,
    ) {
      _password = '';
      emit(state.copyWith(busy: false, completed: true));
    });
  }

  Future<void> _onResent(
    RegistrationResent event,
    Emitter<EstablishmentState> emit,
  ) async {
    if (state.busy || state.data == null || _resend == null) return;
    emit(state.copyWith(busy: true, message: ''));
    final result = await _resend(state.data!.admin.email);
    result.fold(
      (f) => emit(state.copyWith(busy: false, message: f.message)),
      (_) => emit(
        state.copyWith(
          busy: false,
          message: 'Un nouvel e-mail de confirmation a été envoyé.',
        ),
      ),
    );
  }

  final GetRegistrationDraft _getRegistrationDraft;

  Future<void> _onRequested(
    EstablishmentRequested event,
    Emitter<EstablishmentState> emit,
  ) async {
    if (state.status == LoadStatus.loading) return;
    emit(state.copyWith(status: LoadStatus.loading));
    final result = await _getRegistrationDraft(NoParams());
    result.fold(
      (failure) =>
          emit(state.copyWith(status: LoadStatus.failure, failure: failure)),
      (data) => emit(state.copyWith(status: LoadStatus.success, data: data)),
    );
  }
}
