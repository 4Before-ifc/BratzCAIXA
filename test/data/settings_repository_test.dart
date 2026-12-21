import 'package:bratzcaixa/data/repositories/settings_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'salva e lê um valor, inclusive depois de recriar o repositório',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = SettingsRepository(prefs);

      expect(repo.read(SettingsRepository.themeKey), isNull);
      await repo.write(SettingsRepository.themeKey, 'Claro');
      expect(repo.read(SettingsRepository.themeKey), 'Claro');

      final reaberto = SettingsRepository(
        await SharedPreferences.getInstance(),
      );
      expect(reaberto.read(SettingsRepository.themeKey), 'Claro');
    },
  );
}
