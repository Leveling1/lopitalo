import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import '../../domain/entities/backend_sync.dart';
import '../../domain/usecases/refresh_application_data.dart';

class ApplicationRefreshState extends Equatable {
  const ApplicationRefreshState({
    this.busy = false,
    this.message = 'Actualiser les données',
  });
  final bool busy;
  final String message;
  @override
  List<Object?> get props => [busy, message];
}

class ApplicationRefreshCubit extends Cubit<ApplicationRefreshState> {
  ApplicationRefreshCubit(this.refreshData)
    : super(const ApplicationRefreshState());
  final RefreshApplicationData refreshData;
  Future<void>? _active;

  Future<void> refresh() =>
      _active ??= _refresh().whenComplete(() => _active = null);

  Future<void> _refresh() async {
    emit(
      const ApplicationRefreshState(
        busy: true,
        message: 'Envoi et réception des modifications…',
      ),
    );
    final result = await refreshData(NoParams());
    if (isClosed) return;
    emit(
      ApplicationRefreshState(
        message: result.fold(
          (failure) =>
              '${failure.message} Les données locales restent disponibles.',
          (value) {
            if (value.skipped) {
              return value.skipReason == BackendSyncSkipReason.unconfigured
                  ? 'La connexion au serveur n’est pas configurée dans cette version.'
                  : 'Synchronisation indisponible ou déjà en cours. Réessayez dans quelques instants.';
            }
            if (value.sent == 0 && value.received == 0) {
              return 'Données à jour. Aucune nouvelle modification reçue.';
            }
            return '${value.sent} modification(s) envoyée(s), ${value.received} mise(s) à jour reçue(s).'
                '${value.hasMore ? ' La synchronisation se poursuit en arrière-plan.' : ''}';
          },
        ),
      ),
    );
  }
}
