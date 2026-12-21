import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:bratzcaixa/core/api_client.dart';
import 'package:bratzcaixa/data/models/cart_item.dart';
import 'package:bratzcaixa/data/models/product.dart';
import 'package:bratzcaixa/data/models/sale.dart';
import 'package:bratzcaixa/data/repositories/client_repository.dart';
import 'package:bratzcaixa/data/repositories/product_repository.dart';
import 'package:bratzcaixa/data/repositories/sales_repository.dart';
import 'package:bratzcaixa/features/caixa/caixa_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'fixtures.dart';

class MockProductRepository extends Mock implements ProductRepository {}

class MockClientRepository extends Mock implements ClientRepository {}

class MockSalesRepository extends Mock implements SalesRepository {}

const resultado = SaleResult(
  sellId: 'id-1',
  subtotalCents: 3597,
  discountCents: 440,
  totalCents: 3157,
  receivedCents: 5000,
  changeCents: 1843,
);

const afterDebounce = Duration(milliseconds: 400);

void main() {
  late MockProductRepository products;
  late MockClientRepository clients;
  late MockSalesRepository sales;
  late int ids;

  setUpAll(() {
    registerFallbackValue(
      const SaleRequest(id: '', paymentMethod: '', items: []),
    );
  });

  setUp(() {
    products = MockProductRepository();
    clients = MockClientRepository();
    sales = MockSalesRepository();
    ids = 0;
  });

  CaixaBloc build() =>
      CaixaBloc(products, clients, sales, newId: () => 'id-${++ids}');

  List<SaleRequest> sentRequests() =>
      verify(() => sales.register(captureAny())).captured.cast<SaleRequest>();

  group('carrinho', () {
    blocTest<CaixaBloc, CaixaState>(
      'adicionar o mesmo produto soma a quantidade',
      build: build,
      act:
          (bloc) =>
              bloc
                ..add(const CaixaProductPicked(shampoo))
                ..add(const CaixaProductPicked(shampoo)),
      verify:
          (bloc) => expect(bloc.state.cart, const [
            CartItem(product: shampoo, quantity: 2),
          ]),
    );

    blocTest<CaixaBloc, CaixaState>(
      'estoque local insuficiente não adiciona e avisa',
      build: build,
      act:
          (bloc) =>
              bloc
                ..add(const CaixaProductPicked(chaveiro))
                ..add(const CaixaProductPicked(chaveiro)),
      verify: (bloc) {
        expect(bloc.state.cart, const [
          CartItem(product: chaveiro, quantity: 1),
        ]);
        expect(
          bloc.state.message,
          const CaixaMessage.error(
            'Estoque insuficiente para Chaveiro. Disponível: 1',
          ),
        );
      },
    );

    blocTest<CaixaBloc, CaixaState>(
      'estoque Geral manda: 10 no total, 1 vendável recusa a segunda unidade',
      build: build,
      act: (bloc) {
        const espalhado = Product(
          id: 9,
          item: 'Espalhado',
          saleCents: 500,
          quantityInStock: 10,
          quantityAvailableForSale: 1,
        );
        bloc
          ..add(const CaixaProductPicked(espalhado))
          ..add(const CaixaProductPicked(espalhado));
      },
      verify: (bloc) {
        expect(bloc.state.cart.single.quantity, 1);
        expect(
          bloc.state.message,
          const CaixaMessage.error(
            'Estoque insuficiente para Espalhado. Disponível: 1',
          ),
        );
      },
    );

    blocTest<CaixaBloc, CaixaState>(
      'remover item',
      build: build,
      seed: () => const CaixaState(cart: carrinho),
      act: (bloc) => bloc.add(const CaixaItemRemoved(1)),
      verify:
          (bloc) => expect(bloc.state.cart, const [
            CartItem(product: coca, quantity: 1),
          ]),
    );

    blocTest<CaixaBloc, CaixaState>(
      'novo carrinho zera o resultado da venda anterior',
      build: build,
      seed: () => const CaixaState(lastResult: resultado),
      act: (bloc) => bloc.add(const CaixaProductPicked(coca)),
      verify: (bloc) => expect(bloc.state.lastResult, isNull),
    );

    blocTest<CaixaBloc, CaixaState>(
      'totais seguem o carrinho e o cliente',
      build: build,
      seed: () => const CaixaState(cart: carrinho),
      act: (bloc) => bloc.add(const CaixaClientSelected(cliente)),
      verify: (bloc) => expect(bloc.state.totals.totalCents, 3157),
    );
  });

  group('busca de produto', () {
    blocTest<CaixaBloc, CaixaState>(
      'busca de produto usa o servidor',
      setUp:
          () => when(
            () => products.search('sha'),
          ).thenAnswer((_) async => [shampoo]),
      build: build,
      act: (bloc) => bloc.add(const CaixaProductQueryChanged('sha')),
      wait: afterDebounce,
      verify: (bloc) {
        verify(() => products.search('sha')).called(1);
        expect(bloc.state.productResults, [shampoo]);
        expect(bloc.state.searching, isFalse);
      },
    );

    blocTest<CaixaBloc, CaixaState>(
      'digitação rápida consulta só o último texto',
      setUp:
          () => when(
            () => products.search(any()),
          ).thenAnswer((_) async => [shampoo]),
      build: build,
      act:
          (bloc) =>
              bloc
                ..add(const CaixaProductQueryChanged('s'))
                ..add(const CaixaProductQueryChanged('sh'))
                ..add(const CaixaProductQueryChanged('sha')),
      wait: afterDebounce,
      verify: (_) {
        verify(() => products.search('sha')).called(1);
        verifyNever(() => products.search('s'));
        verifyNever(() => products.search('sh'));
      },
    );

    blocTest<CaixaBloc, CaixaState>(
      'busca rápida mantém só o último resultado',
      setUp: () {
        when(() => products.search('sh')).thenAnswer((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 500));
          return [coca];
        });
        when(() => products.search('sha')).thenAnswer((_) async => [shampoo]);
      },
      build: build,
      act: (bloc) async {
        bloc.add(const CaixaProductQueryChanged('sh'));
        await Future<void>.delayed(afterDebounce);
        bloc.add(const CaixaProductQueryChanged('sha'));
      },
      wait: const Duration(milliseconds: 1000),
      expect:
          () => everyElement(
            isA<CaixaState>().having(
              (s) => s.productResults,
              'productResults',
              isNot(contains(coca)),
            ),
          ),
      verify: (bloc) {
        verify(() => products.search('sh')).called(1);
        expect(bloc.state.productResults, [shampoo]);
      },
    );

    test('busca fica marcada como em andamento desde a digitação', () async {
      when(() => products.search('sha')).thenAnswer((_) async => [shampoo]);
      final bloc = build();
      addTearDown(bloc.close);

      bloc.add(const CaixaProductQueryChanged('sha'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(bloc.state.searching, isTrue);

      await Future<void>.delayed(afterDebounce);
      expect(bloc.state.searching, isFalse);
      expect(bloc.state.productResults, [shampoo]);
    });

    blocTest<CaixaBloc, CaixaState>(
      'consulta vazia limpa os resultados',
      build: build,
      seed: () => const CaixaState(productResults: [shampoo]),
      act: (bloc) => bloc.add(const CaixaProductQueryChanged('')),
      verify: (bloc) {
        expect(bloc.state.productResults, isEmpty);
        verifyNever(() => products.search(any()));
      },
    );

    blocTest<CaixaBloc, CaixaState>(
      'erro na busca de produto vira mensagem',
      setUp:
          () => when(
            () => products.search(any()),
          ).thenThrow(const ApiException(0, ApiException.networkMessage)),
      build: build,
      act: (bloc) => bloc.add(const CaixaProductQueryChanged('sha')),
      wait: afterDebounce,
      verify: (bloc) {
        expect(
          bloc.state.message,
          const CaixaMessage.error(ApiException.networkMessage),
        );
        expect(bloc.state.searching, isFalse);
      },
    );

    blocTest<CaixaBloc, CaixaState>(
      'código adiciona o produto ao carrinho',
      setUp:
          () => when(() => products.getById(2)).thenAnswer((_) async => coca),
      build: build,
      act: (bloc) => bloc.add(const CaixaProductCodeSubmitted(' 2 ')),
      verify: (bloc) {
        expect(bloc.state.cart, const [CartItem(product: coca, quantity: 1)]);
        expect(
          bloc.state.message,
          const CaixaMessage.success(
            'Produto encontrado e adicionado ao carrinho!',
          ),
        );
      },
    );

    blocTest<CaixaBloc, CaixaState>(
      'código inválido avisa sem consultar a API',
      build: build,
      act: (bloc) => bloc.add(const CaixaProductCodeSubmitted('abc')),
      expect:
          () => [
            const CaixaState(
              message: CaixaMessage.error(
                'Produto com ID "abc" não encontrado.',
              ),
            ),
          ],
      verify: (_) => verifyNever(() => products.getById(any())),
    );

    blocTest<CaixaBloc, CaixaState>(
      'código inexistente avisa',
      setUp:
          () => when(
            () => products.getById(99),
          ).thenThrow(const ApiException(404, 'Not Found')),
      build: build,
      act: (bloc) => bloc.add(const CaixaProductCodeSubmitted('99')),
      expect:
          () => [
            const CaixaState(searching: true),
            const CaixaState(
              message: CaixaMessage.error(
                'Produto com ID "99" não encontrado.',
              ),
            ),
          ],
    );

    blocTest<CaixaBloc, CaixaState>(
      'código com API fora do ar mostra o erro da API',
      setUp:
          () => when(
            () => products.getById(5),
          ).thenThrow(const ApiException(0, ApiException.networkMessage)),
      build: build,
      act: (bloc) => bloc.add(const CaixaProductCodeSubmitted('5')),
      verify:
          (bloc) => expect(
            bloc.state.message,
            const CaixaMessage.error(ApiException.networkMessage),
          ),
    );
  });

  group('cliente', () {
    blocTest<CaixaBloc, CaixaState>(
      'busca de cliente com menos de 2 letras limpa',
      build: build,
      seed: () => const CaixaState(clientResults: [cliente]),
      act: (bloc) => bloc.add(const CaixaClientQueryChanged('a')),
      verify: (bloc) {
        expect(bloc.state.clientResults, isEmpty);
        verifyNever(() => clients.search(any()));
      },
    );

    blocTest<CaixaBloc, CaixaState>(
      'busca de cliente',
      setUp:
          () => when(
            () => clients.search('an'),
          ).thenAnswer((_) async => [cliente]),
      build: build,
      act: (bloc) => bloc.add(const CaixaClientQueryChanged('an')),
      verify: (bloc) => expect(bloc.state.clientResults, [cliente]),
    );

    blocTest<CaixaBloc, CaixaState>(
      'erro na busca de cliente vira mensagem',
      setUp:
          () => when(
            () => clients.search(any()),
          ).thenThrow(const ApiException(500, 'Falha ao buscar clientes.')),
      build: build,
      act: (bloc) => bloc.add(const CaixaClientQueryChanged('ana')),
      verify:
          (bloc) => expect(
            bloc.state.message,
            const CaixaMessage.error('Falha ao buscar clientes.'),
          ),
    );

    blocTest<CaixaBloc, CaixaState>(
      'selecionar e remover cliente',
      build: build,
      act:
          (bloc) =>
              bloc
                ..add(const CaixaClientSelected(cliente))
                ..add(const CaixaClientSelected(null)),
      expect: () => [const CaixaState(client: cliente), const CaixaState()],
    );
  });

  group('pagamento', () {
    blocTest<CaixaBloc, CaixaState>(
      'venda envia o contrato e limpa o carrinho',
      setUp:
          () => when(
            () => sales.register(any()),
          ).thenAnswer((_) async => resultado),
      build: build,
      seed: () => const CaixaState(cart: carrinho, client: cliente),
      act: (bloc) => bloc.add(const CaixaPaymentSubmitted('Dinheiro', 5000)),
      expect:
          () => [
            const CaixaState(
              cart: carrinho,
              client: cliente,
              submitting: true,
              pendingSaleId: 'id-1',
            ),
            const CaixaState(
              lastResult: resultado,
              message: CaixaMessage.success('Venda registrada com sucesso!'),
            ),
          ],
      verify: (bloc) {
        expect(sentRequests(), const [
          SaleRequest(
            id: 'id-1',
            paymentMethod: 'Dinheiro',
            receivedCents: 5000,
            clientId: 3,
            items: carrinho,
          ),
        ]);
        expect(bloc.state.lastResult!.totalCents, 3157);
        expect(bloc.state.lastResult!.changeCents, 1843);
      },
    );

    blocTest<CaixaBloc, CaixaState>(
      'fora do dinheiro não envia valor recebido',
      setUp:
          () => when(
            () => sales.register(any()),
          ).thenAnswer((_) async => resultado),
      build: build,
      seed: () => const CaixaState(cart: carrinho),
      act: (bloc) => bloc.add(const CaixaPaymentSubmitted('Pix', 5000)),
      verify: (_) {
        final sent = sentRequests().single;
        expect(sent.receivedCents, isNull);
        expect(sent.clientId, isNull);
      },
    );

    blocTest<CaixaBloc, CaixaState>(
      'falha mantém carrinho e o mesmo id na nova tentativa',
      setUp: () {
        var calls = 0;
        when(() => sales.register(any())).thenAnswer((_) async {
          if (calls++ == 0) {
            throw const ApiException(0, ApiException.networkMessage);
          }
          return resultado;
        });
      },
      build: build,
      seed: () => const CaixaState(cart: carrinho, client: cliente),
      act: (bloc) async {
        bloc.add(const CaixaPaymentSubmitted('Dinheiro', 5000));
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state.cart, carrinho);
        expect(bloc.state.pendingSaleId, 'id-1');
        expect(
          bloc.state.message,
          const CaixaMessage.error(ApiException.networkMessage),
        );
        bloc.add(const CaixaPaymentSubmitted('Dinheiro', 5000));
      },
      verify: (bloc) {
        expect(sentRequests().map((r) => r.id), ['id-1', 'id-1']);
        expect(bloc.state.cart, isEmpty);
      },
    );

    blocTest<CaixaBloc, CaixaState>(
      'mudar o carrinho gera id novo',
      setUp:
          () => when(() => sales.register(any())).thenThrow(
            const ApiException(409, 'Estoque insuficiente para Shampoo'),
          ),
      build: build,
      seed: () => const CaixaState(cart: carrinho),
      act: (bloc) async {
        bloc.add(const CaixaPaymentSubmitted('Pix', null));
        await Future<void>.delayed(Duration.zero);
        bloc.add(const CaixaItemRemoved(1));
        bloc.add(const CaixaPaymentSubmitted('Pix', null));
      },
      verify: (bloc) {
        expect(sentRequests().map((r) => r.id), ['id-1', 'id-2']);
        expect(
          bloc.state.message,
          const CaixaMessage.error('Estoque insuficiente para Shampoo'),
        );
      },
    );

    blocTest<CaixaBloc, CaixaState>(
      'mudar o cliente gera id novo',
      setUp:
          () => when(
            () => sales.register(any()),
          ).thenThrow(const ApiException(0, ApiException.networkMessage)),
      build: build,
      seed: () => const CaixaState(cart: carrinho),
      act: (bloc) async {
        bloc.add(const CaixaPaymentSubmitted('Pix', null));
        await Future<void>.delayed(Duration.zero);
        bloc.add(const CaixaClientSelected(cliente));
        bloc.add(const CaixaPaymentSubmitted('Pix', null));
      },
      verify: (_) => expect(sentRequests().map((r) => r.id), ['id-1', 'id-2']),
    );

    blocTest<CaixaBloc, CaixaState>(
      'timeout destrava o envio e a nova tentativa reaproveita o id',
      setUp: () {
        var calls = 0;
        when(() => sales.register(any())).thenAnswer((_) async {
          if (calls++ == 0) {
            throw const ApiException(0, ApiException.timeoutMessage);
          }
          return resultado;
        });
      },
      build: build,
      seed: () => const CaixaState(cart: carrinho),
      act: (bloc) async {
        bloc.add(const CaixaPaymentSubmitted('Pix', null));
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state.submitting, isFalse);
        expect(
          bloc.state.message,
          const CaixaMessage.error(ApiException.timeoutMessage),
        );
        bloc.add(const CaixaPaymentSubmitted('Pix', null));
      },
      verify: (bloc) {
        expect(sentRequests().map((r) => r.id), ['id-1', 'id-1']);
        expect(bloc.state.cart, isEmpty);
      },
    );

    blocTest<CaixaBloc, CaixaState>(
      'durante o envio, o carrinho não aceita adicionar nem remover',
      build: build,
      seed: () => const CaixaState(cart: carrinho, client: cliente),
      act: (bloc) async {
        final pending = Completer<SaleResult>();
        when(() => sales.register(any())).thenAnswer((_) => pending.future);
        when(() => products.getById(3)).thenAnswer((_) async => chaveiro);

        bloc.add(const CaixaPaymentSubmitted('Dinheiro', 5000));
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state.submitting, isTrue);

        bloc
          ..add(const CaixaProductPicked(chaveiro))
          ..add(const CaixaProductCodeSubmitted('3'))
          ..add(const CaixaItemRemoved(1))
          ..add(const CaixaClientSelected(null))
          ..add(const CaixaPaymentSubmitted('Dinheiro', 5000));
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state.cart, carrinho);
        expect(bloc.state.client, cliente);
        expect(bloc.state.pendingSaleId, 'id-1');

        pending.complete(resultado);
      },
      verify: (bloc) {
        expect(sentRequests().single.items, carrinho);
        expect(bloc.state.cart, isEmpty);
        expect(bloc.state.lastResult, resultado);
      },
    );

    blocTest<CaixaBloc, CaixaState>(
      'pagamento duplo envia uma venda só',
      setUp:
          () => when(() => sales.register(any())).thenAnswer((_) async {
            await Future<void>.delayed(const Duration(milliseconds: 50));
            return resultado;
          }),
      build: build,
      seed: () => const CaixaState(cart: carrinho),
      act:
          (bloc) =>
              bloc
                ..add(const CaixaPaymentSubmitted('Pix', null))
                ..add(const CaixaPaymentSubmitted('Pix', null)),
      wait: const Duration(milliseconds: 100),
      verify: (_) => verify(() => sales.register(any())).called(1),
    );

    blocTest<CaixaBloc, CaixaState>(
      'dinheiro com valor menor que o total é recusado',
      build: build,
      seed: () => const CaixaState(cart: carrinho, client: cliente),
      act:
          (bloc) =>
              bloc
                ..add(const CaixaPaymentSubmitted('Dinheiro', 3156))
                ..add(const CaixaMessageShown())
                ..add(const CaixaPaymentSubmitted('Dinheiro', null)),
      expect:
          () => [
            const CaixaState(
              cart: carrinho,
              client: cliente,
              message: CaixaMessage.error('Valor recebido menor que o total.'),
            ),
            const CaixaState(cart: carrinho, client: cliente),
            const CaixaState(
              cart: carrinho,
              client: cliente,
              message: CaixaMessage.error('Valor recebido menor que o total.'),
            ),
          ],
      verify: (_) => verifyNever(() => sales.register(any())),
    );

    blocTest<CaixaBloc, CaixaState>(
      'carrinho vazio não envia venda',
      build: build,
      act: (bloc) => bloc.add(const CaixaPaymentSubmitted('Pix', null)),
      expect: () => <CaixaState>[],
      verify: (_) => verifyNever(() => sales.register(any())),
    );
  });

  test('displayTotals usa o resultado da API com carrinho vazio', () {
    const depois = CaixaState(lastResult: resultado);
    expect(depois.displayTotals.totalCents, 3157);
    expect(depois.displayTotals.subtotalCents, 3597);
    expect(depois.displayTotals.discountCents, 440);
    const novo = CaixaState(
      cart: [CartItem(product: coca, quantity: 1)],
      lastResult: resultado,
    );
    expect(novo.displayTotals.totalCents, 999);
    expect(const CaixaState().displayTotals.totalCents, 0);
  });

  blocTest<CaixaBloc, CaixaState>(
    'mensagem exibida é limpa',
    build: build,
    seed: () => const CaixaState(message: CaixaMessage.success('ok')),
    act: (bloc) => bloc.add(const CaixaMessageShown()),
    expect: () => [const CaixaState()],
  );
}
