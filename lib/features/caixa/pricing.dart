import 'package:bratzcaixa/data/models/cart_item.dart';
import 'package:bratzcaixa/data/models/client.dart';
import 'package:equatable/equatable.dart';

/// Totais exibidos antes de fechar a venda. Seguem as mesmas regras do
/// servidor (`contrato-venda.md`), mas só servem para exibição: depois da
/// venda valem os números devolvidos pela API.
class CartTotals extends Equatable {
  const CartTotals({
    required this.subtotalCents,
    required this.discountCents,
    required this.totalCents,
  });

  final int subtotalCents;
  final int discountCents;
  final int totalCents;

  @override
  List<Object?> get props => [subtotalCents, discountCents, totalCents];
}

CartTotals computeTotals(List<CartItem> cart, Client? client) {
  var subtotal = 0;
  var discount = 0;
  for (final item in cart) {
    final line = item.lineCents;
    subtotal += line;
    final bp = (_percentFor(item, client) * 100).round();
    discount += (line * bp + 5000) ~/ 10000;
  }
  return CartTotals(
    subtotalCents: subtotal,
    discountCents: discount,
    totalCents: subtotal - discount,
  );
}

/// Percentual do cliente para a categoria do produto (em minúsculas), senão
/// `geral`, senão 0. Limitado entre 0 e 100.
double _percentFor(CartItem item, Client? client) {
  if (client == null) return 0;
  final category = item.product.category?.toLowerCase();
  final discounts = client.discounts;
  final pct =
      category != null && discounts.containsKey(category)
          ? discounts[category]!
          : discounts['geral'] ?? 0;
  return pct.clamp(0, 100).toDouble();
}

bool isCashPayment(String method) => method.toLowerCase() == 'dinheiro';

/// Em dinheiro, o valor recebido precisa cobrir o total. As demais formas
/// não pedem valor recebido.
bool paymentAllowed(String method, int? receivedCents, int totalCents) =>
    !isCashPayment(method) ||
    (receivedCents != null && receivedCents >= totalCents);
