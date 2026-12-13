import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/establishment/domain/entities/establishment_setup.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft_builder.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_template.dart';
import 'package:lopitalo/features/establishment/domain/usecases/edit_setup.dart';
import 'package:lopitalo/features/establishment/domain/usecases/get_registration_template.dart';
import 'package:lopitalo/features/establishment/domain/usecases/register_establishment.dart';

import '../../domain/usecases/edit_registration.dart';
import '../../domain/entities/registration_validation.dart';
import '../../domain/entities/registration_setup_mapper.dart';
import '../../domain/usecases/validate_registration_step.dart';
import '../../domain/usecases/get_registration_draft.dart';
import '../../domain/usecases/save_registration.dart';
import '../../domain/usecases/submit_registration.dart';

part 'registration_handlers.dart';
part 'establishment_event.dart';
part 'establishment_state.dart';

/// État de l'assistant « Inscription d'un établissement ».
class EstablishmentBloc extends Bloc<EstablishmentEvent, EstablishmentState> {
  EstablishmentBloc(
    this._getTemplate,
    this._register, {
    SaveRegistration? save,
    GetRegistrationDraft? getDraft,
    SubmitRegistration? submit,
    VerifyRegistration? verify,
    ResendRegistration? resend,
  }) : _save = save,
       _getDraft = getDraft,
       _submit = submit,
       _verify = verify,
       _resend = resend,
       super(const EstablishmentState()) {
    on<RegistrationEvent>(
      _onRegistration,
      transformer: (events, mapper) => events.asyncExpand(mapper),
    );
    on<EstablishmentRequested>(_onRequested);
    on<EstablishmentFieldChanged>(_onField);
    on<EstablishmentTypeSelected>(
      (e, emit) => _edit(emit, (s) => s.copyWith(type: e.type)),
    );
    on<EstablishmentServiceAdded>(_onServiceAdded);
    on<EstablishmentServiceRemoved>(
      (e, emit) => _edit(emit, (s) => EditSetup.removeService(s, e.index)),
    );
    on<EstablishmentServiceSelected>(
      (e, emit) => _emitDraft(emit, state.setup!, selectedService: e.index),
    );
    on<EstablishmentRoomAdded>(
      (e, emit) => _edit(
        emit,
        (s) => EditSetup.addRoom(
          s,
          state.selectedService,
          e.name,
          e.prefix,
          e.bedCount,
        ),
      ),
    );
    on<EstablishmentRightToggled>(
      (e, emit) => _edit(
        emit,
        (s) => EditSetup.toggleRight(s, e.role, e.right, e.value),
      ),
    );
    on<EstablishmentRoleAdded>((e, emit) => _edit(emit, EditSetup.addRole));
    on<EstablishmentSubmitted>((event, emit) async {
      _password = state.setup?.owner.password ?? _password;
      await _onRegistrationSubmitted(const RegistrationSubmitted(), emit);
    });
  }

  EstablishmentBloc.fromDraft(
    GetRegistrationDraft getDraft, {
    SaveRegistration? save,
    SubmitRegistration? submit,
    VerifyRegistration? verify,
    ResendRegistration? resend,
  }) : this(
         null,
         null,
         getDraft: getDraft,
         save: save,
         submit: submit,
         verify: verify,
         resend: resend,
       );

  final SaveRegistration? _save;
  final GetRegistrationDraft? _getDraft;
  final SubmitRegistration? _submit;
  final VerifyRegistration? _verify;
  final ResendRegistration? _resend;
  String _password = '';
  final GetRegistrationTemplate? _getTemplate;
  final RegisterEstablishment? _register;

