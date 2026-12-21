import 'package:bratzcaixa/components/header.dart';
import 'package:bratzcaixa/components/product_action_buttons.dart';
import 'package:bratzcaixa/components/product_list.dart';
import 'package:bratzcaixa/components/product_search_header.dart';
import 'package:bratzcaixa/core/money.dart';
import 'package:bratzcaixa/data/repositories/product_repository.dart';
import 'package:bratzcaixa/data/repositories/stock_repository.dart';
import 'package:bratzcaixa/features/products/products_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Rota `/products`: cria o [ProductsBloc] e carrega a lista.
class ProductsScreen extends StatelessWidget {
  const ProductsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create:
          (context) => ProductsBloc(
            context.read<ProductRepository>(),
            context.read<StockRepository>(),
          )..add(const ProductsLoaded()),
      child: const Scaffold(
        body: SafeArea(
          child: Column(
            children: [HeaderBar(), Expanded(child: ProductsPageBody())],
          ),
        ),
      ),
    );
  }
}

class ProductsPageBody extends StatefulWidget {
  const ProductsPageBody({super.key});
  static const Color mustardYellow = Color(0xE6E6B23A);

  @override
  State<ProductsPageBody> createState() => _ProductsPageBodyState();
}

class _ProductsPageBodyState extends State<ProductsPageBody> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _itemController = TextEditingController();
  final TextEditingController _brandController = TextEditingController();
  final TextEditingController _purchaseValueController =
      TextEditingController();
  final TextEditingController _saleValueController = TextEditingController();
  final TextEditingController _expirationDateController =
      TextEditingController();
  final TextEditingController _categoryController = TextEditingController();
  final TextEditingController _stockQuantityController =
      TextEditingController();

  final ScrollController _listScrollController = ScrollController();

  /// Distância do fim da lista, em pixels, a partir da qual a próxima página é pedida.
  static const double _loadMoreThreshold = 200;

  ProductsBloc get _bloc => context.read<ProductsBloc>();

  @override
  void initState() {
    super.initState();
    _listScrollController.addListener(_loadMoreIfNearEnd);
  }

  /// Pede a próxima página quando a rolagem chega perto do fim (ou quando a
  /// lista cabe na tela e não há o que rolar).
  void _loadMoreIfNearEnd() {
    if (!mounted || !_listScrollController.hasClients) return;
    final state = _bloc.state;
    if (!state.hasMore || state.loadingMore) return;
    final position = _listScrollController.position;
    if (position.maxScrollExtent - position.pixels <= _loadMoreThreshold) {
      _bloc.add(const ProductsNextPageRequested());
    }
  }

  @override
  void dispose() {
    _listScrollController.dispose();
    _searchController.dispose();
    _itemController.dispose();
    _brandController.dispose();
    _purchaseValueController.dispose();
    _saleValueController.dispose();
    _expirationDateController.dispose();
    _categoryController.dispose();
    _stockQuantityController.dispose();
    super.dispose();
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  void _clearForm() {
    _itemController.clear();
    _brandController.clear();
    _purchaseValueController.clear();
    _saleValueController.clear();
    _expirationDateController.clear();
    _categoryController.clear();
    _stockQuantityController.clear();
  }

  void _showCreateProductDialog() {
    final bloc = _bloc;
    _clearForm();
    bloc.add(const StocksRequested());
    int? selectedStockId;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return BlocBuilder<ProductsBloc, ProductsState>(
              bloc: bloc,
              buildWhen:
                  (previous, current) => previous.stocks != current.stocks,
              builder: (context, state) {
                final stocks = state.stocks;
                final stockId =
                    selectedStockId ??
                    (stocks.isEmpty ? null : stocks.first.id);
                return AlertDialog(
                  title: const Text('Novo Produto'),
                  content: SizedBox(
                    width: 500,
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextField(
                            controller: _itemController,
                            decoration: const InputDecoration(
                              labelText: 'Item*',
                            ),
                          ),
                          TextField(
                            controller: _brandController,
                            decoration: const InputDecoration(
                              labelText: 'Marca',
                            ),
                          ),
                          TextField(
                            controller: _categoryController,
                            decoration: const InputDecoration(
                              labelText: 'Categoria',
                            ),
                          ),
                          TextField(
                            controller: _purchaseValueController,
                            decoration: const InputDecoration(
                              labelText: 'Valor de Compra',
                            ),
                            keyboardType: TextInputType.number,
                          ),
                          TextField(
                            controller: _saleValueController,
                            decoration: const InputDecoration(
                              labelText: 'Valor de Venda*',
                            ),
                            keyboardType: TextInputType.number,
                          ),
                          TextField(
                            controller: _expirationDateController,
                            decoration: const InputDecoration(
                              labelText: 'Validade (DD-MM-AAAA)',
                            ),
                          ),
                          const Divider(height: 30),
                          const Text(
                            'Estoque Inicial (Opcional)',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButton<int>(
                                  isExpanded: true,
                                  value: stockId,
                                  hint: const Text('Local de Estoque'),
                                  items:
                                      stocks.map<DropdownMenuItem<int>>((
                                        stock,
                                      ) {
                                        return DropdownMenuItem<int>(
                                          value: stock.id,
                                          child: Text(stock.name),
                                        );
                                      }).toList(),
                                  onChanged: (value) {
                                    setDialogState(
                                      () => selectedStockId = value,
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: _stockQuantityController,
                                  decoration: const InputDecoration(
                                    labelText: 'Quantidade',
                                  ),
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancelar'),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        final saleCents = parseMoneyInput(
                          _saleValueController.text,
                        );
                        if (_itemController.text.isEmpty || saleCents == null) {
                          _showError('Item e Valor de Venda são obrigatórios.');
                        } else {
                          final productData = ProductDraft(
                            item: _itemController.text,
                            brand:
                                _brandController.text.isEmpty
                                    ? null
                                    : _brandController.text,
                            category:
                                _categoryController.text.isEmpty
                                    ? null
                                    : _categoryController.text,
                            purchaseCents: parseMoneyInput(
                              _purchaseValueController.text,
                            ),
                            saleCents: saleCents,
                            expirationDate:
                                _expirationDateController.text.isEmpty
                                    ? null
                                    : _expirationDateController.text,
                          );
                          bloc.add(
                            ProductCreated(
                              productData,
                              stockId: stockId,
                              quantity: int.tryParse(
                                _stockQuantityController.text,
                              ),
                            ),
                          );
                          Navigator.of(context).pop();
                        }
                      },
                      child: const Text('Salvar'),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  void _showDeleteConfirmationDialog() {
    final selectedId = _bloc.state.selectedId;
    if (selectedId == null) {
      _showError('Nenhum produto selecionado para remover.');
      return;
    }
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Confirmar Remoção'),
            content: const Text(
              'Tem certeza que deseja remover o produto selecionado?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancelar'),
              ),
              ElevatedButton(
                onPressed: () {
                  _bloc.add(ProductDeleted(selectedId));
                  Navigator.of(context).pop();
                },
                child: const Text('Confirmar'),
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProductsBloc, ProductsState>(
      listenWhen:
          (previous, current) =>
              current.message != null && current.message != previous.message,
      listener: (context, state) {
        final message = state.message!;
        message.isError ? _showError(message.text) : _showSuccess(message.text);
        context.read<ProductsBloc>().add(const ProductsMessageShown());
      },
      builder: (context, state) {
        if (state.hasMore && !state.loadingMore && !state.nextPageError) {
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => _loadMoreIfNearEnd(),
          );
        }
        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF2B2B2B), Color(0xFF1F1F1F)],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(36.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ProductSearchHeader(
                        title: 'Produtos',
                        searchController: _searchController,
                        onSearch: (value) => _bloc.add(ProductsLoaded(value)),
                      ),
                      const Spacer(),
                      ProductActionButtons(
                        onAddNew: _showCreateProductDialog,
                        onRemoveSelected: _showDeleteConfirmationDialog,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  flex: 4,
                  child: ProductList(
                    isLoading: state.status == LoadStatus.loading,
                    error:
                        state.status == LoadStatus.failure
                            ? state.message?.text
                            : null,
                    products: state.products,
                    selectedProductId: state.selectedId,
                    onSelectionChanged:
                        (product, isSelected) => _bloc.add(
                          ProductSelected(
                            (isSelected ?? false) ? product.id : null,
                          ),
                        ),
                    headerColor: ProductsPageBody.mustardYellow,
                    scrollController: _listScrollController,
                    loadingMore: state.loadingMore,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
