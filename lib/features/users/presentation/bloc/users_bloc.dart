import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';
import 'package:lopitalo/features/users/domain/usecases/get_staff_data.dart';

part 'users_event.dart';
part 'users_state.dart';

/// État des écrans « Personnel ».
class UsersBloc extends Bloc<UsersEvent, UsersState> {
  UsersBloc(this._getStaffData) : super(const UsersState()) {
    on<UsersRequested>(_onRequested);
  }

  final GetStaffData _getStaffData;

  Future<void> _onRequested(
    UsersRequested event,
    Emitter<UsersState> emit,
  ) async {
    if (state.status == LoadStatus.loading) return;
    emit(state.copyWith(status: LoadStatus.loading));
    final result = await _getStaffData(NoParams());
    result.fold(
      (failure) =>
          emit(state.copyWith(status: LoadStatus.failure, failure: failure)),
      (data) => emit(state.copyWith(status: LoadStatus.success, data: data)),
    );
  }
}
