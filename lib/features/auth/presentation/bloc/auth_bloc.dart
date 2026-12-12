import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/auth/domain/entities/access_context.dart';
import 'package:lopitalo/features/auth/domain/usecases/get_access_context.dart';
import 'package:lopitalo/features/auth/domain/usecases/sign_in.dart';

part 'auth_event.dart';
part 'auth_state.dart';

/// État des écrans « Accès ».
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._getAccessContext, this._signIn) : super(const AuthState()) {
    on<AuthRequested>(_onRequested);
    on<AuthSignInRequested>(_onSignIn);
  }

  final GetAccessContext _getAccessContext;
  final SignIn _signIn;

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
      (data) => emit(state.copyWith(status: LoadStatus.success, data: data)),
    );
  }

  Future<void> _onSignIn(
    AuthSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(signInStatus: LoadStatus.loading));
    final result = await _signIn(event.identifier);
    result.fold(
      (failure) => emit(
        state.copyWith(signInStatus: LoadStatus.failure, failure: failure),
      ),
      (session) => emit(
        state.copyWith(signInStatus: LoadStatus.success, session: session),
      ),
    );
  }
}
