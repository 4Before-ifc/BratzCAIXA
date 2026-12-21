import 'package:bloc_test/bloc_test.dart';
import 'package:bratzcaixa/app/theme.dart';
import 'package:bratzcaixa/data/models/client.dart';
import 'package:bratzcaixa/data/models/product.dart';
import 'package:bratzcaixa/data/models/sale.dart';
import 'package:bratzcaixa/features/clients/clients_bloc.dart';
import 'package:bratzcaixa/features/finances/finances_bloc.dart';
import 'package:bratzcaixa/features/products/products_bloc.dart';
import 'package:bratzcaixa/screens/clients_screen.dart';
import 'package:bratzcaixa/screens/finances_screen.dart';
import 'package:bratzcaixa/screens/products_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockClientsBloc extends MockBloc<ClientsEvent, ClientsState>
    implements ClientsBloc {}

class MockProductsBloc extends MockBloc<ProductsEvent, ProductsState>
    implements ProductsBloc {}

class MockFinancesBloc extends MockBloc<FinancesEvent, FinancesState>
    implements FinancesBloc {}

Future<void> pumpPage<B extends StateStreamableSource<Object?>>(
  WidgetTester tester,
  B bloc,
  Widget page,
) async {
  tester.view.physicalSize = const Size(1920, 1080);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    BlocProvider<B>.value(
      value: bloc,
      child: MaterialApp(theme: lightTheme, home: Scaffold(body: page)),
    ),
  );
}

void main() {
  testWidgets('clientes: lista do estado e seleção dispara evento', (
    tester,
  ) async {
    final bloc = MockClientsBloc();
    when(() => bloc.state).thenReturn(
      const ClientsState(
        status: LoadStatus.success,
        clients: [
          Client(
            id: 1,
            cpf: '11111111111',
            name: 'Ana',
            discounts: {'geral': 5.0},
          ),
        ],
      ),
    );
    await pumpPage<ClientsBloc>(tester, bloc, const ClientsPageBody());

    expect(tester.takeException(), isNull);
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('geral: 5.0%'), findsWidgets);

    await tester.tap(find.text('Ana'));
    verify(() => bloc.add(const ClientSelected(1))).called(1);
  });

  testWidgets('clientes: falha ao carregar aparece no lugar da lista', (
    tester,
  ) async {
    final bloc = MockClientsBloc();
    when(() => bloc.state).thenReturn(
      const ClientsState(
        status: LoadStatus.failure,
        message: FeedbackMessage.error('Não foi possível conectar à API.'),
      ),
    );
    await pumpPage<ClientsBloc>(tester, bloc, const ClientsPageBody());

    expect(find.text('Não foi possível conectar à API.'), findsOneWidget);
  });

  testWidgets('produtos: lista do estado e busca dispara evento', (
    tester,
  ) async {
    final bloc = MockProductsBloc();
    when(() => bloc.state).thenReturn(
      const ProductsState(
        status: LoadStatus.success,
        products: [
          Product(
            id: 1,
            item: 'Shampoo',
            saleCents: 1299,
            quantityInStock: 100,
          ),
        ],
      ),
    );
    await pumpPage<ProductsBloc>(tester, bloc, const ProductsPageBody());

    expect(tester.takeException(), isNull);
    expect(find.text('Shampoo'), findsOneWidget);
    expect(find.text('R\$ 12.99'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'sha');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    verify(() => bloc.add(const ProductsLoaded('sha'))).called(1);
  });

  testWidgets('produtos: rolar até o fim pede a próxima página', (
    tester,
  ) async {
    final bloc = MockProductsBloc();
    when(() => bloc.state).thenReturn(
      ProductsState(
        status: LoadStatus.success,
        page: 1,
        hasMore: true,
        products: [
          for (var id = 1; id <= 40; id++)
            Product(
              id: id,
              item: 'Produto $id',
              saleCents: 100,
              quantityInStock: 1,
            ),
        ],
      ),
    );
    await pumpPage<ProductsBloc>(tester, bloc, const ProductsPageBody());
    await tester.pump();
    verifyNever(() => bloc.add(const ProductsNextPageRequested()));

    await tester.drag(find.text('Produto 1'), const Offset(0, -5000));
    await tester.pump();

    verify(() => bloc.add(const ProductsNextPageRequested())).called(1);
  });

  testWidgets('produtos: carregando mais mostra indicador no rodapé', (
    tester,
  ) async {
    final bloc = MockProductsBloc();
    when(() => bloc.state).thenReturn(
      const ProductsState(
        status: LoadStatus.success,
        page: 1,
        hasMore: true,
        loadingMore: true,
        products: [
          Product(id: 1, item: 'Produto 1', saleCents: 100, quantityInStock: 1),
        ],
      ),
    );
    await pumpPage<ProductsBloc>(tester, bloc, const ProductsPageBody());
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('financeiro: id curto aparece inteiro e não quebra', (
    tester,
  ) async {
    final bloc = MockFinancesBloc();
    when(() => bloc.state).thenReturn(
      FinancesState(
        status: LoadStatus.success,
        sales: [
          Sale(
            id: 'abc',
            sellTime: DateTime.utc(2026, 12, 20, 10, 30),
            totalCents: 1000,
            paymentMethod: 'Pix',
          ),
        ],
      ),
    );
    await pumpPage<FinancesBloc>(tester, bloc, const FinancesPageBody());

    expect(tester.takeException(), isNull);
    expect(find.text('abc'), findsOneWidget);
  });

  testWidgets('financeiro: vendas do estado', (tester) async {
    final bloc = MockFinancesBloc();
    when(() => bloc.state).thenReturn(
      FinancesState(
        status: LoadStatus.success,
        sales: [
          Sale(
            id: 'abcdef123456',
            sellTime: DateTime.utc(2026, 12, 20, 10, 30),
            totalCents: 3157,
            paymentMethod: 'Pix',
          ),
        ],
      ),
    );
    await pumpPage<FinancesBloc>(tester, bloc, const FinancesPageBody());

    expect(tester.takeException(), isNull);
    expect(find.text('31.57'), findsOneWidget);
    expect(find.text('Pix'), findsOneWidget);
    expect(find.text('#abcdef12...'), findsOneWidget);
  });

  testWidgets('financeiro: erro do estado', (tester) async {
    final bloc = MockFinancesBloc();
    when(() => bloc.state).thenReturn(
      const FinancesState(
        status: LoadStatus.failure,
        message: FeedbackMessage.error(
          'Número de registro do caixa não encontrado.',
        ),
      ),
    );
    await pumpPage<FinancesBloc>(tester, bloc, const FinancesPageBody());

    expect(
      find.text('Número de registro do caixa não encontrado.'),
      findsOneWidget,
    );
  });
}
