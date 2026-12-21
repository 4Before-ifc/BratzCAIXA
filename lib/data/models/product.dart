import 'package:bratzcaixa/core/money.dart';
import 'package:equatable/equatable.dart';

class Product extends Equatable {
  const Product({
    required this.id,
    required this.item,
    this.brand,
    this.category,
    required this.saleCents,
    this.purchaseCents,
    required this.quantityInStock,
    int? quantityAvailableForSale,
    this.expirationDate,
  }) : quantityAvailableForSale = quantityAvailableForSale ?? quantityInStock;

  factory Product.fromJson(Map<String, dynamic> json) {
    final purchase = json['purchase_value'] as num?;
    final quantityInStock = (json['quantity_in_stock'] as num?)?.toInt() ?? 0;
    return Product(
      id: json['id'] as int,
      item: json['item'] as String? ?? '',
      brand: json['brand'] as String?,
      category: json['category'] as String?,
      saleCents: centsFromJson(json['sale_value'] as num? ?? 0),
      purchaseCents: purchase == null ? null : centsFromJson(purchase),
      quantityInStock: quantityInStock,
      // API antiga não traz o campo: cai para a soma de todos os estoques.
      quantityAvailableForSale:
          (json['quantity_available_for_sale'] as num?)?.toInt(),
      expirationDate: json['expiration_date'] as String?,
    );
  }

  final int id;
  final String item;
  final String? brand;
  final String? category;
  final int saleCents;
  final int? purchaseCents;

  /// Soma das quantidades em todos os estoques.
  final int quantityInStock;

  /// Quantidade no estoque `Geral`, o único que a venda debita.
  final int quantityAvailableForSale;
  final String? expirationDate;

  @override
  List<Object?> get props => [
    id,
    item,
    brand,
    category,
    saleCents,
    purchaseCents,
    quantityInStock,
    quantityAvailableForSale,
    expirationDate,
  ];
}
