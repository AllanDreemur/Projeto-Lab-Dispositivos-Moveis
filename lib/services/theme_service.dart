import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeService extends ChangeNotifier {
  static final instance = ThemeService._();
  ThemeService._();
  static const _key = 'dark_mode';
  bool _isDark = false;
  bool get isDark => _isDark;
  bool _saving = false;
  bool get isSaving => _saving;
  ThemeMode get themeMode => _isDark ? ThemeMode.dark : ThemeMode.light;
  Future<void> load() async {
    _isDark = (await SharedPreferences.getInstance()).getBool(_key) ?? false;
    notifyListeners();
  }

  Future<void> setDark(bool value) async {
    if (_saving || value == _isDark) return;
    _saving = true;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!await prefs.setBool(_key, value)) {
        throw StateError('Falha ao salvar tema');
      }
      _isDark = value;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }
}
