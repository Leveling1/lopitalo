import 'dart:async';

import 'package:dartz/dartz.dart' show Either, Unit;
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/watch_clinical_changes.dart';
import 'package:lopitalo/features/alerts/domain/entities/alerts_data.dart';
import 'package:lopitalo/features/alerts/domain/repositories/alerts_repository.dart';
import 'package:lopitalo/features/alerts/domain/usecases/alerts_usecases.dart';

part 'alerts_event.dart';
part 'alerts_state.dart';

/// État des écrans « Alertes ».
class AlertsBloc extends Bloc<AlertsEvent, AlertsState> {
  AlertsBloc({
    required GetAlertsData getAlertsData,
    required MarkAlertSeen markSeen,
    required OpenAlert openAlert,
    required ReceiveUrgentExam receiveExam,
    required SnoozeAlert snooze,
    required CreateReminder createReminder,
    required SetAlertRule setRule,
    WatchClinicalChanges? watch,
    ResolveReminderTime? resolveTime,
    Duration refreshEvery = const Duration(minutes: 1),
  }) : _getAlertsData = getAlertsData,
       _markSeen = markSeen,
       _openAlert = openAlert,
       _receiveExam = receiveExam,
       _snooze = snooze,
       _createReminder = createReminder,
       _setRule = setRule,
       super(const AlertsState()) {
    on<AlertsRequested>((e, emit) {
      if (e.reset) {
        _hospital = false;
        emit(const AlertsState());
      }
      if (e.hospital != null) {
        _hospital = e.hospital!;
        emit(state.copyWith(showHandled: false));
      }
      return _load(emit);
    });
    on<AlertsTabChanged>(
      (e, emit) => emit(state.copyWith(showHandled: e.handled)),
    );
    on<AlertSelected>((e, emit) async {
      emit(state.copyWith(selectedId: () => e.alert.id));
      await _openAlert(e.alert);
      await _load(emit);
    });
    on<AlertSeen>((e, emit) => _act(emit, () => _markSeen(e.alert)));
    on<AlertExamReceived>(
      (e, emit) => _act(emit, () => _receiveExam(e.reminder)),
    );
    on<AlertSnoozed>(
      (e, emit) => _act(emit, () => _snooze((e.alertId, e.minutes))),
    );
    on<AlertReminderCreated>(
      (e, emit) => _act(emit, () => _createReminder(e.reminder)),
    );
    on<AlertReminderStarted>(
      (e, emit) => emit(
        state.copyWith(
          draft: const ReminderDraft(),
          actionStatus: LoadStatus.initial,
        ),
      ),
    );
    on<AlertReminderDraftChanged>(
      (e, emit) => emit(state.copyWith(draft: state.draft.changed(e))),
    );
    on<AlertReminderTimeChosen>((e, emit) async {
      final result = await (resolveTime ?? ResolveReminderTime())((
        e.hour,
        e.minute,
      ));
      result.fold(
        (_) {},
        (time) => emit(state.copyWith(draft: state.draft.at(time))),
      );
    });
    on<AlertReminderSubmitted>((e, emit) {
      final data = state.data;
      if (data == null) return null;
      final draft = state.draft;
      const repeatMinutes = <int?>[null, 240, 720];
      return _act(
        emit,
        () => _createReminder(
          NewReminder(
            text: draft.text,
            admissionId: draft.admissionId ?? data.openAdmissionId,
            dueAt: draft.customTime ?? data.newWhenTimes[draft.when],
            repeatMin: repeatMinutes[draft.repeat],
            recipient: ReminderRecipient.values[draft.recipient],
          ),
        ),
      );
    });
    on<AlertRuleToggled>((e, emit) => _act(emit, () => _setRule(e.setting)));
    _changes = watch
        ?.call({
          ClinicalChange.session,
          ClinicalChange.unit,
          ClinicalChange.patient,
          ClinicalChange.data,
        })
        .listen(
          (c) => add(AlertsRequested(reset: c == ClinicalChange.session)),
        );
    // Les alertes dépendent de l'heure : elles sont recalculées.
    _timer = Timer.periodic(refreshEvery, (_) {
      if (state.data != null) add(const AlertsRequested());
    });
  }

  bool _hospital = false;
  final GetAlertsData _getAlertsData;
  final MarkAlertSeen _markSeen;
  final OpenAlert _openAlert;
  final ReceiveUrgentExam _receiveExam;
  final SnoozeAlert _snooze;
  final CreateReminder _createReminder;
  final SetAlertRule _setRule;
  StreamSubscription<ClinicalChange>? _changes;
  Timer? _timer;

  int _loadVersion = 0;

  Future<void> _load(Emitter<AlertsState> emit) async {
    final version = ++_loadVersion;
    emit(state.copyWith(status: LoadStatus.loading));
    final result = await _getAlertsData(state.selectedId, hospital: _hospital);
    if (version != _loadVersion || emit.isDone) return;
    result.fold(
      (failure) =>
          emit(state.copyWith(status: LoadStatus.failure, failure: failure)),
      (data) => emit(
        state.copyWith(
          status: LoadStatus.success,
          data: data,
          selectedId: () => data.detail?.alert.id,
        ),
      ),
    );
  }

  Future<void> _act(
    Emitter<AlertsState> emit,
    Future<Either<Failure, Unit>> Function() run,
  ) async {
    if (state.actionStatus == LoadStatus.loading) return;
    emit(
      state.copyWith(
        actionStatus: LoadStatus.loading,
        actionFailure: () => null,
      ),
    );
    final result = await run();
    final failure = result.fold((f) => f, (_) => null);
    if (failure != null) {
      emit(
        state.copyWith(
          actionStatus: LoadStatus.failure,
          actionFailure: () => failure,
        ),
      );
      return;
    }
    await _load(emit);
    emit(state.copyWith(actionStatus: LoadStatus.success));
  }

  @override
  Future<void> close() async {
    _timer?.cancel();
    await _changes?.cancel();
    return super.close();
  }
}
