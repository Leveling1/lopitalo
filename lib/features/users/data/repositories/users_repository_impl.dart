import 'dart:async';
import '../data_sources/local_datasource/invitation_revocations.dart';
import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/exeptions.dart';
import '../data_sources/remote_datasource/users_remote_datasource.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/users/data/data_sources/local_datasource/users_local_datasource.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';
import 'package:lopitalo/features/users/domain/repositories/users_repository.dart';

/// Lit et écrit dans la base locale ; la synchronisation se fait à part.
class UsersRepositoryImpl implements UsersRepository {
  UsersRepositoryImpl(
    this._local, [
    this._remote,
    this.revocations,
    this.synchronize,
  ]);

  /// Envoie le journal : le serveur doit connaître le compte avant que la
  /// personne invitée n'utilise son code, sinon son téléphone est refusé.
  final Future<void> Function()? synchronize;
  final InvitationRevocations? revocations;
  Future<void>? _flushing;
  final UsersRemoteDataSource? _remote;

  final UsersLocalDataSource _local;

  @override
  Future<Either<Failure, StaffData>> getStaffData(String? selectedId) =>
      _guard(() async {
        final data = await _local.readStaff(selectedId);
        unawaited(_flushRevocations().catchError((Object _) {}));
        return data;
      });

  @override
  Future<Either<Failure, IssuedCode>> createAccount(NewStaff staff) =>
      _guard(() => _local.createAccount(staff));

  @override
  Future<Either<Failure, IssuedCode>> issueCode(String accountId) =>
      _guard(() async {
        final issued = await _local.issueCode(accountId);
        await revocations?.add(accountId);
        return issued;
      });

  @override
  Future<Either<Failure, IssuedCode>> publishInvitation(IssuedCode issued) =>
      _guard(() => _publish(issued));

  Future<IssuedCode> _publish(IssuedCode issued) async {
    if (_remote == null) return issued;
    try {
      await _flushRevocations();
      await synchronize?.call().catchError((Object _) {});
      final snapshot = await _local.invitationSnapshot(issued.accountId);
      await _remote.publishInvitation(issued.code, issued.expiresAt, snapshot);
      return issued.withPublication(published: true);
    } on ConnectionExeption catch (error) {
      return issued.withPublication(published: false, error: error.message);
    }
  }

  @override
  Future<Either<Failure, Unit>> setSuspended(
    String accountId,
    bool suspended,
  ) => _guard(() async {
    if (suspended) await revocations?.add(accountId);
    await _local.setSuspended(accountId, suspended);
    unawaited(_flushRevocations().catchError((Object _) {}));
    return unit;
  });

  @override
  Future<Either<Failure, Unit>> updateAssignment(StaffAssignment assignment) =>
      _guard(() async {
        await _local.updateAssignment(assignment);
        return unit;
      });

  Future<void> _flushRevocations() {
    final current = _flushing;
    if (current != null) return current;
    return _flushing = _sendRevocations().whenComplete(() => _flushing = null);
  }

  Future<void> _sendRevocations() async {
    if (_remote == null || revocations == null) return;
    for (final id in await revocations!.read()) {
      await _remote.revokeInvitation(id);
      await revocations!.remove(id);
    }
  }

  static Future<Either<Failure, T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Right(await run());
    } on ConnectionExeption catch (e) {
      return Left(ConnectionFailure(message: e.message));
    } on StaffActionException catch (e) {
      return Left(ValidationFailure(e.message));
    } catch (_) {
      return const Left(StorageFailure());
    }
  }
}
