import 'dart:async';

import 'package:bratzcaixa/core/api_client.dart';
import 'package:bratzcaixa/data/models/session.dart';
import 'package:bratzcaixa/data/repositories/auth_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// ---------------------------------------------------------------- eventos

sealed class SessionEvent extends Equatable {
  const SessionEvent();

  @override
  List<Object?> get props => [];
}

final class SessionLoginRequested extends SessionEvent {
  const SessionLoginRequested(this.email, this.password);

  final String email;
  final String password;

  @override
  List<Object?> get props => [email, password];
}

final class SessionLogoutRequested extends SessionEvent {
  const SessionLogoutRequested();
}

/// A API respondeu 401 em alguma chamada.
final class SessionExpired extends SessionEvent {
  const SessionExpired();
}

// ----------------------------------------------------------------- estado

enum SessionStatus { unauthenticated, loading, authenticated }

class SessionState extends Equatable {
  const SessionState._(this.status, {this.session, this.error});

  const SessionState.unauthenticated({String? error})
    : this._(SessionStatus.unauthenticated, error: error);

  const SessionState.loading() : this._(SessionStatus.loading);

  const SessionState.authenticated(Session session)
    : this._(SessionStatus.authenticated, session: session);

  final SessionStatus status;

  /// Usuário logado. É a única fonte desse dado no app.
  final Session? session;
  final String? error;

  @override
  List<Object?> get props => [status, session, error];
}

// ------------------------------------------------------------------- bloc

class SessionBloc extends Bloc<SessionEvent, SessionState> {
  SessionBloc(this._auth, ApiClient api)
    : super(const SessionState.unauthenticated()) {
    on<SessionLoginRequested>(_onLogin);
    on<SessionLogoutRequested>(_onLogout);
    on<SessionExpired>(_onExpired);
    _unauthorized = api.unauthorized.listen((_) => add(const SessionExpired()));
  }

  static const String unexpectedError = 'Erro inesperado ao fazer login.';

  final AuthRepository _auth;
  late final StreamSubscription<void> _unauthorized;

  Future<void> _onLogin(
    SessionLoginRequested event,
    Emitter<SessionState> emit,
  ) async {
    emit(const SessionState.loading());
    try {
      final session = await _auth.login(event.email, event.password);
      emit(SessionState.authenticated(session));
    } on ApiException catch (e) {
      emit(SessionState.unauthenticated(error: e.message));
    } catch (_) {
      emit(const SessionState.unauthenticated(error: unexpectedError));
    }
  }

  void _onLogout(SessionLogoutRequested event, Emitter<SessionState> emit) {
    _auth.logout();
    emit(const SessionState.unauthenticated());
  }

  /// Só uma sessão ativa expira: o 401 de um login errado é tratado em
  /// [_onLogin].
  void _onExpired(SessionExpired event, Emitter<SessionState> emit) {
    if (state.status != SessionStatus.authenticated) return;
    _auth.logout();
    emit(const SessionState.unauthenticated());
  }

  @override
  Future<void> close() {
    _unauthorized.cancel();
    return super.close();
  }
}
