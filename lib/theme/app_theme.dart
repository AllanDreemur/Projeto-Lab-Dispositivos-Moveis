import 'package:material_ui/material_ui.dart';

class AppTheme {
  static ThemeData _build(Brightness brightness) => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF285C44),
      brightness: brightness,
    ),
  );
  static final light = _build(Brightness.light);
  static final dark = _build(Brightness.dark);
}
