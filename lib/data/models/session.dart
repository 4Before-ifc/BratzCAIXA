import 'package:equatable/equatable.dart';

/// Usuário logado, como devolvido por `POST /auth/login`.
class Session extends Equatable {
  const Session({
    required this.token,
    required this.email,
    required this.accountType,
    this.privileges = const {},
    this.registerNumber,
    this.operatorName,
  });

  factory Session.fromJson(Map<String, dynamic> json) {
    final profile = json['profile'];
    final privileges = json['privileges'];
    return Session(
      token: json['token'] as String,
      email: json['email'] as String? ?? '',
      accountType: json['account_type'] as String? ?? '',
      privileges:
          privileges is Map
              ? privileges.map((key, value) => MapEntry('$key', value == true))
              : const {},
      registerNumber:
          profile is Map ? profile['register_number']?.toString() : null,
      operatorName:
          profile is Map ? profile['operator_name']?.toString() : null,
    );
  }

  final String token;
  final String email;
  final String accountType;
  final Map<String, bool> privileges;
  final String? registerNumber;
  final String? operatorName;

  @override
  List<Object?> get props => [
    token,
    email,
    accountType,
    privileges,
    registerNumber,
    operatorName,
  ];
}
