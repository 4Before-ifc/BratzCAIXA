import 'package:bratzcaixa/components/totals_display.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pump(WidgetTester tester, {String? clientName}) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TotalsDisplay(
            subtotal: 1000,
            discount: 100,
            total: 900,
            clientName: clientName,
          ),
        ),
      ),
    );
  }

  testWidgets('sem cliente mostra "Desconto" e não "Desconto ()"', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('Desconto'), findsOneWidget);
    expect(find.text('Desconto ()'), findsNothing);
  });

  testWidgets('nome vazio também mostra só "Desconto"', (tester) async {
    await pump(tester, clientName: '');
    expect(find.text('Desconto'), findsOneWidget);
  });

  testWidgets('com cliente mostra "Desconto (Nome)"', (tester) async {
    await pump(tester, clientName: 'Ana');
    expect(find.text('Desconto (Ana)'), findsOneWidget);
  });
}
