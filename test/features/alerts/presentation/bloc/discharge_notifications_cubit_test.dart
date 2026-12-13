import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/watch_clinical_changes.dart';
import 'package:lopitalo/features/alerts/domain/repositories/discharge_notifications_repository.dart';
import 'package:lopitalo/features/alerts/domain/usecases/reconcile_discharge_notifications.dart';
import 'package:lopitalo/features/alerts/presentation/bloc/discharge_notifications_cubit.dart';

class _Repository implements DischargeNotificationsRepository {
  int calls = 0;
  Completer<void>? gate;
  @override
  Future<Either<Failure, Unit>> reconcile() async {
    calls++;
    await gate?.future;
    return const Right(unit);
  }
}

void main() {
  test(
    'démarrage et données : traitement sérialisé, abonnements libérés',
    () async {
      final context = ClinicalContext();
      final repository = _Repository()..gate = Completer<void>();
      final cubit = DischargeNotificationsCubit(
        ReconcileDischargeNotifications(repository),
        WatchClinicalChanges(context),
        refreshEvery: const Duration(days: 1),
      );
      expect(repository.calls, 1);
      context.notify(ClinicalChange.data);
      context.notify(ClinicalChange.session);
      await Future<void>.delayed(Duration.zero);
      expect(repository.calls, 1);
      repository.gate!.complete();
      await Future<void>.delayed(Duration.zero);
      expect(repository.calls, 2);
      await cubit.close();
      context.notify(ClinicalChange.data);
      await Future<void>.delayed(Duration.zero);
      expect(repository.calls, 2);
    },
  );
}
