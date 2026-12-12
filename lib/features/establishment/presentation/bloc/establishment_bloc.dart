import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';
import 'package:lopitalo/features/establishment/domain/usecases/get_registration_draft.dart';

part 'establishment_event.dart';
part 'establishment_state.dart';

/// État des écrans « Inscription d'un établissement ».
class EstablishmentBloc extends Bloc<EstablishmentEvent, EstablishmentState> {
  EstablishmentBloc(this._getRegistrationDraft)
    : super(const EstablishmentState()) {
    on<EstablishmentRequested>(_onRequested);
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
