import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/core/usecases/watch_clinical_changes.dart';
import 'package:lopitalo/features/home/domain/entities/home_overview.dart';
import 'package:lopitalo/features/home/domain/usecases/home_usecases.dart';

part 'home_event.dart';
part 'home_state.dart';

/// État de l'écran « Accueil ».
class HomeBloc extends Bloc<HomeEvent, HomeState> {
  HomeBloc({
    required GetHomeOverview getHomeOverview,
    required OpenHomePatient openPatient,
    required CompleteHomeTask completeTask,
    required OpenHomeExam openExam,
    WatchClinicalChanges? watch,
    Duration refreshEvery = const Duration(minutes: 1),
  }) : _getHomeOverview = getHomeOverview,
       _openPatient = openPatient,
       _completeTask = completeTask,
       _openExam = openExam,
       super(const HomeState()) {
    on<HomeRequested>((e, emit) {
      if (e.reset) emit(const HomeState());
      return _load(emit);
    });
    on<HomePatientOpened>(
      (e, emit) => _openPatient((e.patientId, e.admissionId)),
    );
    on<HomeExamOpened>((e, emit) async {
      emit(state.copyWith(examStatus: LoadStatus.loading));
      final result = await _openExam(e.requestId);
      result.fold(
        (failure) => emit(
          state.copyWith(examStatus: LoadStatus.failure, failure: failure),
        ),
        (_) => emit(state.copyWith(examStatus: LoadStatus.success)),
      );
    });
    on<HomeTaskCompleted>((e, emit) => _completeTask(e.taskId));
    _changes = watch
        ?.call({
          ClinicalChange.session,
          ClinicalChange.unit,
          ClinicalChange.data,
        })
        .listen((c) => add(HomeRequested(reset: c == ClinicalChange.session)));
    // Les retards dépendent de l'heure : l'accueil est relu.
    _timer = Timer.periodic(refreshEvery, (_) {
      if (state.data != null) add(const HomeRequested());
    });
  }

  final GetHomeOverview _getHomeOverview;
  final OpenHomePatient _openPatient;
  final CompleteHomeTask _completeTask;
  final OpenHomeExam _openExam;
  StreamSubscription<ClinicalChange>? _changes;
  Timer? _timer;

  Future<void> _load(Emitter<HomeState> emit) async {
    emit(state.copyWith(status: LoadStatus.loading));
    final result = await _getHomeOverview(NoParams());
    result.fold(
      (failure) =>
          emit(state.copyWith(status: LoadStatus.failure, failure: failure)),
      (data) => emit(state.copyWith(status: LoadStatus.success, data: data)),
    );
  }

  @override
  Future<void> close() async {
    _timer?.cancel();
    await _changes?.cancel();
    return super.close();
  }
}
