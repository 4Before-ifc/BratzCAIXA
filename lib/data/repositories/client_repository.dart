import 'package:bratzcaixa/core/api_client.dart';
import 'package:bratzcaixa/data/models/client.dart';
import 'package:equatable/equatable.dart';

/// Dados para cadastrar um cliente.
class ClientDraft extends Equatable {
  const ClientDraft({
    required this.cpf,
    required this.name,
    this.phone,
    this.notes,
    this.discounts = const {},
  });

  final String cpf;
  final String name;
  final String? phone;
  final String? notes;
  final Map<String, double> discounts;

  Map<String, dynamic> toJson() => {
    'name': name,
    'cpf': cpf,
    'phone': phone,
    'notes': notes,
    'discounts': discounts,
  };

  @override
  List<Object?> get props => [cpf, name, phone, notes, discounts];
}

class ClientRepository {
  ClientRepository(this._api);

  final ApiClient _api;

  /// Busca por nome, CPF ou apelido (`GET /clients?q=`).
  Future<List<Client>> search(String query) async {
    final data = await _api.get(
      '/clients',
      query: query.isEmpty ? null : {'q': query},
    );
    return (data['clients'] as List? ?? const [])
        .map((json) => Client.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<void> create(ClientDraft draft) =>
      _api.post('/clients', draft.toJson());

  Future<void> delete(int id) => _api.delete('/clients/$id');
}
