import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:bratzcaixa/core/api_client.dart';
import 'package:bratzcaixa/data/models/cart_item.dart';
import 'package:bratzcaixa/data/models/client.dart';
import 'package:bratzcaixa/data/models/product.dart';
import 'package:bratzcaixa/data/models/sale.dart';
import 'package:bratzcaixa/data/repositories/client_repository.dart';
import 'package:bratzcaixa/data/repositories/product_repository.dart';
import 'package:bratzcaixa/data/repositories/sales_repository.dart';
import 'package:bratzcaixa/features/caixa/pricing.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

// ---------------------------------------------------------------- eventos

sealed class CaixaEvent extends Equatable {
  const CaixaEvent();

  @override
  List<Object?> get props => [];
}

/// Texto da busca por nome. Espera o operador parar de digitar.
final class CaixaProductQueryChanged extends CaixaEvent {
  const CaixaProductQueryChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

final class CaixaProductCodeSubmitted extends CaixaEvent {
  const CaixaProductCodeSubmitted(this.code);

  final String code;

  @override
  List<Object?> get props => [code];
}

final class CaixaProductPicked extends CaixaEvent {
  const CaixaProductPicked(this.product);

  final Product product;

  @override
  List<Object?> get props => [product];
}

final class CaixaItemRemoved extends CaixaEvent {
  const CaixaItemRemoved(this.productId);

  final int productId;

  @override
  List<Object?> get props => [productId];
}

final class CaixaClientQueryChanged extends CaixaEvent {
  const CaixaClientQueryChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

/// `null` remove o cliente da venda.
final class CaixaClientSelected extends CaixaEvent {
  const CaixaClientSelected(this.client);

  final Client? client;

  @override
  List<Object?> get props => [client];
}

final class CaixaPaymentSubmitted extends CaixaEvent {
  const CaixaPaymentSubmitted(this.method, this.receivedCents);

  final String method;
  final int? receivedCents;

  @override
  List<Object?> get props => [method, receivedCents];
}

final class CaixaMessageShown extends CaixaEvent {
  const CaixaMessageShown();
}

// ----------------------------------------------------------------- estado

enum CaixaMessageKind { success, error }

class CaixaMessage extends Equatable {
  const CaixaMessage.success(this.text) : kind = CaixaMessageKind.success;
  const CaixaMessage.error(this.text) : kind = CaixaMessageKind.error;

  final CaixaMessageKind kind;
  final String text;

  @override
  List<Object?> get props => [kind, text];
}

class CaixaState extends Equatable {
  const CaixaState({
    this.cart = const [],
    this.client,
    this.productResults = const [],
    this.clientResults = const [],
    this.searching = false,
    this.submitting = false,
    this.pendingSaleId,
    this.lastResult,
    this.message,
  });

  final List<CartItem> cart;
  final Client? client;
  final List<Product> productResults;
  final List<Client> clientResults;
  final bool searching;
  final bool submitting;

  /// `id` da venda em andamento; reaproveitado nas novas tentativas.
  final String? pendingSaleId;

  /// Valores devolvidos pela API na última venda registrada.
  final SaleResult? lastResult;
  final CaixaMessage? message;

  CartTotals get totals => computeTotals(cart, client);

  /// Totais da tela: depois da venda, os devolvidos pela API; ao começar um
  /// carrinho novo, de novo os calculados localmente.
  CartTotals get displayTotals {
    final result = lastResult;
    if (cart.isEmpty && result != null) {
      return CartTotals(
        subtotalCents: result.subtotalCents,
        discountCents: result.discountCents,
        totalCents: result.totalCents,
      );
    }
    return totals;
  }

