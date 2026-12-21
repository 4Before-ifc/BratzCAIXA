/// Dinheiro no app é sempre `int` em centavos. Estas funções fazem a ponte
/// com a API (números decimais), com a tela e com o que o operador digita.
library;

/// Converte um valor em reais vindo do JSON (`int` ou `double`) em centavos.
int centsFromJson(num value) => (value * 100).round();

/// Converte centavos no número decimal que a API espera.
double centsToJson(int cents) => cents / 100;

/// `3157` -> `'31.57'`.
String formatDecimal(int cents) {
  final sign = cents < 0 ? '-' : '';
  final abs = cents.abs();
  final reais = abs ~/ 100;
  final centavos = (abs % 100).toString().padLeft(2, '0');
  return '$sign$reais.$centavos';
}

/// `3157` -> `'R$ 31.57'`.
String formatMoney(int cents) => 'R\$ ${formatDecimal(cents)}';

final RegExp _withComma = RegExp(r'^(\d{1,3}(?:\.\d{3})+|\d+),(\d{0,2})$');
final RegExp _withoutComma = RegExp(r'^(\d+)(?:\.(\d{0,2}))?$');

/// Lê o valor digitado pelo operador. Aceita `50`, `50.5`, `50,50` e
/// `1.234,56`. Devolve `null` se o texto não for um valor válido.
int? parseMoneyInput(String text) {
  final value = text.trim();
  String integerPart;
  String decimalPart;

  final comma = _withComma.firstMatch(value);
  if (comma != null) {
    integerPart = comma.group(1)!.replaceAll('.', '');
    decimalPart = comma.group(2)!;
  } else {
    final dot = _withoutComma.firstMatch(value);
    if (dot == null) return null;
    integerPart = dot.group(1)!;
    decimalPart = dot.group(2) ?? '';
  }

  final reais = int.tryParse(integerPart);
  if (reais == null) return null;
  return reais * 100 + int.parse(decimalPart.padRight(2, '0'));
}
