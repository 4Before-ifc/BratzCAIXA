import 'package:bratzcaixa/core/api_client.dart';
import 'package:bratzcaixa/data/models/session.dart';

class AuthRepository {
  AuthRepository(this._api);

  final ApiClient _api;

  /// Faz login e passa a enviar o token em todas as chamadas.
  Future<Session> login(String email, String password) async {
    final data = await _api.post('/auth/login', {
      'email': email,
      'password': password,
    });
    final session = Session.fromJson(data as Map<String, dynamic>);
    _api.token = session.token;
    return session;
  }

  void logout() => _api.token = null;
}
