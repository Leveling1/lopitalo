import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/exeptions.dart';
import 'package:lopitalo/core/errors/failure.dart';
import '../../domain/entities/registration_draft.dart';
import '../../domain/repositories/registration_store.dart';
import '../data_sources/local_datasource/establishment_local_datasource.dart';
import '../data_sources/remote_datasource/establishment_remote_datasource.dart';

class RegistrationStoreImpl implements RegistrationStore {
  RegistrationStoreImpl(this.local, this.remote);
  final EstablishmentLocalDataSource local;
  final EstablishmentRemoteDataSource remote;
  @override
  Future<Either<Failure, void>> save(RegistrationDraft draft) =>
      _guard(() => local.save(draft));
  @override
  Future<Either<Failure, bool>> submit(
    RegistrationDraft draft,
    String password,
  ) => _guard(() async {
    await local.save(draft);
    return remote.submit(draft, password);
  });
  @override
  Future<Either<Failure, void>> verify(RegistrationDraft draft, String code) =>
      _guard(() async {
        await remote.verify(draft, code);
        await local.save(draft);
      });
  @override
  Future<Either<Failure, void>> resend(String email) =>
      _guard(() => remote.resend(email));
  Future<Either<Failure, T>> _guard<T>(Future<T> Function() action) async {
    try {
      return Right(await action());
    } on ConnectionExeption catch (error) {
      return Left(ConnectionFailure(message: error.message));
    } catch (_) {
      return Left(
        ConnectionFailure(
          message:
              'Enregistrement impossible. Vérifiez la connexion, les informations saisies ou le code reçu, puis réessayez. Votre brouillon est conservé.',
        ),
      );
    }
  }
}