  CaixaState copyWith({
    List<CartItem>? cart,
    Client? Function()? client,
    List<Product>? productResults,
    List<Client>? clientResults,
    bool? searching,
    bool? submitting,
    String? Function()? pendingSaleId,
    SaleResult? Function()? lastResult,
    CaixaMessage? Function()? message,
  }) {
    return CaixaState(
      cart: cart ?? this.cart,
      client: client != null ? client() : this.client,
      productResults: productResults ?? this.productResults,
      clientResults: clientResults ?? this.clientResults,
      searching: searching ?? this.searching,
      submitting: submitting ?? this.submitting,
      pendingSaleId:
          pendingSaleId != null ? pendingSaleId() : this.pendingSaleId,
      lastResult: lastResult != null ? lastResult() : this.lastResult,
      message: message != null ? message() : this.message,
    );
  }

  @override
  List<Object?> get props => [
    cart,
    client,
    productResults,
    clientResults,
    searching,
    submitting,
    pendingSaleId,
    lastResult,
    message,
  ];
}

// ------------------------------------------------------------------- bloc

class CaixaBloc extends Bloc<CaixaEvent, CaixaState> {
  CaixaBloc(
    this._products,
    this._clients,
    this._sales, {
    String Function()? newId,
  }) : _newId = newId ?? const Uuid().v4,
       super(const CaixaState()) {
    on<CaixaProductQueryChanged>(_onProductQuery, transformer: restartable());
    on<CaixaProductCodeSubmitted>(_onProductCode);
    on<CaixaProductPicked>(_onProductPicked);
    on<CaixaItemRemoved>(_onItemRemoved);
    on<CaixaClientQueryChanged>(_onClientQuery, transformer: restartable());
    on<CaixaClientSelected>(_onClientSelected);
    on<CaixaPaymentSubmitted>(_onPayment, transformer: droppable());
    on<CaixaMessageShown>(
      (event, emit) => emit(state.copyWith(message: () => null)),
    );
  }

  static const Duration searchDebounce = Duration(milliseconds: 300);
  static const String saleSuccess = 'Venda registrada com sucesso!';
  static const String cashTooLow = 'Valor recebido menor que o total.';
  static const String unexpectedError = 'Erro inesperado. Tente novamente.';

  final ProductRepository _products;
  final ClientRepository _clients;
  final SalesRepository _sales;
  final String Function() _newId;

  static String _errorText(Object error) =>
      error is ApiException ? error.message : unexpectedError;

  Future<void> _onProductQuery(
    CaixaProductQueryChanged event,
    Emitter<CaixaState> emit,
  ) async {
    final query = event.query.trim();
    if (query.isEmpty) {
      emit(state.copyWith(productResults: const [], searching: false));
      return;
    }
    // Marca a busca já na digitação: até a resposta chegar, os resultados
    // na tela são de um texto antigo e não podem ser escolhidos com Enter.
    emit(state.copyWith(searching: true));
    await Future<void>.delayed(searchDebounce);
    if (emit.isDone) return;

    try {
      final results = await _products.search(query);
      emit(state.copyWith(productResults: results, searching: false));
    } catch (e) {
      emit(
        state.copyWith(
          searching: false,
          message: () => CaixaMessage.error(_errorText(e)),
        ),
      );
    }
  }

  Future<void> _onProductCode(
    CaixaProductCodeSubmitted event,
    Emitter<CaixaState> emit,
  ) async {
    if (state.submitting) return;
    final code = event.code.trim();
    if (code.isEmpty) return;
    final notFound = CaixaMessage.error(
      'Produto com ID "$code" não encontrado.',
    );
    final id = int.tryParse(code);
    if (id == null) {
      emit(state.copyWith(message: () => notFound));
      return;
    }

    emit(state.copyWith(searching: true));
    try {
      final product = await _products.getById(id);
      emit(state.copyWith(searching: false, productResults: const []));
      _addToCart(
        product,
        emit,
        const CaixaMessage.success(
          'Produto encontrado e adicionado ao carrinho!',
        ),
      );
    } on ApiException catch (e) {
      emit(
        state.copyWith(
          searching: false,
          message:
              () =>
                  e.statusCode == 404
                      ? notFound
                      : CaixaMessage.error(e.message),
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          searching: false,
          message: () => CaixaMessage.error(_errorText(e)),
        ),
      );
    }
  }

