import 'package:bratzcaixa/core/money.dart';
import 'package:bratzcaixa/data/models/cart_item.dart';
import 'package:flutter/material.dart';

class ProductCartList extends StatelessWidget {
  final bool isLoading;
  final List<CartItem> cartItems;
  final ValueSetter<int> onRemoveItem;
  final bool enabled;

  const ProductCartList({
    super.key,
    required this.isLoading,
    required this.cartItems,
    required this.onRemoveItem,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(230),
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
            decoration: const BoxDecoration(
              color: Color(0xFF2E7DFF),
              borderRadius: BorderRadius.only(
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
          isLoading
              ? const Expanded(
                child: Center(
                  child: CircularProgressIndicator(color: Color(0xFF2E7DFF)),
                ),
              )
              : Expanded(
                child: SingleChildScrollView(
                  child: DataTable(
                    decoration: const BoxDecoration(color: Colors.white),
                    columns: const [
                      DataColumn(label: Text('Item')),
                      DataColumn(label: Text('Código')),
                      DataColumn(label: Text('Qtd.')),
                      DataColumn(label: Text('Valor')),
                      DataColumn(label: Text('Total')),
                      DataColumn(label: Text('Ações')),
                    ],
                    rows:
                        cartItems.map<DataRow>((item) {
                          return DataRow(
                            cells: [
                              DataCell(Text(item.product.item)),
                              DataCell(Text('${item.product.id}')),
                              DataCell(Text('${item.quantity}')),
                              DataCell(
                                Text(formatDecimal(item.product.saleCents)),
                              ),
                              DataCell(Text(formatDecimal(item.lineCents))),
                              DataCell(
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.red,
                                  ),
                                  onPressed:
                                      enabled
                                          ? () => onRemoveItem(item.product.id)
                                          : null,
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
