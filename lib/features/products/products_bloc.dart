import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:bratzcaixa/data/models/product.dart';
import 'package:bratzcaixa/data/models/stock.dart';
import 'package:bratzcaixa/data/repositories/product_repository.dart';
import 'package:bratzcaixa/data/repositories/stock_repository.dart';
import 'package:bratzcaixa/features/shared/feedback_message.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

export 'package:bratzcaixa/features/shared/feedback_message.dart';

// ---------------------------------------------------------------- eventos

sealed class ProductsEvent extends Equatable {
  const ProductsEvent();

  @override
  List<Object?> get props => [];
}

final class ProductsLoaded extends ProductsEvent {
  const ProductsLoaded([this.query = '']);

  final String query;

  @override
  List<Object?> get props => [query];
}

/// Pede a próxima página da listagem atual (rolagem infinita).
final class ProductsNextPageRequested extends ProductsEvent {
  const ProductsNextPageRequested();
}

/// Cria o produto e, se vierem [stockId] e [quantity] > 0, já o coloca no
/// estoque.
final class ProductCreated extends ProductsEvent {
  const ProductCreated(this.draft, {this.stockId, this.quantity});

  final ProductDraft draft;
  final int? stockId;
  final int? quantity;

  @override
  List<Object?> get props => [draft, stockId, quantity];
}

final class ProductDeleted extends ProductsEvent {
  const ProductDeleted(this.id);

  final int id;

  @override
  List<Object?> get props => [id];
}

final class ProductSelected extends ProductsEvent {
  const ProductSelected(this.id);

  final int? id;

  @override
  List<Object?> get props => [id];
}

final class StocksRequested extends ProductsEvent {
  const StocksRequested();
}

final class ProductsMessageShown extends ProductsEvent {
  const ProductsMessageShown();
}

// ----------------------------------------------------------------- estado

class ProductsState extends Equatable {
  const ProductsState({
    this.status = LoadStatus.initial,
    this.products = const [],
    this.stocks = const [],
    this.selectedId,
    this.message,
    this.query = '',
    this.page = 0,
    this.hasMore = false,
    this.loadingMore = false,
    this.nextPageError = false,
  });

  final LoadStatus status;
  final List<Product> products;
  final List<Stock> stocks;
  final int? selectedId;
  final FeedbackMessage? message;

  /// Última consulta usada, para recarregar depois de criar ou remover.
  final String query;

  /// Última página já carregada (0 antes da primeira).
  final int page;
  final bool hasMore;
  final bool loadingMore;

  /// A última página pedida falhou; a tela não repete sozinha, só ao rolar.
  final bool nextPageError;

  ProductsState copyWith({
    LoadStatus? status,
    List<Product>? products,
    List<Stock>? stocks,
    int? Function()? selectedId,
    FeedbackMessage? Function()? message,
    String? query,
    int? page,
    bool? hasMore,
    bool? loadingMore,
    bool? nextPageError,
  }) {
    return ProductsState(
      status: status ?? this.status,
      products: products ?? this.products,
      stocks: stocks ?? this.stocks,
      selectedId: selectedId != null ? selectedId() : this.selectedId,
      message: message != null ? message() : this.message,
      query: query ?? this.query,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      loadingMore: loadingMore ?? this.loadingMore,
      nextPageError: nextPageError ?? this.nextPageError,
    );
  }

  @override
  List<Object?> get props => [
    status,
    products,
    stocks,
    selectedId,
    message,
    query,
    page,
    hasMore,
    loadingMore,
    nextPageError,
  ];
}

// ------------------------------------------------------------------- bloc

class ProductsBloc extends Bloc<ProductsEvent, ProductsState> {
  ProductsBloc(this._products, this._stocks) : super(const ProductsState()) {
    on<ProductsLoaded>(
      (event, emit) => _load(event.query, emit),
      transformer: restartable(),
    );
    // concurrent: um pedido antigo em voo nao pode segurar o handler apos
    // recarregar; a guarda por loadingMore evita pedidos duplicados.
    on<ProductsNextPageRequested>(_onNextPage, transformer: concurrent());
    on<ProductCreated>(_onCreated);
    on<ProductDeleted>(_onDeleted);
    on<ProductSelected>(
      (event, emit) => emit(state.copyWith(selectedId: () => event.id)),
    );
    on<StocksRequested>(_onStocksRequested);
    on<ProductsMessageShown>(_onMessageShown);
  }

