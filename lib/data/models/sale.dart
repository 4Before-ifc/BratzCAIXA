import 'package:bratzcaixa/core/money.dart';
import 'package:equatable/equatable.dart';

int? _optionalCents(Object? value) =>
    value is num ? centsFromJson(value) : null;

/// Venda já registrada (histórico do caixa).
class Sale extends Equatable {
  const Sale({
    required this.id,
    required this.sellTime,
    required this.totalCents,
    required this.paymentMethod,
    this.receivedCents,
    this.changeCents,
  });

  factory Sale.fromJson(Map<String, dynamic> json) => Sale(
    id: json['id'] as String,
    sellTime: DateTime.parse(json['sell_time'] as String),
    totalCents: centsFromJson(json['total_value'] as num? ?? 0),
    paymentMethod: json['payment_method'] as String? ?? '',
    receivedCents: _optionalCents(json['received_value']),
    changeCents: _optionalCents(json['change']),
  );

  final String id;
  final DateTime sellTime;
  final int totalCents;
  final String paymentMethod;
  final int? receivedCents;
  final int? changeCents;

  @override
  List<Object?> get props => [
    id,
    sellTime,
    totalCents,
    paymentMethod,
    receivedCents,
    changeCents,
  ];
}

/// Resposta de `POST /finances/register-sell` (valores calculados pela API).
class SaleResult extends Equatable {
  const SaleResult({
    required this.sellId,
    required this.subtotalCents,
    required this.discountCents,
    required this.totalCents,
    this.receivedCents,
    this.changeCents,
  });

  factory SaleResult.fromJson(Map<String, dynamic> json) => SaleResult(
    sellId: json['sell_id'] as String,
    subtotalCents: centsFromJson(json['subtotal_value'] as num? ?? 0),
    discountCents: centsFromJson(json['discount_value'] as num? ?? 0),
    totalCents: centsFromJson(json['total_value'] as num? ?? 0),
    receivedCents: _optionalCents(json['received_value']),
    changeCents: _optionalCents(json['change']),
  );

  final String sellId;
  final int subtotalCents;
  final int discountCents;
  final int totalCents;
  final int? receivedCents;
  final int? changeCents;

  @override
  List<Object?> get props => [
    sellId,
    subtotalCents,
    discountCents,
    totalCents,
    receivedCents,
    changeCents,
  ];
}