  Future<void> _onRequested(
    EstablishmentRequested event,
    Emitter<EstablishmentState> emit,
  ) async {
    if (state.status == LoadStatus.loading) return;
    emit(state.copyWith(status: LoadStatus.loading));
    if (_getTemplate == null) {
      final result = await _getDraft!(NoParams());
      result.fold(
        (failure) =>
            emit(state.copyWith(status: LoadStatus.failure, failure: failure)),
        (data) => emit(state.copyWith(status: LoadStatus.success, data: data)),
      );
      return;
    }
    final result = await _getTemplate(NoParams());
    await result.fold<Future<void>>(
      (failure) async =>
          emit(state.copyWith(status: LoadStatus.failure, failure: failure)),
      (template) async {
        emit(state.copyWith(template: template));
        if (_getDraft != null) {
          final saved = await _getDraft(NoParams());
          saved.fold(
            (failure) {
              _emitDraft(emit, template.initial);
              emit(
                state.copyWith(
                  status: LoadStatus.success,
                  message: failure.message,
                ),
              );
            },
            (data) => emit(
              state.copyWith(
                status: LoadStatus.success,
                data: data,
                setup: RegistrationSetupMapper.fromDraft(
                  data,
                  template.initial,
                  '',
                ),
              ),
            ),
          );
        } else {
          _emitDraft(emit, template.initial);
          emit(state.copyWith(status: LoadStatus.success));
        }
      },
    );
  }

  void _onField(EstablishmentFieldChanged e, Emitter<EstablishmentState> emit) {
    final s = state.setup;
    if (s == null) return;
    final v = e.value;
    if (e.field == SetupField.newService) {
      _emitDraft(emit, s, newService: v);
      return;
    }
    final o = s.owner;
    final next = switch (e.field) {
      SetupField.name => s.copyWith(name: v),
      SetupField.country => s.copyWith(country: v),
      SetupField.city => s.copyWith(city: v),
      SetupField.timezone => s.copyWith(timezone: v),
      SetupField.ownerLastName => s.copyWith(owner: o.copyWith(lastName: v)),
      SetupField.ownerFirstName => s.copyWith(owner: o.copyWith(firstName: v)),
      SetupField.ownerJobTitle => s.copyWith(owner: o.copyWith(jobTitle: v)),
      SetupField.ownerEmail => s.copyWith(owner: o.copyWith(email: v)),
      SetupField.ownerPassword => s.copyWith(owner: o.copyWith(password: v)),
      SetupField.newService => s,
    };
    _emitDraft(emit, next);
  }

  void _onServiceAdded(
    EstablishmentServiceAdded e,
    Emitter<EstablishmentState> emit,
  ) {
    final s = state.setup;
    if (s == null) return;
    final typed = e.name == null;
    final next = EditSetup.addService(s, e.name ?? state.newService);
    _emitDraft(emit, next, newService: typed ? '' : null);
  }

  Future<void> _createLocalRegistration(
    Emitter<EstablishmentState> emit,
  ) async {
    final s = state.setup;
    if (s == null || state.submitStatus == LoadStatus.loading) return;
    emit(
      state.copyWith(
        submitStatus: LoadStatus.loading,
        submitFailure: () => null,
      ),
    );
    final result = await _register!(s);
    result.fold(
      (failure) => emit(
        state.copyWith(
          submitStatus: LoadStatus.failure,
          submitFailure: () => failure,
        ),
      ),
      (done) {
        final (registration, session) = done;
        emit(
          state.copyWith(
            submitStatus: LoadStatus.success,
            result: registration,
          ),
        );
        _emitDraft(emit, s, session: session);
      },
    );
  }

  void _edit(
    Emitter<EstablishmentState> emit,
    EstablishmentSetup Function(EstablishmentSetup) change,
  ) {
    final s = state.setup;
    if (s != null) _emitDraft(emit, change(s));
  }

  void _emitDraft(
    Emitter<EstablishmentState> emit,
    EstablishmentSetup setup, {
    String? newService,
    int? selectedService,
    Session? session,
  }) {
    final template = state.template;
    if (template == null) return;
    final typed = newService ?? state.newService;
    final selected = selectedService ?? state.selectedService;
    emit(
      state.copyWith(
        setup: setup,
        newService: typed,
        selectedService: selected,
        data: RegistrationDraftBuilder.build(
          setup: setup,
          template: template,
          newService: typed,
          selectedService: selected,
          session: session ?? state.data?.session,
        ),
      ),
    );
  }
}
