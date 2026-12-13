import 'dart:convert';
import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import '../../domain/repositories/local_sync_repository.dart';
import '../local_engine/local_sync_engine.dart';
import '../local_engine/transit_cipher.dart';

class LocalSyncRepositoryImpl implements LocalSyncRepository {
  LocalSyncRepositoryImpl(this.engine);
  final LocalSyncEngine engine;
  @override
  Future<Either<Failure, LocalSyncResult>> execute(
    LocalSyncAction action, {
    String? value,
  }) async {
    if (!engine.supported) {
      return const Left(
        LocalSyncFailure('Partage local indisponible sur le web.'),
      );
    }
    try {
      switch (action) {
        case LocalSyncAction.start:
          await engine.start();
          return const Right(LocalSyncResult());
        case LocalSyncAction.stop:
          await engine.stop();
          return const Right(LocalSyncResult());
        case LocalSyncAction.exchange:
          await engine.start();
          final peers = engine.knownPeers;
          if (peers.isEmpty) throw StateError('Aucun appareil détecté.');
          var received = 0;
          for (final peer in peers) {
            received += await engine.exchange(peer);
          }
          return Right(
            LocalSyncResult(
              complete: true,
              message: '$received modifications reçues · échange terminé',
            ),
          );
        case LocalSyncAction.exportQr:
          return Right(LocalSyncResult(codes: await engine.exportQr()));
        case LocalSyncAction.listAccounts:
          return Right(
            LocalSyncResult(accounts: await engine.enrollment.accounts()),
          );
        case LocalSyncAction.enroll:
          await engine.start();
          final endpoints = await engine.transport.endpoints();
          if (endpoints.isEmpty) {
            throw StateError('Connectez les téléphones au même Wi-Fi.');
          }
          return Right(
            LocalSyncResult(
              codes: [
                await engine.createEnrollment(
                  endpoints.first,
                  accountId: value,
                ),
              ],
              message: 'Enrôlement valable 3 minutes.',
            ),
          );
        case LocalSyncAction.resetScan:
          engine.assembler.reset();
          return const Right(LocalSyncResult());
        case LocalSyncAction.importQr:
          final received = await engine.importQr(value!);
          return Right(
            LocalSyncResult(
              message: received == null
                  ? '${engine.assembler.received} fragments reçus'
                  : '$received modifications reçues',
              complete: received != null,
              enrolled:
                  received != null &&
                  (jsonDecode(value) as Map)['kind'] == 'lopitalo.enroll.v1',
            ),
          );
        case LocalSyncAction.nextQr:
          return const Right(LocalSyncResult());
      }
    } on LocalSharingKeyMissing {
      return const Left(
        LocalSyncFailure(
          'La clé de partage local manque sur ce téléphone. '
          'Un nouvel enrôlement auprès d’un gestionnaire des appareils est nécessaire.',
        ),
      );
    } catch (_) {
      return const Left(
        LocalSyncFailure(
          'Échange impossible. Vérifiez le QR et la connexion locale entre les téléphones, puis réessayez.',
        ),
      );
    }
  }
}

class LocalSyncFailure extends Failure {
  const LocalSyncFailure(this._message);
  final String _message;
  @override
  String get message => _message;
  @override
  List<Object?> get props => [message];
}
