import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/home/domain/entities/home_overview.dart';
import 'package:lopitalo/features/home/domain/usecases/get_home_overview.dart';

part 'home_event.dart';
part 'home_state.dart';

/// État des écrans « Accueil ».
class HomeBloc extends Bloc<HomeEvent, HomeState> {
  HomeBloc(this._getHomeOverview) : super(const HomeState()) {
    on<HomeRequested>(_onRequested);
  }

  final GetHomeOverview _getHomeOverview;

  Future<void> _onRequested(
    HomeRequested event,
    Emitter<HomeState> emit,
  ) async {
    if (state.status == LoadStatus.loading) return;
    emit(state.copyWith(status: LoadStatus.loading));
    final result = await _getHomeOverview(NoParams());
    result.fold(
      (failure) =>
          emit(state.copyWith(status: LoadStatus.failure, failure: failure)),
      (data) => emit(state.copyWith(status: LoadStatus.success, data: data)),
    );
  }
}
