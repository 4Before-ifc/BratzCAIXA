import 'package:shared_preferences/shared_preferences.dart';

/// Guarda e devolve as preferências escolhidas na tela de configurações.
/// Só persiste o que o operador escolheu; não aplica efeito algum.
class SettingsRepository {
  SettingsRepository(this._prefs);

  static const String themeKey = 'pref.theme';
  static const String fontSizeKey = 'pref.fontSize';
  static const String notificationKey = 'pref.notification';

  final SharedPreferences _prefs;

  /// Valor salvo para [key], ou `null` se ainda não foi escolhido.
  String? read(String key) => _prefs.getString(key);

  Future<void> write(String key, String value) => _prefs.setString(key, value);
}
