import 'package:bloc_test/bloc_test.dart';
import 'package:bratzcaixa/app/theme.dart';
import 'package:bratzcaixa/data/models/cart_item.dart';
import 'package:bratzcaixa/data/models/sale.dart';
import 'package:bratzcaixa/features/caixa/caixa_bloc.dart';
import 'package:bratzcaixa/screens/system_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'fixtures.dart';

class MockCaixaBloc extends MockBloc<CaixaEvent, CaixaState>
    implements CaixaBloc {}

void main() {
  late MockCaixaBloc bloc;

  setUpAll(() => registerFallbackValue(const CaixaMessageShown()));
  setUp(() => bloc = MockCaixaBloc());

  Future<void> pumpScreen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      BlocProvider<CaixaBloc>.value(
        value: bloc,
        child: MaterialApp(
          theme: lightTheme,
          // A fonte de teste desenha cada letra com 1em de largura; reduzir a
          // escala evita estouros de layout que não existem com a Roboto.
          builder:
              (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(0.5)),
                child: child!,
              ),
          home: const SystemView(),
        ),
      ),
    );
  }

  testWidgets('tela mostra os totais do estado', (tester) async {
    when(
      () => bloc.state,
    ).thenReturn(const CaixaState(cart: carrinho, client: cliente));
    await pumpScreen(tester);

    expect(find.text('R\$ 31.57'), findsOneWidget);
    expect(find.text('R\$ 35.97'), findsOneWidget);
    expect(find.text('- R\$ 4.40'), findsOneWidget);
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('Shampoo'), findsOneWidget);
    expect(find.text('25.98'), findsOneWidget);
  });

  testWidgets('durante o envio os controles do carrinho ficam desabilitados', (
    tester,
  ) async {
    when(() => bloc.state).thenReturn(
      const CaixaState(cart: carrinho, client: cliente, submitting: true),
    );
    await pumpScreen(tester);

    final fields = tester.widgetList<TextField>(find.byType(TextField));
    expect(fields, isNotEmpty);
    expect(fields.every((f) => f.enabled == false), isTrue);
    final buttons = tester.widgetList<ButtonStyleButton>(
      find.byType(ButtonStyleButton),
    );
    expect(buttons.every((b) => b.onPressed == null), isTrue);
    final deletes = tester.widgetList<IconButton>(
      find.widgetWithIcon(IconButton, Icons.delete_outline),
    );
    expect(deletes.length, 2);
    expect(deletes.every((b) => b.onPressed == null), isTrue);
  });

  testWidgets('recebido e troco mostram o resultado da API', (tester) async {
    when(() => bloc.state).thenReturn(
      const CaixaState(
        lastResult: SaleResult(
          sellId: 'x',
          subtotalCents: 3597,
          discountCents: 440,
          totalCents: 3157,
          receivedCents: 5000,
          changeCents: 1843,
        ),
      ),
    );
    await pumpScreen(tester);

    expect(find.text('R\$ 50.00'), findsOneWidget);
    expect(find.text('R\$ 18.43'), findsOneWidget);
  });

  testWidgets('depois da venda os totais são os devolvidos pela API', (
    tester,
  ) async {
    when(() => bloc.state).thenReturn(
      const CaixaState(
        lastResult: SaleResult(
          sellId: 'x',
          subtotalCents: 4200,
          discountCents: 210,
          totalCents: 3990,
          receivedCents: 5000,
          changeCents: 1010,
        ),
      ),
    );
    await pumpScreen(tester);

    expect(find.text('R\$ 42.00'), findsOneWidget);
    expect(find.text('- R\$ 2.10'), findsOneWidget);
    expect(find.text('R\$ 39.90'), findsOneWidget);
  });

  testWidgets('carrinho novo volta aos totais locais', (tester) async {
    when(() => bloc.state).thenReturn(
      const CaixaState(
        cart: [CartItem(product: coca, quantity: 1)],
        lastResult: SaleResult(
          sellId: 'x',
          subtotalCents: 4200,
          discountCents: 210,
          totalCents: 3990,
        ),
      ),
    );
    await pumpScreen(tester);

    expect(find.text('R\$ 42.00'), findsNothing);
    expect(find.text('R\$ 9.99'), findsWidgets);
  });

  testWidgets('mensagem do estado aparece para o operador', (tester) async {
    whenListen(
      bloc,
      Stream.fromIterable([
        const CaixaState(
          cart: carrinho,
          message: CaixaMessage.error('Não foi possível conectar à API.'),
        ),
      ]),
      initialState: const CaixaState(cart: carrinho),
    );
    await pumpScreen(tester);
    await tester.pump();

    expect(find.text('Não foi possível conectar à API.'), findsOneWidget);
    verify(() => bloc.add(const CaixaMessageShown())).called(1);
  });

  testWidgets(
    'pagamento em dinheiro aceita vírgula e só libera com valor suficiente',
    (tester) async {
      when(
        () => bloc.state,
      ).thenReturn(const CaixaState(cart: carrinho, client: cliente));
      await pumpScreen(tester);

      await tester.tap(find.text('Finalizar Venda'));
      await tester.pumpAndSettle();
      expect(find.text('Total a Pagar: R\$ 31.57'), findsOneWidget);

      ElevatedButton confirm() => tester.widget(
        find.widgetWithText(ElevatedButton, 'Confirmar Pagamento'),
      );
      expect(confirm().onPressed, isNull);

      await tester.enterText(
        find.widgetWithText(TextField, 'Valor Recebido'),
        '31,56',
      );
      await tester.pump();
      expect(confirm().onPressed, isNull);

      await tester.enterText(
        find.widgetWithText(TextField, 'Valor Recebido'),
        '50,00',
      );
      await tester.pump();
      expect(find.text('Troco: R\$ 18.43'), findsOneWidget);
      expect(confirm().onPressed, isNotNull);

      await tester.tap(find.text('Confirmar Pagamento'));
      await tester.pumpAndSettle();
      verify(
        () => bloc.add(const CaixaPaymentSubmitted('Dinheiro', 5000)),
      ).called(1);
    },
  );

  testWidgets('busca de produto dispara o evento', (tester) async {
    when(() => bloc.state).thenReturn(const CaixaState());
    await pumpScreen(tester);

    await tester.enterText(
      find.widgetWithText(TextField, 'Buscar por nome'),
      'sha',
    );
    verify(() => bloc.add(const CaixaProductQueryChanged('sha'))).called(1);
  });

  testWidgets('Enter na busca adiciona o primeiro resultado', (tester) async {
    when(
      () => bloc.state,
    ).thenReturn(const CaixaState(productResults: [shampoo, coca]));
    await pumpScreen(tester);

    await tester.enterText(
      find.widgetWithText(TextField, 'Buscar por nome'),
      'sha',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    verify(() => bloc.add(const CaixaProductPicked(shampoo))).called(1);
  });

  testWidgets('Enter durante a busca não adiciona resultado antigo', (
    tester,
  ) async {
    when(
      () => bloc.state,
    ).thenReturn(const CaixaState(productResults: [coca], searching: true));
    await pumpScreen(tester);

    await tester.enterText(
      find.widgetWithText(TextField, 'Carregando produtos...'),
      'sha',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    verifyNever(() => bloc.add(any(that: isA<CaixaProductPicked>())));
  });

  testWidgets('finalizar desabilitado com carrinho vazio', (tester) async {
    when(() => bloc.state).thenReturn(const CaixaState());
    await pumpScreen(tester);

    final button = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Finalizar Venda'),
    );
    expect(button.onPressed, isNull);
  });
}
