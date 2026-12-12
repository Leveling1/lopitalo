import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/audit/domain/entities/audit_data.dart';
import 'package:lopitalo/features/audit/domain/usecases/get_audit_data.dart';

part 'audit_event.dart';
part 'audit_state.dart';

/// État des écrans « Historique ».
class AuditBloc extends Bloc<AuditEvent, AuditState> {
  AuditBloc(this._getAuditData) : super(const AuditState()) {
    on<AuditRequested>(_onRequested);
  }

  final GetAuditData _getAuditData;

  Future<void> _onRequested(
    AuditRequested event,
    Emitter<AuditState> emit,
  ) async {
    if (state.status == LoadStatus.loading) return;
    emit(state.copyWith(status: LoadStatus.loading));
    final result = await _getAuditData(NoParams());
    result.fold(
      (failure) =>
          emit(state.copyWith(status: LoadStatus.failure, failure: failure)),
      (data) => emit(state.copyWith(status: LoadStatus.success, data: data)),
    );
  }
}