  void _onProductPicked(CaixaProductPicked event, Emitter<CaixaState> emit) {
    if (state.submitting) return;
    emit(state.copyWith(productResults: const []));
    _addToCart(
      event.product,
      emit,
      const CaixaMessage.success('Produto adicionado ao carrinho!'),
    );
  }

  /// Soma uma unidade de [product], respeitando o estoque `Geral` conhecido. É só um
  /// aviso antecipado: quem decide o estoque é a API.
  void _addToCart(
    Product product,
    Emitter<CaixaState> emit,
    CaixaMessage onSuccess,
  ) {
    // A busca por código termina depois de um possível início de envio.
    if (state.submitting) return;
    final index = state.cart.indexWhere((i) => i.product.id == product.id);
    final inCart = index >= 0 ? state.cart[index].quantity : 0;
    if (inCart + 1 > product.quantityAvailableForSale) {
      emit(
        state.copyWith(
          message:
              () => CaixaMessage.error(
                'Estoque insuficiente para ${product.item}. '
                'Disponível: ${product.quantityAvailableForSale}',
              ),
        ),
      );
      return;
    }

    final cart = [...state.cart];
    if (index >= 0) {
      cart[index] = CartItem(product: product, quantity: inCart + 1);
    } else {
      cart.add(CartItem(product: product, quantity: 1));
    }
    emit(
      state.copyWith(
        cart: cart,
        pendingSaleId: () => null,
        lastResult: state.cart.isEmpty ? () => null : null,
        message: () => onSuccess,
      ),
    );
  }

  void _onItemRemoved(CaixaItemRemoved event, Emitter<CaixaState> emit) {
    if (state.submitting) return;
    emit(
      state.copyWith(
        cart: state.cart.where((i) => i.product.id != event.productId).toList(),
        pendingSaleId: () => null,
      ),
    );
  }

  Future<void> _onClientQuery(
    CaixaClientQueryChanged event,
    Emitter<CaixaState> emit,
  ) async {
    final query = event.query.trim();
    if (query.length < 2) {
      emit(state.copyWith(clientResults: const []));
      return;
    }
    try {
      final results = await _clients.search(query);
      emit(state.copyWith(clientResults: results));
    } catch (e) {
      emit(state.copyWith(message: () => CaixaMessage.error(_errorText(e))));
    }
  }

  void _onClientSelected(CaixaClientSelected event, Emitter<CaixaState> emit) {
    if (state.submitting) return;
    final changed = event.client != state.client;
    emit(
      state.copyWith(
        client: () => event.client,
        clientResults: const [],
        pendingSaleId: changed ? () => null : null,
      ),
    );
  }

  Future<void> _onPayment(
    CaixaPaymentSubmitted event,
    Emitter<CaixaState> emit,
  ) async {
    if (state.submitting || state.cart.isEmpty) return;
    final cash = isCashPayment(event.method);
    if (!paymentAllowed(
      event.method,
      event.receivedCents,
      state.totals.totalCents,
    )) {
      emit(state.copyWith(message: () => const CaixaMessage.error(cashTooLow)));
      return;
    }

    final saleId = state.pendingSaleId ?? _newId();
    emit(state.copyWith(submitting: true, pendingSaleId: () => saleId));
    try {
      final result = await _sales.register(
        SaleRequest(
          id: saleId,
          paymentMethod: event.method,
          receivedCents: cash ? event.receivedCents : null,
          clientId: state.client?.id,
          items: state.cart,
        ),
      );
      emit(
        CaixaState(
          lastResult: result,
          message: const CaixaMessage.success(saleSuccess),
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          submitting: false,
          message: () => CaixaMessage.error(_errorText(e)),
        ),
      );
    }
  }
}
