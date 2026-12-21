import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Erro de uma chamada à API. `statusCode` é `0` quando não houve resposta.
class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  static const String networkMessage = 'Não foi possível conectar à API.';

  static const String timeoutMessage =
      'A API não respondeu a tempo. Tente novamente.';

  final int statusCode;
  final String message;

  @override
  String toString() => message;
}

/// Cliente HTTP único do app: guarda o token, lê o envelope
/// `{status, message, data}` e avisa quando a API responde 401.
class ApiClient {
  ApiClient({
    required http.Client httpClient,
    required String baseUrl,
    this.timeout = defaultTimeout,
  }) : _http = httpClient,
       _baseUrl =
           baseUrl.endsWith('/')
               ? baseUrl.substring(0, baseUrl.length - 1)
               : baseUrl;

  static const Duration defaultTimeout = Duration(seconds: 15);

  /// Tempo máximo de espera por qualquer resposta da API.
  final Duration timeout;

  final http.Client _http;
  final String _baseUrl;
  final StreamController<void> _unauthorized =
      StreamController<void>.broadcast();

  String? token;

  /// Emite sempre que alguma chamada recebe 401.
  Stream<void> get unauthorized => _unauthorized.stream;

  Future<dynamic> get(String path, {Map<String, String>? query}) =>
      _send(() => _http.get(_uri(path, query), headers: _headers()));

  Future<dynamic> post(String path, Object body) => _send(
    () => _http.post(
      _uri(path, null),
      headers: _headers(json: true),
      body: jsonEncode(body),
    ),
  );

  Future<dynamic> delete(String path) =>
      _send(() => _http.delete(_uri(path, null), headers: _headers()));

  Uri _uri(String path, Map<String, String>? query) {
    final uri = Uri.parse('$_baseUrl$path');
    return query == null || query.isEmpty
        ? uri
        : uri.replace(queryParameters: query);
  }

  Map<String, String> _headers({bool json = false}) => {
    if (json) 'Content-Type': 'application/json; charset=UTF-8',
    if (token != null) 'Authorization': 'Bearer $token',
  };

  Future<dynamic> _send(Future<http.Response> Function() request) async {
    final http.Response response;
    try {
      response = await request().timeout(timeout);
    } on TimeoutException {
      throw const ApiException(0, ApiException.timeoutMessage);
    } on Exception {
      throw const ApiException(0, ApiException.networkMessage);
    }

    final envelope = _decode(response);
    final ok = response.statusCode >= 200 && response.statusCode < 300;
    if (ok) {
      return envelope is Map<String, dynamic> ? envelope['data'] : null;
    }

    if (response.statusCode == 401) _unauthorized.add(null);
    final message =
        envelope is Map<String, dynamic> && envelope['message'] is String
            ? envelope['message'] as String
            : 'Erro inesperado na API (${response.statusCode}).';
    throw ApiException(response.statusCode, message);
  }

  Object? _decode(http.Response response) {
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      return null;
    }
  }

  Future<void> dispose() => _unauthorized.close();
}
