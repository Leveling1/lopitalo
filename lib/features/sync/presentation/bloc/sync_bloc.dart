import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/sync/domain/entities/sync_data.dart';
import 'package:lopitalo/features/sync/domain/usecases/get_sync_data.dart';

part 'sync_event.dart';
part 'sync_state.dart';

/// État des écrans « Synchronisation ».
class SyncBloc extends Bloc<SyncEvent, SyncState> {
  SyncBloc(this._getSyncData) : super(const SyncState()) {
    on<SyncRequested>(_onRequested);
  }

  final GetSyncData _getSyncData;

  Future<void> _onRequested(
    SyncRequested event,
    Emitter<SyncState> emit,
  ) async {
    if (state.status == LoadStatus.loading) return;
    emit(state.copyWith(status: LoadStatus.loading));
    final result = await _getSyncData(NoParams());
    result.fold(
      (failure) =>
          emit(state.copyWith(status: LoadStatus.failure, failure: failure)),
      (data) => emit(state.copyWith(status: LoadStatus.success, data: data)),
    );
  }
}
