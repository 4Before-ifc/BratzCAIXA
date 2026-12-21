import 'package:bloc_test/bloc_test.dart';
import 'package:bratzcaixa/app/theme.dart';
import 'package:bratzcaixa/data/repositories/client_repository.dart';
import 'package:bratzcaixa/features/clients/clients_bloc.dart';
import 'package:bratzcaixa/screens/clients_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockClientsBloc extends MockBloc<ClientsEvent, ClientsState>
    implements ClientsBloc {}

void main() {
  late MockClientsBloc bloc;

  setUpAll(() => registerFallbackValue(const ClientsMessageShown()));

  Future<void> abrirDialogo(WidgetTester tester) async {
    bloc = MockClientsBloc();
    when(
      () => bloc.state,
    ).thenReturn(const ClientsState(status: LoadStatus.success));
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      BlocProvider<ClientsBloc>.value(
        value: bloc,
        child: MaterialApp(
          theme: lightTheme,
          home: const Scaffold(body: ClientsPageBody()),
        ),
      ),
    );
    await tester.tap(find.text('+ Novo Cliente'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Nome*'), 'Caio');
    await tester.enterText(
      find.widgetWithText(TextField, 'CPF*'),
      '33333333333',
    );
  }

  Future<void> digitarDesconto(
    WidgetTester tester,
    String categoria,
    String percentual,
  ) async {
    await tester.enterText(
      find.widgetWithText(TextField, 'Categoria (ex: geral)'),
      categoria,
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Porcentagem %'),
      percentual,
    );
  }

  Future<void> adicionar(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.add_circle));
    await tester.pump();
  }

  Future<void> salvar(WidgetTester tester) async {
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
  }

  ClientDraft enviado() {
    final event =
        verify(() => bloc.add(captureAny())).captured.single as ClientCreated;
    return event.draft;
  }

  testWidgets('adicionar dois descontos e salvar envia os dois', (
    tester,
  ) async {
    await abrirDialogo(tester);
    await digitarDesconto(tester, '  Higiene ', '10');
    await adicionar(tester);
    await digitarDesconto(tester, 'geral', '5.5');
    await adicionar(tester);
    expect(find.text('higiene: 10%'), findsOneWidget);
    expect(find.text('geral: 5.5%'), findsOneWidget);

    await salvar(tester);

    expect(enviado().discounts, {'higiene': 10.0, 'geral': 5.5});
  });

  testWidgets('categoria vazia não adiciona e salvar sem desconto envia {}', (
    tester,
  ) async {
    await abrirDialogo(tester);
    await digitarDesconto(tester, '   ', '10');
    await adicionar(tester);
    expect(find.text('Informe a categoria'), findsOneWidget);
    expect(find.byType(Chip), findsNothing);

    await digitarDesconto(tester, '', '');
    await salvar(tester);

    expect(enviado().discounts, isEmpty);
  });

  testWidgets('percentual fora de 0 a 100 não adiciona', (tester) async {
    await abrirDialogo(tester);
    await digitarDesconto(tester, 'geral', '101');
    await adicionar(tester);
    expect(find.text('Informe um número de 0 a 100'), findsOneWidget);
    expect(find.byType(Chip), findsNothing);
  });

  testWidgets('remover um desconto da lista o tira do envio', (tester) async {
    await abrirDialogo(tester);
    await digitarDesconto(tester, 'higiene', '10');
    await adicionar(tester);
    await digitarDesconto(tester, 'geral', '5');
    await adicionar(tester);

    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('desconto-higiene')),
        matching: find.byIcon(Icons.cancel),
      ),
    );
    await tester.pump();
    await salvar(tester);

    expect(enviado().discounts, {'geral': 5.0});
  });

  testWidgets('categoria repetida substitui o percentual anterior', (
    tester,
  ) async {
    await abrirDialogo(tester);
    await digitarDesconto(tester, 'Geral', '5');
    await adicionar(tester);
    await digitarDesconto(tester, ' geral ', '8');
    await adicionar(tester);
    await salvar(tester);

    expect(enviado().discounts, {'geral': 8.0});
  });

  testWidgets('par válido digitado e não adicionado entra ao salvar', (
    tester,
  ) async {
    await abrirDialogo(tester);
    await digitarDesconto(tester, 'higiene', '10');
    await adicionar(tester);
    await digitarDesconto(tester, 'geral', '5');
    await salvar(tester);

    expect(enviado().discounts, {'higiene': 10.0, 'geral': 5.0});
  });
}
