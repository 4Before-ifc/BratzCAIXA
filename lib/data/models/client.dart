import 'package:equatable/equatable.dart';

class Client extends Equatable {
  const Client({
    required this.id,
    required this.cpf,
    required this.name,
    this.phone,
    this.notes,
    this.discounts = const {},
  });

  factory Client.fromJson(Map<String, dynamic> json) {
    final discounts = json['discounts'];
    return Client(
      id: json['id'] as int,
      cpf: json['cpf'] as String? ?? '',
      name: json['name'] as String? ?? '',
      phone: json['phone'] as String?,
      notes: json['notes'] as String?,
      discounts:
          discounts is Map
              ? {
                for (final entry in discounts.entries)
                  if (entry.value is num)
                    '${entry.key}': (entry.value as num).toDouble(),
              }
              : const {},
    );
  }

  final int id;
  final String cpf;
  final String name;
  final String? phone;
  final String? notes;

  /// Percentual de desconto por categoria (chaves em minúsculas; `geral`
  /// vale para as demais).
  final Map<String, double> discounts;

  @override
  List<Object?> get props => [id, cpf, name, phone, notes, discounts];
}
