import 'package:material_ui/material_ui.dart';

import '../database/database_helper.dart';
import '../models/place.dart';
import '../services/image_service.dart';
import '../widgets/place_photo.dart';
import '../widgets/star_rating.dart';
import 'place_form_screen.dart';

class PlaceDetailsScreen extends StatefulWidget {
  final Place place;
  const PlaceDetailsScreen({super.key, required this.place});
  @override
  State<PlaceDetailsScreen> createState() => _PlaceDetailsScreenState();
}

class _PlaceDetailsScreenState extends State<PlaceDetailsScreen> {
  late Place _place;
  bool _deleting = false, _editing = false;
  bool get _busy => _deleting || _editing;
  @override
  void initState() {
    super.initState();
    _place = widget.place;
  }

  void _message(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> _edit() async {
    if (_busy) return;
    setState(() => _editing = true);
    try {
      final changed = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => PlaceFormScreen(place: _place)),
      );
      if (!mounted || changed != true) return;
      final updated = await DatabaseHelper.instance.getPlaceById(_place.id!);
      if (!mounted) return;
      if (updated == null) {
        Navigator.pop(context);
        return;
      }
      setState(() => _place = updated);
      _message('Lugar atualizado com sucesso!');
    } catch (error) {
      debugPrint('$error');
      _message('Não foi possível atualizar os detalhes.');
    } finally {
      if (mounted) setState(() => _editing = false);
    }
  }

  Future<void> _confirmDelete() async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(
          Icons.delete_outline,
          color: Theme.of(ctx).colorScheme.error,
          size: 36,
        ),
        title: const Text('Excluir lugar?'),
        content: Text(
          'Deseja realmente excluir "${_place.name}"? Esta ação não poderá ser desfeita.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(ctx).colorScheme.error,
            ),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || _busy) return;
    final id = _place.id;
    if (id == null) {
      _message('Lugar inválido.');
      return;
    }
    setState(() => _deleting = true);
    try {
      if (await DatabaseHelper.instance.deletePlace(id) != 1) {
        throw StateError('Lugar não encontrado');
      }
      try {
        await ImageService.instance.deleteImage(_place.imagePath);
      } catch (error) {
        debugPrint('Erro ao excluir foto: $error');
      }
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      debugPrint('$error');
      _message('Não foi possível excluir o lugar.');
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  Widget _notesSection() {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.edit_note, color: theme.colorScheme.primary, size: 28),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Anotações pessoais',
                  style: theme.textTheme.titleLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_place.notes.trim().isNotEmpty)
            SelectableText(
              _place.notes,
              style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
            )
          else
            Text(
              'Nenhuma anotação cadastrada para este lugar.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontStyle: FontStyle.italic,
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasLocation = _place.latitude != null && _place.longitude != null;
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Detalhes do lugar'),
          actions: [
            IconButton(
              tooltip: 'Editar lugar',
              onPressed: _busy ? null : _edit,
              icon: const Icon(Icons.edit_outlined),
            ),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: PlacePhoto(
                    imagePath: _place.imagePath,
                    height: 250,
                    placeholderText: 'Nenhuma foto cadastrada',
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  _place.name,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(
                      Icons.category_outlined,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _place.category,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text('Avaliação', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StarRating(rating: _place.rating, size: 30),
                    Text(
                      '${_place.rating}/5',
                      style: theme.textTheme.titleMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const Divider(),
                const SizedBox(height: 16),
                _notesSection(),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    border: Border.all(color: theme.colorScheme.outline),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            color: theme.colorScheme.primary,
                            size: 28,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Localização',
                              style: theme.textTheme.titleLarge,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (hasLocation) ...[
                        const Text(
                          'Latitude',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(_place.latitude!.toStringAsFixed(6)),
                        const SizedBox(height: 16),
                        const Text(
                          'Longitude',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(_place.longitude!.toStringAsFixed(6)),
                      ] else
                        const Text(
                          'Nenhuma localização cadastrada para este lugar.',
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: _busy ? null : _edit,
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Editar lugar'),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 52,
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _confirmDelete,
                    icon: _deleting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.delete_outline),
                    label: Text(_deleting ? 'Excluindo...' : 'Excluir lugar'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.colorScheme.error,
                      side: BorderSide(color: theme.colorScheme.error),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
