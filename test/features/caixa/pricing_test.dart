import 'package:bratzcaixa/data/models/cart_item.dart';
import 'package:bratzcaixa/data/models/client.dart';
import 'package:bratzcaixa/data/models/product.dart';
import 'package:bratzcaixa/features/caixa/pricing.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

Client clienteCom(Map<String, double> discounts) =>
    Client(id: 9, cpf: '1', name: 'X', discounts: discounts);

void main() {
  test('totais com desconto por categoria e geral', () {
    final t = computeTotals(carrinho, cliente);
    expect((t.subtotalCents, t.discountCents, t.totalCents), (3597, 440, 3157));
  });

  test('sem cliente não há desconto', () {
    final t = computeTotals(carrinho, null);
    expect((t.subtotalCents, t.discountCents, t.totalCents), (3597, 0, 3597));
  });

  test('carrinho vazio', () {
    expect(
      computeTotals(const [], cliente),
      const CartTotals(subtotalCents: 0, discountCents: 0, totalCents: 0),
    );
  });

  test('arredonda meio para cima', () {
    const vinte = Product(
      id: 9,
      item: 'Bala',
      saleCents: 20,
      quantityInStock: 10,
    );
    final t = computeTotals(const [
      CartItem(product: vinte, quantity: 1),
    ], clienteCom({'geral': 12.5}));
    expect((t.discountCents, t.totalCents), (3, 17));
  });

  test('categoria com acento', () {
    final t = computeTotals(const [
      CartItem(product: chaveiro, quantity: 1),
    ], clienteCom({'acessórios': 10.0}));
    expect(t.discountCents, 420);
  });

  test('categoria do cliente sem geral não afeta outras categorias', () {
    final t = computeTotals(carrinho, clienteCom({'higiene': 15.0}));
    expect(t.discountCents, 390);
  });

  test('produto sem categoria usa geral', () {
    const semCategoria = Product(
      id: 9,
      item: 'X',
      saleCents: 1000,
      quantityInStock: 1,
    );
    final t = computeTotals(const [
      CartItem(product: semCategoria, quantity: 1),
    ], clienteCom({'geral': 10.0}));
    expect(t.discountCents, 100);
  });

  test('desconto acima de 100 limitado', () {
    final t = computeTotals(const [
      CartItem(product: coca, quantity: 1),
    ], clienteCom({'geral': 150.0}));
    expect(t.totalCents, 0);
  });

  test('desconto negativo vira zero', () {
    final t = computeTotals(const [
      CartItem(product: coca, quantity: 1),
    ], clienteCom({'geral': -10.0}));
    expect(t.totalCents, 999);
  });

  test('pagamento permitido', () {
    expect(paymentAllowed('Dinheiro', null, 3157), isFalse);
    expect(paymentAllowed('Dinheiro', 3156, 3157), isFalse);
    expect(paymentAllowed('dinheiro', 3157, 3157), isTrue);
    expect(paymentAllowed('Pix', null, 3157), isTrue);
  });
}
