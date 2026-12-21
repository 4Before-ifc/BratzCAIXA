import 'package:bratzcaixa/data/models/cart_item.dart';
import 'package:bratzcaixa/data/models/client.dart';
import 'package:bratzcaixa/data/models/product.dart';
import 'package:bratzcaixa/data/models/sale.dart';
import 'package:bratzcaixa/data/models/session.dart';
import 'package:bratzcaixa/data/models/stock.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Product.fromJson lê dinheiro como centavos', () {
    final p = Product.fromJson({
      'id': 1,
      'item': 'Shampoo',
      'brand': 'Seda',
      'category': 'Higiene',
      'sale_value': 12.99,
      'purchase_value': 7,
      'quantity_in_stock': 100,
      'expiration_date': '2027-01-01',
    });
    expect(p.saleCents, 1299);
    expect(p.purchaseCents, 700);
    expect(p.quantityInStock, 100);
    expect(p.category, 'Higiene');
    expect(p.expirationDate, '2027-01-01');

    final q = Product.fromJson({'id': 2, 'item': 'Coca', 'sale_value': 42});
    expect(q.saleCents, 4200);
    expect(q.purchaseCents, isNull);
    expect(q.quantityInStock, 0);
  });

  test('Client.fromJson lê descontos int e double', () {
    final c = Client.fromJson({
      'id': 3,
      'cpf': '12345678901',
      'name': 'Ana',
      'phone': null,
      'discounts': {'geral': 5, 'higiene': 15.0},
    });
    expect(c.discounts, {'geral': 5.0, 'higiene': 15.0});
    expect(c.phone, isNull);

    final semDesconto = Client.fromJson({
      'id': 4,
      'cpf': '1',
      'name': 'Bia',
      'discounts': null,
    });
    expect(semDesconto.discounts, isEmpty);
  });

  test('Session.fromJson lê login e perfil', () {
    final s = Session.fromJson({
      'token': 'tok',
      'email': 'caixa@bratz.com',
      'account_type': 'CAIXA',
      'privileges': {'DOWN_STORAGE': true, 'ADMIN': false},
      'profile': {'register_number': 'CX001', 'operator_name': 'Joana'},
    });
    expect(s.token, 'tok');
    expect(s.privileges, {'DOWN_STORAGE': true, 'ADMIN': false});
    expect(s.registerNumber, 'CX001');
    expect(s.operatorName, 'Joana');

    final semPerfil = Session.fromJson({
      'token': 't',
      'email': 'a@b.c',
      'account_type': 'OWNER',
      'privileges': {'ALL': true},
      'profile': null,
    });
    expect(semPerfil.registerNumber, isNull);
  });

  test('Stock.fromJson', () {
    expect(
      Stock.fromJson({'id': 1, 'name': 'Geral', 'description': null}),
      const Stock(id: 1, name: 'Geral'),
    );
  });

  test('Sale.fromJson', () {
    final s = Sale.fromJson({
      'id': 'abc',
      'sell_time': '2026-12-20T10:30:00Z',
      'total_value': 31.57,
      'payment_method': 'Dinheiro',
      'received_value': 50,
      'change': 18.43,
    });
    expect(s.totalCents, 3157);
    expect(s.receivedCents, 5000);
    expect(s.changeCents, 1843);
    expect(
      s.sellTime.isAtSameMomentAs(DateTime.utc(2026, 12, 20, 10, 30)),
      isTrue,
    );
  });

  test('SaleResult.fromJson aceita nulos fora do dinheiro', () {
    final r = SaleResult.fromJson({
      'sell_id': 'abc',
      'subtotal_value': 42,
      'discount_value': 2.1,
      'total_value': 39.9,
      'received_value': null,
      'change': null,
    });
    expect(
      r,
      const SaleResult(
        sellId: 'abc',
        subtotalCents: 4200,
        discountCents: 210,
        totalCents: 3990,
      ),
    );
  });

  test('CartItem calcula o total da linha', () {
    const p = Product(
      id: 1,
      item: 'Shampoo',
      saleCents: 1299,
      quantityInStock: 10,
    );
    expect(const CartItem(product: p, quantity: 3).lineCents, 3897);
    expect(
      const CartItem(product: p, quantity: 1).copyWith(quantity: 2).quantity,
      2,
    );
  });

  test('Product.fromJson lê quantity_available_for_sale, com fallback', () {
    final nova = Product.fromJson({
      'id': 1,
      'item': 'Shampoo',
      'sale_value': 10,
      'quantity_in_stock': 10,
      'quantity_available_for_sale': 1,
    });
    expect(nova.quantityInStock, 10);
    expect(nova.quantityAvailableForSale, 1);

    final zero = Product.fromJson({
      'id': 1,
      'item': 'Shampoo',
      'sale_value': 10,
      'quantity_in_stock': 10,
      'quantity_available_for_sale': 0,
    });
    expect(zero.quantityAvailableForSale, 0);

    final antiga = Product.fromJson({
      'id': 2,
      'item': 'Coca',
      'sale_value': 10,
      'quantity_in_stock': 7,
    });
    expect(antiga.quantityAvailableForSale, 7);
  });

  group('Sale.fromJson sell_time', () {
    final esperado = DateTime.utc(2026, 12, 22, 1, 30);

    for (final texto in [
      '2026-12-22T01:30:00',
      '2026-12-22T01:30:00Z',
      '2026-12-22T01:30:00+00:00',
      '2026-12-21T22:30:00-03:00',
    ]) {
      test('"$texto" é o mesmo instante, em hora local', () {
        final sale = Sale.fromJson({
          'id': 'abc',
          'sell_time': texto,
          'total_value': 10,
        });
        expect(sale.sellTime.isUtc, isFalse);
        expect(sale.sellTime.isAtSameMomentAs(esperado), isTrue);
      });
    }
  });
}
