import 'package:bratzcaixa/core/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parseMoneyInput aceita vírgula e milhar', () {
    expect(parseMoneyInput('50,00'), 5000);
    expect(parseMoneyInput('50'), 5000);
    expect(parseMoneyInput('50.5'), 5050);
    expect(parseMoneyInput('50,50'), 5050);
    expect(parseMoneyInput('1.234,56'), 123456);
    expect(parseMoneyInput(' 12,3 '), 1230);
    expect(parseMoneyInput('abc'), isNull);
    expect(parseMoneyInput(''), isNull);
    expect(parseMoneyInput('1,2,3'), isNull);
    expect(parseMoneyInput('-5'), isNull);
  });

  test('formatMoney', () {
    expect(formatMoney(3157), 'R\$ 31.57');
    expect(formatMoney(0), 'R\$ 0.00');
    expect(formatMoney(5), 'R\$ 0.05');
    expect(formatMoney(420000), 'R\$ 4200.00');
  });

  test('centsFromJson arredonda para centavos', () {
    expect(centsFromJson(12.99), 1299);
    expect(centsFromJson(42), 4200);
    expect(centsFromJson(0.1 + 0.2), 30);
  });
}
