import 'package:bratzcaixa/core/api_client.dart';
import 'package:bratzcaixa/core/money.dart';
import 'package:bratzcaixa/data/models/product.dart';
import 'package:equatable/equatable.dart';

/// Dados para cadastrar um produto.
class ProductDraft extends Equatable {
  const ProductDraft({
    required this.item,
    this.brand,
    this.category,
    required this.saleCents,
    this.purchaseCents,
    this.expirationDate,
  });

  final String item;
  final String? brand;
  final String? category;
  final int saleCents;
  final int? purchaseCents;
  final String? expirationDate;

  Map<String, dynamic> toJson() => {
    'item': item,
    'brand': brand,
    'category': category,
    'sale_value': centsToJson(saleCents),
    'purchase_value':
        purchaseCents == null ? null : centsToJson(purchaseCents!),
    'expiration_date': expirationDate,
  };

  @override
  List<Object?> get props => [
    item,
    brand,
    category,
    saleCents,
    purchaseCents,
    expirationDate,
  ];
}

class ProductRepository {
  ProductRepository(this._api);

  static const int pageSize = 20;

  final ApiClient _api;

  /// Busca por nome no servidor (`GET /products?item=`), até [pageSize].
  Future<List<Product>> search(String query) async {
    final data = await _api.get(
      '/products',
      query: {if (query.isNotEmpty) 'item': query, 'per_page': '$pageSize'},
    );
    return _products(data['products']);
  }

  Future<Product> getById(int id) async {
    final data = await _api.get('/products/$id');
    return Product.fromJson(data as Map<String, dynamic>);
  }

  Future<Product> create(ProductDraft draft) async {
    final data = await _api.post('/products', draft.toJson());
    return Product.fromJson(data as Map<String, dynamic>);
  }

  Future<void> delete(int id) => _api.delete('/products/$id');

  List<Product> _products(Object? list) =>
      (list as List? ?? const [])
          .map((json) => Product.fromJson(json as Map<String, dynamic>))
          .toList();
}
