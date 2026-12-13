import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/sync/domain/entities/backend_sync.dart';
import 'package:lopitalo/features/sync/domain/repositories/backend_sync_repository.dart';
import 'package:lopitalo/features/sync/domain/usecases/refresh_application_data.dart';
import 'package:lopitalo/features/sync/presentation/bloc/application_refresh_cubit.dart';

class RefreshRepository implements BackendSyncRepository {
  int calls = 0;
  Future<Either<Failure, BackendSyncResult>> Function()? respond;
  @override
  Future<Either<Failure, BackendSyncResult>> synchronize() async {
    calls++;
    return respond?.call() ??
        const Right(BackendSyncResult(sent: 2, received: 3));
  }
}

void main() {
  late RefreshRepository repository;
  late ClinicalContext clinical;
  late ApplicationRefreshCubit cubit;
  setUp(() {
    repository = RefreshRepository();
    clinical = ClinicalContext();
    cubit = ApplicationRefreshCubit(
      RefreshApplicationData(repository, clinical),
    );
  });
  tearDown(() async {
    await cubit.close();
  });
  test(
    'attend le serveur et demande une relecture locale, un seul appel pour deux appuis',
    () async {
      final pending = Completer<Either<Failure, BackendSyncResult>>();
      repository.respond = () => pending.future;
      final change = clinical.changes.firstWhere(
        (e) => e == ClinicalChange.data,
      );
      final first = cubit.refresh();
      final second = cubit.refresh();
      expect(cubit.state.busy, true);
      expect(repository.calls, 1);
      pending.complete(const Right(BackendSyncResult(sent: 2, received: 3)));
      await Future.wait([first, second]);
      await change;
      expect(cubit.state.busy, false);
      expect(cubit.state.message, contains('3 mise(s) à jour'));
    },
  );
  test(
    'hors ligne : recharge le local et conserve un message explicite',
    () async {
      repository.respond = () async =>
          Left(ConnectionFailure(message: 'Connexion indisponible.'));
      final change = clinical.changes.first;
      await cubit.refresh();
      await change;
      expect(
        cubit.state.message,
        contains('données locales restent disponibles'),
      );
    },
  );
  test(
    'distingue zéro changement, absence de configuration et moteur occupé',
    () async {
      repository.respond = () async => const Right(BackendSyncResult());
      await cubit.refresh();
      expect(cubit.state.message, contains('Données à jour'));
      repository.respond = () async => const Right(
        BackendSyncResult(
          skipped: true,
          skipReason: BackendSyncSkipReason.unconfigured,
        ),
      );
      await cubit.refresh();
      expect(cubit.state.message, contains('pas configurée'));
      repository.respond = () async => const Right(
        BackendSyncResult(
          skipped: true,
          skipReason: BackendSyncSkipReason.busy,
        ),
      );
      await cubit.refresh();
      expect(cubit.state.message, contains('déjà en cours'));
    },
  );
}
