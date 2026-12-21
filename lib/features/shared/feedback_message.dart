import 'package:bratzcaixa/core/api_client.dart';
import 'package:equatable/equatable.dart';

/// Situação do carregamento de uma lista.
enum LoadStatus { initial, loading, success, failure }

enum FeedbackKind { success, error }

/// Aviso para o operador, exibido uma vez pela tela.
class FeedbackMessage extends Equatable {
  const FeedbackMessage.success(this.text) : kind = FeedbackKind.success;
  const FeedbackMessage.error(this.text) : kind = FeedbackKind.error;

  final FeedbackKind kind;
  final String text;

  bool get isError => kind == FeedbackKind.error;

  @override
  List<Object?> get props => [kind, text];
}

/// Texto do erro para o operador: a mensagem da API ou um texto genérico.
String errorText(Object error) =>
    error is ApiException ? error.message : 'Erro inesperado. Tente novamente.';
