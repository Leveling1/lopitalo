import 'package:lopitalo/core/clinical/counted.dart';
import 'dart:convert';
import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import '../../domain/repositories/local_sync_repository.dart';
import '../local_engine/key_agreement.dart';
import '../local_engine/local_sync_engine.dart';
import '../local_engine/transit_cipher.dart';

class LocalSyncRepositoryImpl implements LocalSyncRepository {
  LocalSyncRepositoryImpl(this.engine);
  final LocalSyncEngine engine;

  static const _noPeer =
      'Aucun téléphone trouvé. Mettez les deux téléphones sur le même Wi-Fi '
      '(ou le partage de connexion de l’un d’eux, même sans Internet), ouvrez '
      'Lopitalo sur les deux, puis réessayez.';
  static const _unknownPeer =
      'L’autre téléphone ne vous connaît pas encore. Connectez chacun des '
      'deux une fois à Internet, puis réessayez.';
  static const _refused =
      'L’échange n’a pas abouti. Gardez Lopitalo ouvert sur les deux '
      'téléphones, vérifiez qu’ils sont à la même heure, puis réessayez.';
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
          if (peers.isEmpty) {
            return const Left(LocalSyncFailure(_noPeer));
          }
          var received = 0;
          var done = 0;
          Object? error;
          // Un téléphone parti ou refusé ne doit pas priver les autres.
          for (final peer in peers) {
            try {
              received += await engine.exchange(peer);
              done++;
            } catch (e) {
              error = e;
            }
          }
          if (done == 0) {
            return Left(
              LocalSyncFailure(error is PeerUnknown ? _unknownPeer : _refused),
            );
          }
          return Right(
            LocalSyncResult(
              complete: true,
              message:
                  '${counted(received, 'modification reçue')} · échange terminé',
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
                  ? counted(engine.assembler.received, 'fragment reçu')
                  : counted(received, 'modification reçue'),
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
          'Ce téléphone n’a pas encore partagé avec un collègue. La première '
          'fois, mettez les deux téléphones sur le même Wi-Fi (ou le partage '
          'de connexion de l’un d’eux, même sans Internet) et lancez '
          'l’échange. Les QR marcheront ensuite.',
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