  final ProductRepository _products;
  final StockRepository _stocks;

  /// Muda a cada recarga; uma página pedida antes dela é descartada ao chegar.
  int _generation = 0;

  void _error(Object e, Emitter<ProductsState> emit) =>
      emit(state.copyWith(message: () => FeedbackMessage.error(errorText(e))));

  Future<void> _load(String query, Emitter<ProductsState> emit) async {
    final generation = ++_generation;
    emit(
      state.copyWith(
        status: LoadStatus.loading,
        selectedId: () => null,
        query: query,
        loadingMore: false,
        nextPageError: false,
      ),
    );
    try {
      final result = await _products.listPage(query, 1);
      if (generation != _generation) return;
      emit(
        state.copyWith(
          status: LoadStatus.success,
          products: result.products,
          page: 1,
          hasMore: result.hasMore,
        ),
      );
    } catch (e) {
      if (generation != _generation) return;
      emit(
        state.copyWith(
          status: LoadStatus.failure,
          message: () => FeedbackMessage.error(errorText(e)),
        ),
      );
    }
  }

  Future<void> _onNextPage(
    ProductsNextPageRequested event,
    Emitter<ProductsState> emit,
  ) async {
    if (!state.hasMore ||
        state.loadingMore ||
        state.status != LoadStatus.success) {
      return;
    }
    final generation = _generation;
    final nextPage = state.page + 1;
    emit(state.copyWith(loadingMore: true, nextPageError: false));
    try {
      final result = await _products.listPage(state.query, nextPage);
      if (generation != _generation) return;
      final known = {for (final product in state.products) product.id};
      emit(
        state.copyWith(
          products: [
            ...state.products,
            ...result.products.where((product) => !known.contains(product.id)),
          ],
          page: nextPage,
          hasMore: result.hasMore,
          loadingMore: false,
        ),
      );
    } catch (e) {
      if (generation != _generation) return;
      emit(
        state.copyWith(
          loadingMore: false,
          nextPageError: true,
          message: () => FeedbackMessage.error(errorText(e)),
        ),
      );
    }
  }

  Future<void> _onCreated(
    ProductCreated event,
    Emitter<ProductsState> emit,
  ) async {
    final Product created;
    try {
      created = await _products.create(event.draft);
    } catch (e) {
      _error(e, emit);
      return;
    }
    emit(
      state.copyWith(
        message:
            () => FeedbackMessage.success(
              'Produto "${created.item}" criado com sucesso!',
            ),
      ),
    );

    final stockId = event.stockId;
    final quantity = event.quantity;
    if (stockId != null && quantity != null && quantity > 0) {
      try {
        await _stocks.add(
          stockId: stockId,
          productId: created.id,
          quantity: quantity,
        );
        emit(
          state.copyWith(
            message:
                () => const FeedbackMessage.success(
                  'Estoque adicionado com sucesso!',
                ),
          ),
        );
      } catch (e) {
        _error(e, emit);
      }
    }
    await _load(state.query, emit);
  }

  Future<void> _onDeleted(
    ProductDeleted event,
    Emitter<ProductsState> emit,
  ) async {
    try {
      await _products.delete(event.id);
    } catch (e) {
      _error(e, emit);
      return;
    }
    emit(
      state.copyWith(
        message:
            () =>
                const FeedbackMessage.success('Produto removido com sucesso!'),
      ),
    );
    await _load(state.query, emit);
  }

  Future<void> _onStocksRequested(
    StocksRequested event,
    Emitter<ProductsState> emit,
  ) async {
    try {
      emit(state.copyWith(stocks: await _stocks.list()));
    } catch (e) {
      _error(e, emit);
    }
  }

  /// A falha de carregamento continua visível no lugar da lista até a
  /// próxima consulta; os demais avisos somem depois de exibidos.
  void _onMessageShown(
    ProductsMessageShown event,
    Emitter<ProductsState> emit,
  ) {
    if (state.status == LoadStatus.failure) return;
    emit(state.copyWith(message: () => null));
  }
}
