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
    discount += _lineDiscount(line, _percentFor(item, client));
  }
  return CartTotals(
    subtotalCents: subtotal,
    discountCents: discount,
    totalCents: subtotal - discount,
  );
}

/// `line × pct / 100`, arredondado para centavos (meio para cima), com o
/// percentual exato como o servidor (`Decimal(str(pct))`). Usa [BigInt] para
/// não perder precisão (no web, `int` é `double`).
int _lineDiscount(int lineCents, double pct) {
  final (numerator, denominator) = _exactFraction(pct);
  final scaled = BigInt.from(lineCents) * numerator * BigInt.two;
  final divisor = BigInt.from(100) * denominator;
  return ((scaled + divisor) ~/ (divisor * BigInt.two)).toInt();
}

/// Fração exata da representação decimal mais curta de [value]
/// (`12.345` -> 12345/1000, `1e-5` -> 1/100000). [value] não é negativo.
(BigInt, BigInt) _exactFraction(double value) {
  final text = value.toString().toLowerCase();
  final parts = text.split('e');
  var exponent = parts.length > 1 ? int.parse(parts[1]) : 0;
  final mantissa = parts[0].split('.');
  final decimals = mantissa.length > 1 ? mantissa[1] : '';
  final digits = BigInt.parse('${mantissa[0]}$decimals');
  exponent -= decimals.length;
  return exponent >= 0
      ? (digits * BigInt.from(10).pow(exponent), BigInt.one)
      : (digits, BigInt.from(10).pow(-exponent));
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
