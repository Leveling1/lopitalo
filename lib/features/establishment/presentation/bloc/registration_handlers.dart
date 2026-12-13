part of 'establishment_bloc.dart';

// Les événements de saisie sont traités dans leur ordre d'arrivée.
extension _RegistrationHandlers on EstablishmentBloc {
  Future<void> _onRegistration(
    RegistrationEvent event,
    Emitter<EstablishmentState> emit,
  ) async {
    switch (event) {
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
        await _onRegistrationSubmitted(event, emit);
      case RegistrationVerified():
        await _onVerified(event, emit);
      case RegistrationResent():
        await _onResent(event, emit);
    }
  }

  EditRegistration get _editRegistration => EditRegistration();
  ValidateRegistrationStep get _validateStep => ValidateRegistrationStep();
  Future<void> _onEdited(
    RegistrationEdited event,
    Emitter<EstablishmentState> emit,
  ) async {
    if (state.data == null || state.busy) return;
    final result = await _editRegistration(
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
            setup: state.setup == null
                ? null
                : RegistrationSetupMapper.fromDraft(
                    data,
                    state.setup!,
                    _password,
                  ),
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

  Future<void> _onRegistrationSubmitted(
    RegistrationSubmitted event,
    Emitter<EstablishmentState> emit,
  ) async {
    if (state.busy || state.data == null) return;
    if (_register != null && state.setup != null) {
      final validation = await _validateStep((state.data!, 5));
      if (validation.isLeft()) {
        validation.fold(
          (f) => emit(
            state.copyWith(
              message: f.message,
              fieldErrors: f is RegistrationValidation ? f.errors : {},
              step: f is RegistrationValidation ? f.step : null,
            ),
          ),
          (_) {},
        );
        return;
      }
      emit(
        state.copyWith(
          busy: true,
          message: '',
          setup: RegistrationSetupMapper.fromDraft(
            state.data!,
            state.setup!,
            _password,
          ),
        ),
      );
      await _onSubmitted(const EstablishmentSubmitted(), emit);
      final completed = state.submitStatus == LoadStatus.success;
      if (completed) _password = '';
      emit(
        state.copyWith(
          busy: false,
          completed: completed,
          submitted: completed,
          message: state.submitFailure?.message ?? '',
        ),
      );
      return;
    }
    if (_submit == null) return;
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
}
