import 'package:bratzcaixa/components/change_display.dart';
import 'package:bratzcaixa/components/header.dart';
import 'package:bratzcaixa/components/product_cart_list.dart';
import 'package:bratzcaixa/components/product_search_code_field.dart';
import 'package:bratzcaixa/components/product_search_name_field.dart';
import 'package:bratzcaixa/components/receipt_display.dart';
import 'package:bratzcaixa/components/totals_display.dart';
import 'package:bratzcaixa/components/unit_value_display.dart';
import 'package:bratzcaixa/core/money.dart';
import 'package:bratzcaixa/data/models/product.dart';
import 'package:bratzcaixa/data/repositories/client_repository.dart';
import 'package:bratzcaixa/data/repositories/product_repository.dart';
import 'package:bratzcaixa/data/repositories/sales_repository.dart';
import 'package:bratzcaixa/features/caixa/caixa_bloc.dart';
import 'package:bratzcaixa/features/caixa/pricing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

const List<String> _paymentMethods = [
  'Dinheiro',
  'Pix',
  'Débito',
  'Crédito',
  'Vale',
  'Cheque',
];

/// Rota `/system`: cria o [CaixaBloc] da tela.
class SystemScreen extends StatelessWidget {
  const SystemScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create:
          (context) => CaixaBloc(
            context.read<ProductRepository>(),
            context.read<ClientRepository>(),
            context.read<SalesRepository>(),
          ),
      child: const SystemView(),
    );
  }
}

class SystemView extends StatelessWidget {
  const SystemView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(
        child: Column(
          children: [HeaderBar(), Expanded(child: SystemPageBody())],
        ),
      ),
    );
  }
}

class SystemPageBody extends StatefulWidget {
  const SystemPageBody({super.key});

  @override
  State<SystemPageBody> createState() => _SystemPageBodyState();
}

class _SystemPageBodyState extends State<SystemPageBody> {
  final TextEditingController _searchControllerName = TextEditingController();
  final TextEditingController _searchControllerCode = TextEditingController();
  final LayerLink _layerLink = LayerLink();
  final TextEditingController _valorRecebidoController =
      TextEditingController();
  final TextEditingController _clientSearchController = TextEditingController();

  CaixaBloc get _bloc => context.read<CaixaBloc>();

  @override
  void dispose() {
    _searchControllerName.dispose();
    _searchControllerCode.dispose();
    _valorRecebidoController.dispose();
    _clientSearchController.dispose();
    super.dispose();
  }

  void _resetSearch() {
    _searchControllerName.clear();
    _searchControllerCode.clear();
    FocusScope.of(context).unfocus();
    _bloc.add(const CaixaProductQueryChanged(''));
  }

  void _pickProduct(Product product) {
    _bloc.add(CaixaProductPicked(product));
    _resetSearch();
  }

  void _submitCode(String code) {
    _bloc.add(CaixaProductCodeSubmitted(code));
    _resetSearch();
  }

