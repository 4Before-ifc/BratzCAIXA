import 'package:bratzcaixa/core/api_client.dart';
import 'package:bratzcaixa/core/money.dart';
import 'package:bratzcaixa/data/models/cart_item.dart';
import 'package:bratzcaixa/data/models/sale.dart';
import 'package:equatable/equatable.dart';

/// Corpo de `POST /finances/register-sell`, exatamente como em
/// `BratzCORE/docs/contrato-venda.md`. Valores são calculados pela API.
class SaleRequest extends Equatable {
  const SaleRequest({
    required this.id,
    required this.paymentMethod,
    this.receivedCents,
    this.clientId,
    required this.items,
  });

  final String id;
  final String paymentMethod;
  final int? receivedCents;
  final int? clientId;
  final List<CartItem> items;

  Map<String, dynamic> toJson() => {
    'id': id,
    'payment_method': paymentMethod,
    'received_value':
        receivedCents == null ? null : centsToJson(receivedCents!),
    'client_id': clientId,
    'items': [
      for (final item in items)
        {'product_id': item.product.id, 'quantity': item.quantity},
    ],
  };

  @override
  List<Object?> get props => [
    id,
    paymentMethod,
    receivedCents,
    clientId,
    items,
  ];
}

class SalesRepository {
  SalesRepository(this._api);

  final ApiClient _api;

  /// Registra a venda. A API responde 201 (nova) ou 200 (mesmo `id` já
  /// registrado por este caixa); os dois casos devolvem o mesmo formato.
  Future<SaleResult> register(SaleRequest request) async {
    final data = await _api.post('/finances/register-sell', request.toJson());
    return SaleResult.fromJson(data as Map<String, dynamic>);
  }

  /// Vendas do caixa [registerNumber] (últimos 7 dias, pela API).
  Future<List<Sale>> mine(String registerNumber) async {
    final data = await _api.get(
      '/finances/specific/${Uri.encodeComponent(registerNumber)}/sells',
    );
    return (data['sells'] as List? ?? const [])
        .map((json) => Sale.fromJson(json as Map<String, dynamic>))
        .toList();
  }
}
