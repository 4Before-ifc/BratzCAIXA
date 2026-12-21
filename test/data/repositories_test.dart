import 'dart:convert';

import 'package:bratzcaixa/core/api_client.dart';
import 'package:bratzcaixa/data/models/cart_item.dart';
import 'package:bratzcaixa/data/models/client.dart';
import 'package:bratzcaixa/data/models/product.dart';
import 'package:bratzcaixa/data/models/sale.dart';
import 'package:bratzcaixa/data/models/stock.dart';
import 'package:bratzcaixa/data/repositories/auth_repository.dart';
import 'package:bratzcaixa/data/repositories/client_repository.dart';
import 'package:bratzcaixa/data/repositories/product_repository.dart';
import 'package:bratzcaixa/data/repositories/sales_repository.dart';
import 'package:bratzcaixa/data/repositories/stock_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const shampooJson = {
  'id': 1,
  'item': 'Shampoo',
  'brand': 'Seda',
  'category': 'Higiene',
  'sale_value': 12.99,
  'purchase_value': 7.5,
  'quantity_in_stock': 100,
  'expiration_date': null,
};

http.Response ok(Object? data, [int status = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode({'status': 'success', 'message': 'ok', 'data': data})),
  status,
  headers: {'content-type': 'application/json'},
);

/// Cria um ApiClient que grava as requisições recebidas.
(ApiClient, List<http.Request>) apiWith(
  http.Response Function(http.Request) handler,
) {
  final requests = <http.Request>[];
  final api = ApiClient(
    httpClient: MockClient((req) async {
      requests.add(req);
      return handler(req);
    }),
    baseUrl: 'http://api/bratz',
  )..token = 't';
  return (api, requests);
}

