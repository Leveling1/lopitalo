part of 'auth_bloc.dart';

class AuthState extends Equatable {
  const AuthState({
    this.status = LoadStatus.initial,
    this.data,
    this.failure,
    this.start,
    this.startFailure,
    this.signInStatus = LoadStatus.initial,
    this.session,
    this.inviteStatus = LoadStatus.initial,
    this.loginEstablishment,
    this.establishmentFailure,
    this.actionFailure,
  });

  final LoadStatus status;
  final AccessContext? data;
  final Failure? failure;

  /// Où commencer au démarrage (`null` tant que ce n'est pas lu).
  final StartPoint? start;
  final Failure? startFailure;

  /// Avancement de la connexion, de l'activation ou du déverrouillage.
  final LoadStatus signInStatus;

  /// Session ouverte après la connexion.
  final Session? session;

  /// Avancement de la vérification du code d'activation.
  final LoadStatus inviteStatus;

  /// Établissement trouvé avec le code saisi à la connexion.
  final EstablishmentRef? loginEstablishment;
  final Failure? establishmentFailure;

  /// Dernière erreur d'une action (connexion, code, activation…).
  final Failure? actionFailure;

  /// Message à afficher sous le formulaire.
  String? get errorText {
    final f = actionFailure;
    if (f == null) return null;
    if (f is CredentialsFailure && f.remainingAttempts != null) {
      final n = f.remainingAttempts!;
      return '${f.message} Encore $n essai${n > 1 ? 's' : ''}.';
    }
    return f.message;
  }

  AuthState copyWith({
    LoadStatus? status,
    AccessContext? data,
    Failure? failure,
    StartPoint? start,
    Failure? Function()? startFailure,
    LoadStatus? signInStatus,
    Session? session,
    LoadStatus? inviteStatus,
    EstablishmentRef? Function()? loginEstablishment,
    Failure? Function()? establishmentFailure,
    Failure? Function()? actionFailure,
  }) => AuthState(
    status: status ?? this.status,
    data: data ?? this.data,
    failure: failure ?? this.failure,
    start: start ?? this.start,
    startFailure: startFailure != null ? startFailure() : this.startFailure,
    signInStatus: signInStatus ?? this.signInStatus,
    session: session ?? this.session,
    inviteStatus: inviteStatus ?? this.inviteStatus,
    loginEstablishment: loginEstablishment != null
        ? loginEstablishment()
        : this.loginEstablishment,
    establishmentFailure: establishmentFailure != null
        ? establishmentFailure()
        : this.establishmentFailure,
    actionFailure: actionFailure != null ? actionFailure() : this.actionFailure,
  );

  @override
  List<Object?> get props => [
    status,
    data,
    failure,
    start,
    startFailure,
    signInStatus,
    session,
    inviteStatus,
    loginEstablishment,
    establishmentFailure,
    actionFailure,
  ];
}
