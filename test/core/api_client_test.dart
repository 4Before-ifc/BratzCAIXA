import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bratzcaixa/core/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

ApiClient clientWith(MockClientHandler handler) =>
    ApiClient(httpClient: MockClient(handler), baseUrl: 'http://api/bratz');

http.Response jsonResponse(Object body, int status) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  test('ApiClient devolve data e envia Bearer', () async {
    late http.Request captured;
    final client = clientWith((req) async {
      captured = req;
      return jsonResponse({
        'status': 'success',
        'data': {'x': 1},
      }, 200);
    })..token = 't';

    final data = await client.get('/products', query: {'item': 'sha'});

    expect(data, {'x': 1});
    expect(captured.headers['Authorization'], 'Bearer t');
    expect(captured.url.toString(), 'http://api/bratz/products?item=sha');
  });

  test('ApiClient post envia JSON e devolve data null', () async {
    late http.Request captured;
    final client = clientWith((req) async {
      captured = req;
      return jsonResponse({'status': 'success', 'message': 'ok'}, 201);
    });

    final data = await client.post('/clients', {'name': 'Ana'});

    expect(data, isNull);
    expect(captured.method, 'POST');
    expect(captured.headers['Content-Type'], startsWith('application/json'));
    expect(jsonDecode(captured.body), {'name': 'Ana'});
    expect(captured.headers.containsKey('Authorization'), isFalse);
  });

  test('ApiClient lança ApiException com a mensagem da API', () async {
    final client = clientWith(
      (_) async => jsonResponse({
        'status': 'error',
        'message': 'Estoque insuficiente',
      }, 409),
    );

    await expectLater(
      client.post('/finances/register-sell', {}),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 409)
            .having((e) => e.message, 'message', 'Estoque insuficiente'),
      ),
    );
  });

  test(
    'ApiClient lança ApiException genérica quando o corpo não é JSON',
    () async {
      final client = clientWith((_) async => http.Response('<html>', 500));

      await expectLater(
        client.delete('/products/1'),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 500),
        ),
      );
    },
  );

  test('ApiClient emite unauthorized em 401', () async {
    final client = clientWith(
      (_) async =>
          jsonResponse({'status': 'error', 'message': 'Token expirado.'}, 401),
    );

    final emitted = expectLater(client.unauthorized, emits(null));
    await expectLater(
      client.get('/clients'),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 401)
            .having((e) => e.message, 'message', 'Token expirado.'),
      ),
    );
    await emitted;
  });

  test('ApiClient converte erro de rede', () async {
    final client = clientWith(
      (_) async => throw const SocketException('refused'),
    );

    await expectLater(
      client.get('/clients'),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 0)
            .having(
              (e) => e.message,
              'message',
              'Não foi possível conectar à API.',
            ),
      ),
    );
  });

  test(
    'ApiClient vira ApiException quando a API não responde a tempo',
    () async {
      final client = ApiClient(
        httpClient: MockClient((_) => Completer<http.Response>().future),
        baseUrl: 'http://api/bratz',
        timeout: const Duration(milliseconds: 20),
      );

      await expectLater(
        client.post('/finances/register-sell', {'id': 'x'}),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 0)
              .having(
                (e) => e.message,
                'message',
                'A API não respondeu a tempo. Tente novamente.',
              ),
        ),
      );
    },
  );

  test('ApiClient lê acentos em UTF-8', () async {
    final client = clientWith(
      (_) async => http.Response.bytes(
        utf8.encode(jsonEncode({'status': 'success', 'data': 'Acessórios'})),
        200,
        headers: {'content-type': 'application/json'},
      ),
    );

    expect(await client.get('/x'), 'Acessórios');
  });
}