  Future<void> _showPaymentDialog() {
    final bloc = _bloc;
    final totalCents = bloc.state.totals.totalCents;
    String selectedPaymentMethod = 'Dinheiro';
    _valorRecebidoController.clear();

    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final isCash = isCashPayment(selectedPaymentMethod);
            final receivedCents = parseMoneyInput(
              _valorRecebidoController.text,
            );
            final isConfirmButtonEnabled = paymentAllowed(
              selectedPaymentMethod,
              receivedCents,
              totalCents,
            );
            final troco =
                isCash && isConfirmButtonEnabled
                    ? receivedCents! - totalCents
                    : 0;

            return AlertDialog(
              title: const Text('Finalizar Venda'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Total a Pagar: ${formatMoney(totalCents)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text('Forma de Pagamento:'),
                    DropdownButton<String>(
                      value: selectedPaymentMethod,
                      isExpanded: true,
                      items:
                          _paymentMethods
                              .map(
                                (String value) => DropdownMenuItem<String>(
                                  value: value,
                                  child: Text(value),
                                ),
                              )
                              .toList(),
                      onChanged:
                          (String? newValue) => setDialogState(
                            () => selectedPaymentMethod = newValue!,
                          ),
                    ),
                    if (isCash)
                      Column(
                        children: [
                          const SizedBox(height: 20),
                          TextField(
                            controller: _valorRecebidoController,
                            decoration: const InputDecoration(
                              labelText: 'Valor Recebido',
                            ),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            onChanged: (_) => setDialogState(() {}),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Troco: ${formatMoney(troco)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              actions: <Widget>[
                TextButton(
                  child: const Text('Cancelar'),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                ElevatedButton(
                  onPressed:
                      isConfirmButtonEnabled
                          ? () {
                            Navigator.of(context).pop();
                            bloc.add(
                              CaixaPaymentSubmitted(
                                selectedPaymentMethod,
                                isCash ? receivedCents : null,
                              ),
                            );
                          }
                          : null,
                  child: const Text('Confirmar Pagamento'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showClientSearchDialog() {
    final bloc = _bloc;
    _clientSearchController.clear();
    bloc.add(const CaixaClientQueryChanged(''));

    return showDialog(
      context: context,
      builder: (context) {
        return BlocProvider.value(
          value: bloc,
          child: AlertDialog(
            title: const Text('Identificar Cliente'),
            content: SizedBox(
              width: 400,
              height: 300,
              child: Column(
                children: [
                  TextField(
                    controller: _clientSearchController,
                    autofocus: true,
                    decoration: const InputDecoration(
                      hintText: 'Buscar por nome ou CPF...',
                    ),
                    onChanged:
                        (query) => bloc.add(CaixaClientQueryChanged(query)),
                  ),
                  Expanded(
                    child: BlocBuilder<CaixaBloc, CaixaState>(
                      buildWhen:
                          (previous, current) =>
                              previous.clientResults != current.clientResults,
                      builder: (context, state) {
                        return ListView.builder(
                          itemCount: state.clientResults.length,
                          itemBuilder: (context, index) {
                            final client = state.clientResults[index];
                            return ListTile(
                              title: Text(client.name),
                              onTap: () {
                                bloc.add(CaixaClientSelected(client));
                                Navigator.of(context).pop();
                              },
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  bloc.add(const CaixaClientSelected(null));
                  Navigator.of(context).pop();
                },
                child: const Text('Remover Cliente'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Fechar'),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showMessage(BuildContext context, CaixaState state) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(state.message!.text)));
    context.read<CaixaBloc>().add(const CaixaMessageShown());
  }

  Widget _titleBar() => Container(
    height: 44,
    width: 700,
    decoration: BoxDecoration(
      color: const Color(0xFF2E7DFF),
      borderRadius: BorderRadius.circular(6),
      boxShadow: const [
        BoxShadow(color: Colors.black45, blurRadius: 8, offset: Offset(0, 3)),
      ],
    ),
    alignment: Alignment.center,
    child: const Text(
      'CAIXA ABERTO',
      style: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w700,
        fontSize: 18,
        letterSpacing: 1.0,
      ),
    ),
  );

  Widget _buildClientButton(CaixaState state) {
    final client = state.client;
    return Container(
      width: 400,
      height: 40,
      margin: const EdgeInsets.only(top: 20),
      child: OutlinedButton.icon(
        icon: Icon(
          client != null ? Icons.person : Icons.person_add,
          color: Colors.white,
        ),
        label: Text(
          client != null ? client.name : 'Identificar Cliente',
          style: const TextStyle(color: Colors.white),
        ),
        onPressed: state.submitting ? null : _showClientSearchDialog,
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: Colors.white54),
        ),
      ),
    );
  }

  Widget _finalizarVendaButton(CaixaState state) => Container(
    width: 400,
    height: 60,
    margin: const EdgeInsets.only(top: 20),
    child: ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.green,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      onPressed:
          state.cart.isEmpty || state.submitting ? null : _showPaymentDialog,
      child: const Text(
        'Finalizar Venda',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    ),
  );

  Widget _buildSearchResultsOverlay(List<Product> results) =>
      CompositedTransformFollower(
        link: _layerLink,
        showWhenUnlinked: false,
        offset: const Offset(0.0, 108.0),
        child: Material(
          elevation: 4.0,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: 400,
            constraints: const BoxConstraints(maxHeight: 220),
            child: ListView.builder(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              itemCount: results.length,
              itemBuilder: (context, index) {
                final product = results[index];
                return ListTile(
                  title: Text(product.item),
                  subtitle: Text(formatMoney(product.saleCents)),
                  trailing: Text(
                    'Estoque: ${product.quantityAvailableForSale}',
                  ),
                  onTap: () => _pickProduct(product),
                );
              },
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CaixaBloc, CaixaState>(
      listenWhen:
          (previous, current) =>
              current.message != null && current.message != previous.message,
      listener: _showMessage,
      builder: (context, state) {
        final totals = state.displayTotals;
        final lastItemValue =
            state.cart.isNotEmpty ? state.cart.last.product.saleCents : 0;
        final result = state.lastResult;

        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF2B2B2B), Color(0xFF1F1F1F)],
            ),
          ),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.all(36.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _titleBar(),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ProductSearchNameField(
                              layerLink: _layerLink,
                              controller: _searchControllerName,
                              isLoading: state.searching,
                              enabled: !state.submitting,
                              onChanged:
                                  (query) => context.read<CaixaBloc>().add(
                                    CaixaProductQueryChanged(query),
                                  ),
                              onSubmitted: (_) {
                                final current = context.read<CaixaBloc>().state;
                                if (!current.searching &&
                                    current.productResults.isNotEmpty) {
                                  _pickProduct(current.productResults.first);
                                }
                              },
                            ),
                            UnitValueDisplay(value: lastItemValue),
                          ],
                        ),
                        ProductSearchCodeField(
                          controller: _searchControllerCode,
                          onSubmitted: _submitCode,
                          enabled: !state.submitting,
                        ),
                        _buildClientButton(state),
                        _finalizarVendaButton(state),
                      ],
                    ),
                    const SizedBox(width: 50),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: ProductCartList(
                              isLoading: false,
                              cartItems: state.cart,
                              enabled: !state.submitting,
                              onRemoveItem:
                                  (productId) => context.read<CaixaBloc>().add(
                                    CaixaItemRemoved(productId),
                                  ),
                            ),
                          ),
                          TotalsDisplay(
                            subtotal: totals.subtotalCents,
                            discount: totals.discountCents,
                            total: totals.totalCents,
                            clientName: state.client?.name,
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: ReceiptDisplay(
                                  value: result?.receivedCents ?? 0,
                                ),
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                child: ChangeDisplay(
                                  value: result?.changeCents ?? 0,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (state.productResults.isNotEmpty && !state.submitting)
                _buildSearchResultsOverlay(state.productResults),
            ],
          ),
        );
      },
    );
  }
}
