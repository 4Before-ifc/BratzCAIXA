import 'package:bratzcaixa/app/theme.dart';
import 'package:bratzcaixa/data/repositories/settings_repository.dart';
import 'package:bratzcaixa/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SettingsRepository> pumpSettings(
  WidgetTester tester,
  Map<String, Object> initial,
) async {
  // A fonte de teste (Ahem) é mais larga que a real e estoura o dropdown em
  // menos de 1 px; isso não é o que estes testes verificam.
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    if (details.exceptionAsString().contains('overflowed')) return;
    previous?.call(details);
  };
  addTearDown(() => FlutterError.onError = previous);
  SharedPreferences.setMockInitialValues(initial);
  final repo = SettingsRepository(await SharedPreferences.getInstance());
  tester.view.physicalSize = const Size(1920, 1080);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    RepositoryProvider.value(
      value: repo,
      child: MaterialApp(theme: lightTheme, home: const SettingsScreen()),
    ),
  );
  return repo;
}

void main() {
  testWidgets('não tem o botão + Adicionar Atalho', (tester) async {
    await pumpSettings(tester, {});
    expect(find.text('+ Adicionar Atalho'), findsNothing);
    expect(find.text('Código Interno'), findsOneWidget);
  });

  testWidgets('restaura a preferência salva e salva ao mudar', (tester) async {
    final repo = await pumpSettings(tester, {
      SettingsRepository.themeKey: 'Claro',
    });
    expect(find.text('Claro'), findsOneWidget);

    await tester.tap(find.text('Média'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Grande').last);
    await tester.pumpAndSettle();

    expect(repo.read(SettingsRepository.fontSizeKey), 'Grande');
  });
}
