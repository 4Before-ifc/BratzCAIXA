import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:bratzcaixa/app/app.dart';
import 'package:bratzcaixa/data/models/session.dart';
import 'package:bratzcaixa/features/session/session_bloc.dart';
import 'package:bratzcaixa/screens/home_screen.dart';
import 'package:bratzcaixa/screens/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class MockSessionBloc extends MockBloc<SessionEvent, SessionState>
    implements SessionBloc {}

void main() {
  const session = Session(token: 't', email: 'a@b.c', accountType: 'CAIXA');

  testWidgets('login leva ao dashboard e sessão expirada volta ao login', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final bloc = MockSessionBloc();
    final states = StreamController<SessionState>();
    addTearDown(states.close);
    whenListen(
      bloc,
      states.stream,
      initialState: const SessionState.unauthenticated(),
    );

    await tester.pumpWidget(
      BlocProvider<SessionBloc>.value(value: bloc, child: const BratzApp()),
    );
    expect(find.byType(LoginScreen), findsOneWidget);

    // Login falho não navega.
    states.add(const SessionState.loading());
    states.add(
      const SessionState.unauthenticated(error: 'Credenciais inválidas.'),
    );
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);

    states.add(const SessionState.authenticated(session));
    await tester.pumpAndSettle();
    expect(find.byType(DashboardPage), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);

    states.add(const SessionState.unauthenticated());
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(DashboardPage), findsNothing);
  });
}
