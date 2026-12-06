import 'package:material_ui/material_ui.dart';

import 'screens/home_screen.dart';
import 'services/theme_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await ThemeService.instance.load();
  } catch (error) {
    debugPrint('Erro ao carregar tema: $error');
  }
  runApp(const MeusLugaresApp());
}

class MeusLugaresApp extends StatelessWidget {
  const MeusLugaresApp({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: ThemeService.instance,
    builder: (context, child) => MaterialApp(
      title: 'Meus Lugares',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeService.instance.themeMode,
      home: const HomeScreen(),
    ),
  );
}
