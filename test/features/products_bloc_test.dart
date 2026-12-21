import 'package:bloc_test/bloc_test.dart';
import 'package:bratzcaixa/core/api_client.dart';
import 'package:bratzcaixa/data/models/product.dart';
import 'package:bratzcaixa/data/models/stock.dart';
import 'package:bratzcaixa/data/repositories/product_repository.dart';
import 'package:bratzcaixa/data/repositories/stock_repository.dart';
import 'package:bratzcaixa/features/products/products_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockProductRepository extends Mock implements ProductRepository {}

class MockStockRepository extends Mock implements StockRepository {}

void main() {
  const shampoo = Product(
    id: 1,
    item: 'Shampoo',
    saleCents: 1299,
    quantityInStock: 100,
  );
  const novo = Product(
    id: 7,
    item: 'Sabonete',
    saleCents: 350,
    quantityInStock: 0,
  );
  const draft = ProductDraft(item: 'Sabonete', saleCents: 350);
  const geral = Stock(id: 1, name: 'Geral');

  late MockProductRepository products;
  late MockStockRepository stocks;

  setUpAll(() => registerFallbackValue(draft));
  setUp(() {
    products = MockProductRepository();
    stocks = MockStockRepository();
  });

  ProductsBloc build() => ProductsBloc(products, stocks);

  blocTest<ProductsBloc, ProductsState>(
    'ProductsLoaded traz a lista do repositório',
    setUp:
        () => when(
          () => products.search('sha'),
        ).thenAnswer((_) async => [shampoo]),
    build: build,
    act: (bloc) => bloc.add(const ProductsLoaded('sha')),
    expect:
        () => [
          const ProductsState(status: LoadStatus.loading, query: 'sha'),
          const ProductsState(
            status: LoadStatus.success,
            products: [shampoo],
            query: 'sha',
          ),
        ],
  );

  blocTest<ProductsBloc, ProductsState>(
    'erro ao carregar mantém a lista anterior e mostra a mensagem',
    setUp:
        () => when(
          () => products.search(any()),
        ).thenThrow(const ApiException(500, 'Falha.')),
    build: build,
    seed:
        () => const ProductsState(
          status: LoadStatus.success,
          products: [shampoo],
        ),
    act: (bloc) => bloc.add(const ProductsLoaded('')),
    verify: (bloc) {
      expect(bloc.state.status, LoadStatus.failure);
      expect(bloc.state.products, [shampoo]);
      expect(bloc.state.message, const FeedbackMessage.error('Falha.'));
    },
  );

  blocTest<ProductsBloc, ProductsState>(
    'ProductCreated com estoque cria, adiciona ao estoque e recarrega',
    setUp: () {
      when(() => products.create(draft)).thenAnswer((_) async => novo);
      when(
        () => stocks.add(stockId: 1, productId: 7, quantity: 5),
      ).thenAnswer((_) async {});
      when(() => products.search('')).thenAnswer((_) async => [shampoo, novo]);
    },
    build: build,
    act:
        (bloc) =>
            bloc.add(const ProductCreated(draft, stockId: 1, quantity: 5)),
    verify: (bloc) {
      verify(() => stocks.add(stockId: 1, productId: 7, quantity: 5)).called(1);
      verify(() => products.search('')).called(1);
      expect(bloc.state.products, [shampoo, novo]);
      expect(
        bloc.state.message,
        const FeedbackMessage.success('Estoque adicionado com sucesso!'),
      );
    },
  );

  blocTest<ProductsBloc, ProductsState>(
    'ProductCreated sem quantidade não mexe no estoque',
    setUp: () {
      when(() => products.create(draft)).thenAnswer((_) async => novo);
      when(() => products.search(any())).thenAnswer((_) async => [novo]);
    },
    build: build,
    seed: () => const ProductsState(query: 'sab'),
    act: (bloc) => bloc.add(const ProductCreated(draft, stockId: 1)),
    verify: (bloc) {
      verifyNever(
        () => stocks.add(
          stockId: any(named: 'stockId'),
          productId: any(named: 'productId'),
          quantity: any(named: 'quantity'),
        ),
      );
      verify(() => products.search('sab')).called(1);
      expect(
        bloc.state.message,
        const FeedbackMessage.success('Produto "Sabonete" criado com sucesso!'),
      );
    },
  );

  blocTest<ProductsBloc, ProductsState>(
    'erro ao adicionar estoque mostra a mensagem e recarrega',
    setUp: () {
      when(() => products.create(draft)).thenAnswer((_) async => novo);
      when(
        () => stocks.add(stockId: 1, productId: 7, quantity: 5),
      ).thenThrow(const ApiException(404, 'Estoque não encontrado.'));
      when(() => products.search(any())).thenAnswer((_) async => [novo]);
    },
    build: build,
    act:
        (bloc) =>
            bloc.add(const ProductCreated(draft, stockId: 1, quantity: 5)),
    verify: (bloc) {
      verify(() => products.search('')).called(1);
      expect(
        bloc.state.message,
        const FeedbackMessage.error('Estoque não encontrado.'),
      );
    },
  );

  blocTest<ProductsBloc, ProductsState>(
    'erro ao criar mostra a mensagem da API',
    setUp:
        () => when(
          () => products.create(any()),
        ).thenThrow(const ApiException(400, 'Dados inválidos.')),
    build: build,
    act: (bloc) => bloc.add(const ProductCreated(draft)),
    expect:
        () => [
          const ProductsState(
            message: FeedbackMessage.error('Dados inválidos.'),
          ),
        ],
  );

  blocTest<ProductsBloc, ProductsState>(
    'remover recarrega a lista',
    setUp: () {
      when(() => products.delete(1)).thenAnswer((_) async {});
      when(() => products.search('')).thenAnswer((_) async => []);
    },
    build: build,
    seed:
        () => const ProductsState(
          status: LoadStatus.success,
          products: [shampoo],
          selectedId: 1,
        ),
    act: (bloc) => bloc.add(const ProductDeleted(1)),
    verify: (bloc) {
      verify(() => products.delete(1)).called(1);
      expect(bloc.state.products, isEmpty);
      expect(bloc.state.selectedId, isNull);
      expect(
        bloc.state.message,
        const FeedbackMessage.success('Produto removido com sucesso!'),
      );
    },
  );

  blocTest<ProductsBloc, ProductsState>(
    'erro ao remover mostra a mensagem',
    setUp:
        () => when(
          () => products.delete(1),
        ).thenThrow(const ApiException(409, 'Produto com vendas.')),
    build: build,
    seed:
        () => const ProductsState(
          status: LoadStatus.success,
          products: [shampoo],
          selectedId: 1,
        ),
    act: (bloc) => bloc.add(const ProductDeleted(1)),
    expect:
        () => [
          const ProductsState(
            status: LoadStatus.success,
            products: [shampoo],
            selectedId: 1,
            message: FeedbackMessage.error('Produto com vendas.'),
          ),
        ],
  );

  blocTest<ProductsBloc, ProductsState>(
    'StocksRequested traz os locais de estoque',
    setUp: () => when(() => stocks.list()).thenAnswer((_) async => [geral]),
    build: build,
    act: (bloc) => bloc.add(const StocksRequested()),
    expect:
        () => [
          const ProductsState(stocks: [geral]),
        ],
  );

  blocTest<ProductsBloc, ProductsState>(
    'erro ao buscar estoques vira mensagem',
    setUp:
        () => when(
          () => stocks.list(),
        ).thenThrow(const ApiException(0, ApiException.networkMessage)),
    build: build,
    act: (bloc) => bloc.add(const StocksRequested()),
    expect:
        () => [
          const ProductsState(
            message: FeedbackMessage.error(ApiException.networkMessage),
          ),
        ],
  );

  blocTest<ProductsBloc, ProductsState>(
    'selecionar produto',
    build: build,
    act:
        (bloc) =>
            bloc
              ..add(const ProductSelected(1))
              ..add(const ProductSelected(null)),
    expect: () => [const ProductsState(selectedId: 1), const ProductsState()],
  );

  blocTest<ProductsBloc, ProductsState>(
    'mensagem exibida é limpa',
    build: build,
    seed: () => const ProductsState(message: FeedbackMessage.success('ok')),
    act: (bloc) => bloc.add(const ProductsMessageShown()),
    expect: () => [const ProductsState()],
  );

  blocTest<ProductsBloc, ProductsState>(
    'mensagem de falha ao carregar continua na tela depois de exibida',
    build: build,
    seed:
        () => const ProductsState(
          status: LoadStatus.failure,
          message: FeedbackMessage.error('Falha.'),
        ),
    act: (bloc) => bloc.add(const ProductsMessageShown()),
    expect: () => <ProductsState>[],
  );
}
