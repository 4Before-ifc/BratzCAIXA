import 'package:bratzcaixa/core/money.dart';
import 'package:bratzcaixa/data/models/product.dart';
import 'package:flutter/material.dart';

class ProductList extends StatelessWidget {
  final bool isLoading;
  final String? error;
  final List<Product> products;
  final int? selectedProductId;
  final void Function(Product product, bool? isSelected) onSelectionChanged;
  final Color headerColor;

  /// Controla a rolagem vertical da tabela (rolagem infinita).
  final ScrollController? scrollController;

  /// Mostra o indicador de carregamento no rodapé.
  final bool loadingMore;

  const ProductList({
    super.key,
    required this.isLoading,
    this.error,
    required this.products,
    this.selectedProductId,
    required this.onSelectionChanged,
    this.headerColor = Colors.blue,
    this.scrollController,
    this.loadingMore = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        boxShadow: const [
          BoxShadow(
            color: Colors.black45,
            blurRadius: 12,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: headerColor,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: const Text(
              'Lista de Produtos',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child:
                isLoading
                    ? Center(
                      child: CircularProgressIndicator(color: headerColor),
                    )
                    : error != null
                    ? Center(
                      child: Text(
                        error!,
                        style: const TextStyle(color: Colors.black54),
                      ),
                    )
                    : SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SingleChildScrollView(
                        controller: scrollController,
                        child: Column(
                          children: [
                            DataTable(
                              columns: const [
                                DataColumn(label: Text('Item')),
                                DataColumn(label: Text('Marca')),
                                DataColumn(label: Text('Categoria')),
                                DataColumn(label: Text('Preço')),
                                DataColumn(label: Text('Qtd. Estoque')),
                                DataColumn(label: Text('Validade')),
                              ],
                              rows:
                                  products.map<DataRow>((product) {
                                    return DataRow(
                                      selected: selectedProductId == product.id,
                                      onSelectChanged: (isSelected) {
                                        onSelectionChanged(product, isSelected);
                                      },
                                      cells: [
                                        DataCell(Text(product.item)),
                                        DataCell(Text(product.brand ?? 'N/A')),
                                        DataCell(
                                          Text(product.category ?? 'N/A'),
                                        ),
                                        DataCell(
                                          Text(formatMoney(product.saleCents)),
                                        ),
                                        DataCell(
                                          Text('${product.quantityInStock}'),
                                        ),
                                        DataCell(
                                          Text(product.expirationDate ?? 'N/A'),
                                        ),
                                      ],
                                    );
                                  }).toList(),
                            ),
                            if (loadingMore)
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: CircularProgressIndicator(
                                  color: headerColor,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
          ),
        ],
      ),
    );
  }
}
