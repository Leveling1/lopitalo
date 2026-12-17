import 'package:dartz/dartz.dart' show Either;
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/access/password_policy.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/auth/domain/entities/access_context.dart';
import 'package:lopitalo/features/auth/domain/entities/start_point.dart';
import 'package:lopitalo/features/auth/domain/usecases/activate_account.dart';
import 'package:lopitalo/features/auth/domain/usecases/check_establishment_code.dart';
import 'package:lopitalo/features/auth/domain/usecases/check_invite_code.dart';
import 'package:lopitalo/features/auth/domain/usecases/get_access_context.dart';
import 'package:lopitalo/features/auth/domain/usecases/get_current_session.dart';
import 'package:lopitalo/features/auth/domain/usecases/get_start_point.dart';
import 'package:lopitalo/features/auth/domain/usecases/sign_in.dart';
import 'package:lopitalo/features/auth/domain/usecases/unlock_session.dart';

part 'auth_event.dart';
part 'auth_state.dart';

/// État des écrans « Accès ».
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({
    required GetAccessContext getAccessContext,
    required GetStartPoint getStartPoint,
    required GetCurrentSession getCurrentSession,
    required SignIn signIn,
    required CheckEstablishmentCode checkEstablishment,
    required CheckInviteCode checkInvite,
    required ActivateAccount activate,
    required UnlockSession unlock,
  }) : _getAccessContext = getAccessContext,
       _getStartPoint = getStartPoint,
       _getCurrentSession = getCurrentSession,
       _signIn = signIn,
       _checkEstablishment = checkEstablishment,
       _checkInvite = checkInvite,
       _activate = activate,
       _unlock = unlock,
       super(const AuthState()) {
    on<AuthRequested>(_onRequested);
    on<AuthStartRequested>(_onStart);
    on<AuthSignInRequested>(_onSignIn);
    on<AuthEstablishmentCodeChanged>(_onEstablishmentCode);
    on<AuthInviteSubmitted>(_onInvite);
    on<AuthInviteChanged>((event, emit) async {
      _inviteRun++;
      _inviteCode = event.code;
      emit(
        state.copyWith(
          data: state.data?.withInvite(null),
          inviteStatus: LoadStatus.initial,
          actionFailure: () => null,
        ),
      );
      if (event.code.length == CheckInviteCode.codeLength) {
        await _onInvite(AuthInviteSubmitted(event.code), emit);
      }
    });
    on<AuthInviteRetried>(
      (event, emit) => _onInvite(AuthInviteSubmitted(_inviteCode), emit),
    );
    on<AuthNewPasswordChanged>(_onNewPassword);
    on<AuthActivationRequested>(_onActivate);
    on<AuthUnlockRequested>(_onUnlock);
  }

  final GetAccessContext _getAccessContext;
  final GetStartPoint _getStartPoint;
  final GetCurrentSession _getCurrentSession;
  final SignIn _signIn;
  final CheckEstablishmentCode _checkEstablishment;
  int _establishmentRun = 0;
  final CheckInviteCode _checkInvite;
  final ActivateAccount _activate;
  final UnlockSession _unlock;
  int _inviteRun = 0;
  String _inviteCode = '';

  Future<void> _onRequested(
    AuthRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state.status == LoadStatus.loading) return;
    emit(state.copyWith(status: LoadStatus.loading));
    final result = await _getAccessContext(NoParams());
    result.fold(
      (failure) =>
          emit(state.copyWith(status: LoadStatus.failure, failure: failure)),
      (data) => emit(
        state.copyWith(
          status: LoadStatus.success,
          data: data.withInvite(state.data?.invitedAccount),
        ),
      ),
    );
  }

  Future<void> _onStart(
    AuthStartRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(startFailure: () => null));
    final result = await _getStartPoint(NoParams());
    final failure = result.fold((f) => f, (_) => null);
    if (failure != null) {
      if (failure is AccessRevokedFailure ||
          failure is DeviceWipedFailure ||
          failure is AuthorizationFailure) {
        emit(state.copyWith(start: StartPoint.signIn));
        add(const AuthRequested());
      } else {
        emit(state.copyWith(startFailure: () => failure));
      }
      return;
    }
    var start = result.getOrElse(() => StartPoint.signIn);
    Session? session;
    if (start == StartPoint.home) {
      final current = await _getCurrentSession(NoParams());
      final failure = current.fold((f) => f, (_) => null);
      if (failure != null) {
        if (failure is AccessRevokedFailure ||
            failure is DeviceWipedFailure ||
            failure is AuthorizationFailure) {
          start = StartPoint.signIn;
        } else {
          emit(state.copyWith(startFailure: () => failure));
          return;
        }
      }
      session = current.fold((_) => null, (s) => s);
    }
    emit(state.copyWith(start: start, session: session));
    add(const AuthRequested());
  }

  Future<void> _onSignIn(AuthSignInRequested event, Emitter<AuthState> emit) =>
      _openSession(
        emit,
        () => _signIn(
          SignInParams(
            event.identifier,
            event.password,
            establishmentCode: event.establishmentCode,
          ),
        ),
      );

  /// Code saisi caractère par caractère : vérifié dès qu'il est complet.
  Future<void> _onEstablishmentCode(
    AuthEstablishmentCodeChanged event,
    Emitter<AuthState> emit,
  ) async {
    final run = ++_establishmentRun;
    emit(
      state.copyWith(
        loginEstablishment: () => null,
        establishmentFailure: () => null,
        actionFailure: () => null,
      ),
    );
    if (event.code.length < CheckEstablishmentCode.codeLength) return;
    final result = await _checkEstablishment(event.code);
    if (run != _establishmentRun) return;
    result.fold(
      (failure) => emit(state.copyWith(establishmentFailure: () => failure)),
      (found) => emit(state.copyWith(loginEstablishment: () => found)),
    );
  }

  Future<void> _onUnlock(AuthUnlockRequested event, Emitter<AuthState> emit) =>
      _openSession(emit, () => _unlock(NoParams()));

  Future<void> _onInvite(
    AuthInviteSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    final run = ++_inviteRun;
    _inviteCode = event.code;
    emit(
      state.copyWith(
        data: state.data?.withInvite(null),
        inviteStatus: LoadStatus.loading,
        actionFailure: () => null,
      ),
    );
    if (state.data == null) {
      final access = await _getAccessContext(NoParams());
      if (run != _inviteRun) return;
      final data = access.toOption().toNullable();
      if (data != null) emit(state.copyWith(data: data));
    }
    final result = await _checkInvite(event.code);
    if (run != _inviteRun) return;
    result.fold(
      (failure) => emit(
        state.copyWith(
          inviteStatus: LoadStatus.failure,
          actionFailure: () => failure,
        ),
      ),
      (account) => emit(
        state.copyWith(
          inviteStatus: LoadStatus.success,
          data: state.data?.withInvite(account),
        ),
      ),
    );
  }

  void _onNewPassword(AuthNewPasswordChanged event, Emitter<AuthState> emit) {
    final data = state.data;
    if (data == null) return;
    final rules = PasswordPolicy.check(
      event.password,
      identifier: data.invitedAccount?.identifier,
    );
    emit(
      state.copyWith(
        data: data.withRules([
          for (final r in rules) PasswordRule(r.label, met: r.met),
        ]),
      ),
    );
  }

  Future<void> _onActivate(
    AuthActivationRequested event,
    Emitter<AuthState> emit,
  ) async {
    final invited = state.data?.invitedAccount;
    if (invited == null) {
      emit(
        state.copyWith(
          actionFailure: () =>
              const ValidationFailure("Saisissez d'abord votre code."),
        ),
      );
      return;
    }
    await _openSession(
      emit,
      () => _activate(
        ActivationParams(
          identifier: invited.identifier,
          code: invited.inviteCode,
          password: event.password,
          confirmation: event.confirmation,
        ),
      ),
    );
  }

  Future<void> _openSession(
    Emitter<AuthState> emit,
    Future<Either<Failure, Session>> Function() run,
  ) async {
    if (state.signInStatus == LoadStatus.loading) return;
    emit(
      state.copyWith(
        signInStatus: LoadStatus.loading,
        actionFailure: () => null,
      ),
    );
    final result = await run();
    result.fold(
      (failure) => emit(
        state.copyWith(
          signInStatus: LoadStatus.failure,
          actionFailure: () => failure,
        ),
      ),
      (session) => emit(
        state.copyWith(signInStatus: LoadStatus.success, session: session),
      ),
    );
    // Données de l'appareil effacées : les écrans d'accès sont à relire.
    if (result.isLeft()) {
      final failure = result.swap().getOrElse(() => const StorageFailure());
      if (failure is DeviceWipedFailure || failure is AccessRevokedFailure) {
        add(const AuthRequested());
      }
    }
  }
}
