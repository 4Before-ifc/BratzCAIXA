import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:bratzcaixa/core/api_client.dart';
import 'package:bratzcaixa/data/models/session.dart';
import 'package:bratzcaixa/data/repositories/auth_repository.dart';
import 'package:bratzcaixa/features/session/session_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MockApiClient extends Mock implements ApiClient {}

void main() {
  const session = Session(
    token: 'tok',
    email: 'a@b.c',
    accountType: 'CAIXA',
    privileges: {'DOWN_STORAGE': true},
    registerNumber: 'CX001',
    operatorName: 'Joana',
  );

  late MockAuthRepository auth;
  late MockApiClient api;
  late StreamController<void> unauthorized;

  setUp(() {
    auth = MockAuthRepository();
    api = MockApiClient();
    unauthorized = StreamController<void>.broadcast();
    when(() => api.unauthorized).thenAnswer((_) => unauthorized.stream);
  });

  tearDown(() => unauthorized.close());

  test('estado inicial é unauthenticated', () {
    expect(SessionBloc(auth, api).state, const SessionState.unauthenticated());
  });

  blocTest<SessionBloc, SessionState>(
    'login com sucesso',
    setUp:
        () => when(
          () => auth.login('a@b.c', 'x'),
        ).thenAnswer((_) async => session),
    build: () => SessionBloc(auth, api),
    act: (bloc) => bloc.add(const SessionLoginRequested('a@b.c', 'x')),
    expect:
        () => [
          const SessionState.loading(),
          const SessionState.authenticated(session),
        ],
  );

  blocTest<SessionBloc, SessionState>(
    'login falho expõe a mensagem da API',
    setUp:
        () => when(
          () => auth.login(any(), any()),
        ).thenThrow(const ApiException(401, 'Credenciais inválidas.')),
    build: () => SessionBloc(auth, api),
    act: (bloc) => bloc.add(const SessionLoginRequested('a@b.c', 'errada')),
    expect:
        () => [
          const SessionState.loading(),
          const SessionState.unauthenticated(error: 'Credenciais inválidas.'),
        ],
  );

  blocTest<SessionBloc, SessionState>(
    '401 do próprio login não vira sessão expirada',
    setUp:
        () => when(() => auth.login(any(), any())).thenAnswer((_) async {
          unauthorized.add(null);
          await Future<void>.delayed(Duration.zero);
          throw const ApiException(401, 'Credenciais inválidas.');
        }),
    build: () => SessionBloc(auth, api),
    act: (bloc) => bloc.add(const SessionLoginRequested('a@b.c', 'errada')),
    expect:
        () => [
          const SessionState.loading(),
          const SessionState.unauthenticated(error: 'Credenciais inválidas.'),
        ],
    verify: (_) => verifyNever(() => auth.logout()),
  );

  blocTest<SessionBloc, SessionState>(
    '401 em qualquer chamada expira a sessão',
    build: () => SessionBloc(auth, api),
    seed: () => const SessionState.authenticated(session),
    act: (_) => unauthorized.add(null),
    expect: () => [const SessionState.unauthenticated()],
    verify: (_) => verify(() => auth.logout()).called(1),
  );

  blocTest<SessionBloc, SessionState>(
    'logout limpa a sessão',
    build: () => SessionBloc(auth, api),
    seed: () => const SessionState.authenticated(session),
    act: (bloc) => bloc.add(const SessionLogoutRequested()),
    expect: () => [const SessionState.unauthenticated()],
    verify: (_) => verify(() => auth.logout()).called(1),
  );
}
