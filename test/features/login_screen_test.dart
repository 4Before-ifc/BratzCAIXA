import 'package:bloc_test/bloc_test.dart';
import 'package:bratzcaixa/features/session/session_bloc.dart';
import 'package:bratzcaixa/screens/home_screen.dart';
import 'package:bratzcaixa/screens/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockSessionBloc extends MockBloc<SessionEvent, SessionState>
    implements SessionBloc {}

void main() {
  late MockSessionBloc bloc;

  setUp(() {
    bloc = MockSessionBloc();
    when(() => bloc.state).thenReturn(const SessionState.unauthenticated());
  });

  Widget wrap(Widget child) => BlocProvider<SessionBloc>.value(
    value: bloc,
    child: MaterialApp(home: child),
  );

  void useDesktopSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  testWidgets('login dispara o evento com email e senha', (tester) async {
    useDesktopSize(tester);
    await tester.pumpWidget(wrap(const LoginScreen()));

    await tester.enterText(find.widgetWithText(TextField, 'Email'), 'a@b.c');
    await tester.enterText(find.widgetWithText(TextField, 'Senha'), 'x');
    await tester.tap(find.text('Entrar'));

    verify(() => bloc.add(const SessionLoginRequested('a@b.c', 'x'))).called(1);
  });

  testWidgets('login mostra carregando', (tester) async {
    useDesktopSize(tester);
    when(() => bloc.state).thenReturn(const SessionState.loading());
    await tester.pumpWidget(wrap(const LoginScreen()));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Entrar'), findsNothing);
  });

  testWidgets('login mostra o erro do estado', (tester) async {
    useDesktopSize(tester);
    whenListen(
      bloc,
      Stream.fromIterable([
        const SessionState.loading(),
        const SessionState.unauthenticated(error: 'Credenciais inválidas.'),
      ]),
      initialState: const SessionState.unauthenticated(),
    );
    await tester.pumpWidget(wrap(const LoginScreen()));
    await tester.pump();
    await tester.pump();

    expect(find.text('Credenciais inválidas.'), findsOneWidget);
  });

  testWidgets('dashboard monta sem erro de layout', (tester) async {
    useDesktopSize(tester);
    await tester.pumpWidget(const MaterialApp(home: DashboardPage()));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Sistema'), findsOneWidget);
  });

  testWidgets('dashboard navega pelas rotas nomeadas', (tester) async {
    useDesktopSize(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: const DashboardPage(),
        routes: {
          '/system': (_) => const Text('rota system'),
          '/products': (_) => const Text('rota products'),
        },
      ),
    );

    await tester.tap(find.text('Sistema'));
    await tester.pumpAndSettle();
    expect(find.text('rota system'), findsOneWidget);
  });
}
