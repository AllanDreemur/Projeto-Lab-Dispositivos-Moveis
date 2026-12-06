import 'package:material_ui/material_ui.dart';

import '../services/theme_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final service = ThemeService.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('Configurações')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: service,
          builder: (context, child) => ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text('APARÊNCIA', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 12),
              Card(
                child: SwitchListTile(
                  secondary: Icon(
                    service.isDark
                        ? Icons.dark_mode_outlined
                        : Icons.light_mode_outlined,
                  ),
                  title: const Text('Tema escuro'),
                  subtitle: Text(service.isDark ? 'Ativado' : 'Desativado'),
                  value: service.isDark,
                  onChanged: service.isSaving
                      ? null
                      : (value) async {
                          try {
                            await service.setDark(value);
                          } catch (_) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Não foi possível salvar o tema.',
                                  ),
                                ),
                              );
                            }
                          }
                        },
                ),
              ),
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 16),
              Text(
                'SOBRE O APLICATIVO',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 32),
              Icon(
                Icons.map_outlined,
                size: 80,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 12),
              Text(
                'Meus Lugares',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              const Text(
                'Seu diário de lugares visitados',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text('Versão 1.0.0', textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
