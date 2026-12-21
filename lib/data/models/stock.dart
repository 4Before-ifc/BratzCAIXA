import 'package:equatable/equatable.dart';

/// Local de estoque.
class Stock extends Equatable {
  const Stock({required this.id, required this.name});

  factory Stock.fromJson(Map<String, dynamic> json) =>
      Stock(id: json['id'] as int, name: json['name'] as String? ?? '');

  final int id;
  final String name;

  @override
  List<Object?> get props => [id, name];
}