void main() {
  const shampoo = Product(
    id: 1,
    item: 'Shampoo',
    brand: 'Seda',
    category: 'Higiene',
    saleCents: 1299,
    purchaseCents: 750,
    quantityInStock: 100,
  );

  group('SaleRequest', () {
    test('SaleRequest.toJson segue o contrato', () {
      const req = SaleRequest(
        id: 'abc',
        paymentMethod: 'Dinheiro',
        receivedCents: 5000,
        clientId: 3,
        items: [CartItem(product: shampoo, quantity: 2)],
      );
      expect(req.toJson(), {
        'id': 'abc',
        'payment_method': 'Dinheiro',
        'received_value': 50.0,
        'client_id': 3,
        'items': [
          {'product_id': 1, 'quantity': 2},
        ],
      });
    });

    test('SaleRequest.toJson envia null sem cliente e sem valor recebido', () {
      const req = SaleRequest(
        id: 'abc',
        paymentMethod: 'Pix',
        items: [CartItem(product: shampoo, quantity: 1)],
      );
      final json = req.toJson();
      expect(json['received_value'], isNull);
      expect(json['client_id'], isNull);
      expect(json.keys, [
        'id',
        'payment_method',
        'received_value',
        'client_id',
        'items',
      ]);
    });
  });

  group('SalesRepository', () {
    const resultData = {
      'sell_id': 'abc',
      'subtotal_value': 35.97,
      'discount_value': 4.4,
      'total_value': 31.57,
      'received_value': 50,
      'change': 18.43,
    };
    const expected = SaleResult(
      sellId: 'abc',
      subtotalCents: 3597,
      discountCents: 440,
      totalCents: 3157,
      receivedCents: 5000,
      changeCents: 1843,
    );
    const req = SaleRequest(
      id: 'abc',
      paymentMethod: 'Dinheiro',
      receivedCents: 5000,
      items: [CartItem(product: shampoo, quantity: 2)],
    );

    for (final status in [200, 201]) {
      test('SalesRepository.register aceita $status', () async {
        final (api, requests) = apiWith((_) => ok(resultData, status));
        final result = await SalesRepository(api).register(req);
        expect(result, expected);
        expect(result.totalCents, 3157);
        expect(result.changeCents, 1843);
        expect(requests.single.method, 'POST');
        expect(requests.single.url.path, '/bratz/finances/register-sell');
        expect(jsonDecode(requests.single.body), req.toJson());
      });
    }

    test('SalesRepository.mine lê as vendas do caixa', () async {
      final (api, requests) = apiWith(
        (_) => ok({
          'sells': [
            {
              'id': 'v1',
              'sell_time': '2026-12-20T10:30:00Z',
              'total_value': 10,
              'payment_method': 'Pix',
              'received_value': null,
              'change': null,
            },
          ],
        }),
      );
      final sales = await SalesRepository(api).mine('CX001');
      expect(requests.single.url.path, '/bratz/finances/specific/CX001/sells');
      expect(sales.single.id, 'v1');
      expect(sales.single.totalCents, 1000);
    });
  });

  group('ProductRepository', () {
    test('ProductRepository.search usa item e per_page', () async {
      final (api, requests) = apiWith(
        (_) => ok({
          'products': [shampooJson],
        }),
      );
      final products = await ProductRepository(api).search('sha');
      expect(requests.single.url.queryParameters, {
        'item': 'sha',
        'per_page': '20',
      });
      expect(products, [shampoo]);
    });

    test('ProductRepository.search sem consulta omite item', () async {
      final (api, requests) = apiWith((_) => ok({'products': []}));
      await ProductRepository(api).search('');
      expect(requests.single.url.queryParameters, {'per_page': '20'});
    });

    test(
      'ProductRepository.listPage envia page e per_page e lê hasMore',
      () async {
        final (api, requests) = apiWith(
          (_) => ok({
            'products': [shampooJson],
            'total': 45,
            'pages': 3,
            'current_page': 2,
          }),
        );
        final page = await ProductRepository(api).listPage('sha', 2);
        expect(requests.single.url.queryParameters, {
          'item': 'sha',
          'page': '2',
          'per_page': '20',
        });
        expect(page.products, [shampoo]);
        expect(page.hasMore, isTrue);
      },
    );

    test('ProductRepository.listPage na última página não tem mais', () async {
      final (api, requests) = apiWith(
        (_) => ok({'products': [], 'total': 45, 'pages': 3, 'current_page': 3}),
      );
      final page = await ProductRepository(api).listPage('', 3);
      expect(requests.single.url.queryParameters, {
        'page': '3',
        'per_page': '20',
      });
      expect(page.hasMore, isFalse);
    });

    test('ProductRepository.getById', () async {
      final (api, requests) = apiWith((_) => ok(shampooJson));
      expect(await ProductRepository(api).getById(1), shampoo);
      expect(requests.single.url.path, '/bratz/products/1');
    });

    test('ProductRepository.create envia dinheiro como número', () async {
      final (api, requests) = apiWith(
        (_) => ok({...shampooJson, 'quantity_in_stock': null}, 201),
      );
      final created = await ProductRepository(api).create(
        const ProductDraft(
          item: 'Shampoo',
          brand: 'Seda',
          category: 'Higiene',
          saleCents: 1299,
          purchaseCents: 750,
        ),
      );
      expect(jsonDecode(requests.single.body), {
        'item': 'Shampoo',
        'brand': 'Seda',
        'category': 'Higiene',
        'sale_value': 12.99,
        'purchase_value': 7.5,
        'expiration_date': null,
      });
      expect(created.id, 1);
      expect(created.quantityInStock, 0);
    });

    test('ProductRepository.delete', () async {
      final (api, requests) = apiWith((_) => ok(null));
      await ProductRepository(api).delete(7);
      expect(requests.single.method, 'DELETE');
      expect(requests.single.url.path, '/bratz/products/7');
    });
  });

  group('ClientRepository', () {
    test('ClientRepository.search usa q', () async {
      final (api, requests) = apiWith(
        (_) => ok({
          'clients': [
            {
              'id': 3,
              'cpf': '123',
              'name': 'Ana',
              'discounts': {'geral': 5},
            },
          ],
        }),
      );
      final clients = await ClientRepository(api).search('an');
      expect(requests.single.url.queryParameters, {'q': 'an'});
      expect(clients, [
        const Client(id: 3, cpf: '123', name: 'Ana', discounts: {'geral': 5.0}),
      ]);
    });

    test('ClientRepository.search sem consulta omite q', () async {
      final (api, requests) = apiWith((_) => ok({'clients': []}));
      await ClientRepository(api).search('');
      expect(requests.single.url.queryParameters, isEmpty);
    });

    test('ClientRepository.create e delete', () async {
      final (api, requests) = apiWith((_) => ok(null, 201));
      final repo = ClientRepository(api);
      await repo.create(
        const ClientDraft(
          cpf: '12345678901',
          name: 'Ana',
          discounts: {'geral': 5.0},
        ),
      );
      await repo.delete(3);
      expect(jsonDecode(requests.first.body), {
        'name': 'Ana',
        'cpf': '12345678901',
        'phone': null,
        'notes': null,
        'discounts': {'geral': 5.0},
      });
      expect(requests.last.method, 'DELETE');
      expect(requests.last.url.path, '/bratz/clients/3');
    });
  });

  group('StockRepository', () {
    test('StockRepository.list e add', () async {
      final (api, requests) = apiWith(
        (req) =>
            req.method == 'GET'
                ? ok([
                  {'id': 1, 'name': 'Geral', 'description': null},
                ])
                : ok(null),
      );
      final repo = StockRepository(api);
      expect(await repo.list(), [const Stock(id: 1, name: 'Geral')]);
      await repo.add(stockId: 1, productId: 9, quantity: 5);
      expect(requests.last.url.path, '/bratz/stocks/1/products/9');
      expect(jsonDecode(requests.last.body), {'quantity': 5});
    });
  });

  group('AuthRepository', () {
    test('AuthRepository.login grava o token', () async {
      final (api, requests) = apiWith(
        (_) => ok({
          'token': 'tok',
          'email': 'a@b.c',
          'account_type': 'CAIXA',
          'privileges': {'DOWN_STORAGE': true},
          'profile': {'register_number': 'CX001', 'operator_name': 'Joana'},
        }),
      );
      api.token = null;
      final repo = AuthRepository(api);
      final session = await repo.login('a@b.c', 'x');
      expect(api.token, 'tok');
      expect(session.registerNumber, 'CX001');
      expect(requests.single.url.path, '/bratz/auth/login');
      expect(jsonDecode(requests.single.body), {
        'email': 'a@b.c',
        'password': 'x',
      });

      repo.logout();
      expect(api.token, isNull);
    });
  });
}
