import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../database/database_helper.dart';
import '../models/place.dart';
import '../services/image_service.dart';
import '../services/location_service.dart';
import '../widgets/place_photo.dart';
import '../widgets/star_rating.dart';

class PlaceFormScreen extends StatefulWidget {
  final Place? place;
  final String? recoveredImagePath;
  const PlaceFormScreen({super.key, this.place, this.recoveredImagePath});
  @override
  State<PlaceFormScreen> createState() => _PlaceFormScreenState();
}

class _PlaceFormScreenState extends State<PlaceFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _notesController = TextEditingController();
  final _images = ImageService.instance;
  final _location = LocationService.instance;
  final _categories = [
    'Restaurante',
    'Cafeteria',
    'Viagem',
    'Ponto turístico',
    'Lazer',
    'Natureza',
    'Compras',
    'Outros',
  ];
  String? _category, _imagePath, _originalImagePath;
  double? _latitude, _longitude;
  int _rating = 0;
  bool _saving = false,
      _picking = false,
      _locating = false,
      _ratingError = false,
      _saved = false;
  bool get _busy => _saving || _picking || _locating;
  bool get _editing => widget.place != null;
  @override
  void initState() {
    super.initState();
    final place = widget.place;
    if (place != null) {
      _nameController.text = place.name;
      _notesController.text = place.notes;
      if (!_categories.contains(place.category)) {
        _categories.add(place.category);
      }
      _category = place.category;
      _rating = place.rating;
      _latitude = place.latitude;
      _longitude = place.longitude;
      _originalImagePath = place.imagePath;
    }
    _imagePath = widget.recoveredImagePath ?? _originalImagePath;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    if (!_saved && !_saving && _imagePath != _originalImagePath) {
      unawaited(_deletePhoto(_imagePath));
    }
    super.dispose();
  }

  Future<void> _deletePhoto(String? path) async {
    try {
      await _images.deleteImage(path);
    } catch (error) {
      debugPrint('Erro ao excluir foto: $error');
    }
  }

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _selectImage(bool camera) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() => _picking = true);
    try {
      final path = camera
          ? await _images.takePhoto()
          : await _images.pickFromGallery();
      if (path == null) return;
      if (!mounted) {
        await _deletePhoto(path);
        return;
      }
      final previous = _imagePath;
      setState(() => _imagePath = path);
      if (previous != _originalImagePath && previous != path) {
        await _deletePhoto(previous);
      }
    } on PlatformException catch (error) {
      debugPrint('Erro de imagem: ${error.code}');
      _message(
        error.code.contains('denied') || error.code.contains('restricted')
            ? 'Acesso à imagem negado. Verifique as permissões do aplicativo.'
            : camera
            ? 'Não foi possível acessar a câmera.'
            : 'Não foi possível acessar a galeria.',
      );
    } catch (error) {
      debugPrint('$error');
      _message('Não foi possível selecionar a imagem.');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _removeImage() async {
    if (_busy) return;
    final previous = _imagePath;
    setState(() => _imagePath = null);
    if (previous != _originalImagePath) await _deletePhoto(previous);
  }

  Future<void> _captureLocation() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() => _locating = true);
    try {
      final position = await _location.getCurrentLocation();
      if (!mounted) return;
      setState(() {
        _latitude = position.latitude;
        _longitude = position.longitude;
      });
      _message('Localização capturada com sucesso!');
    } on LocationException catch (error) {
      if (!mounted) return;
      if (error.issue == LocationIssue.disabled ||
          error.issue == LocationIssue.deniedForever) {
        final open = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Localização indisponível'),
            content: Text(error.message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancelar'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Abrir configurações'),
              ),
            ],
          ),
        );
        if (open == true && mounted) {
          try {
            final opened = error.issue == LocationIssue.disabled
                ? await _location.openLocationSettings()
                : await _location.openAppSettings();
            if (!opened) _message('Abra as configurações manualmente.');
          } catch (_) {
            _message('Abra as configurações manualmente.');
          }
        }
      } else {
        _message(error.message);
      }
    } catch (error) {
      debugPrint('$error');
      _message('Não foi possível capturar a localização.');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _savePlace() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    final valid = _formKey.currentState?.validate() ?? false;
    setState(() => _ratingError = _rating < 1 || _rating > 5);
    if (!valid || _ratingError) return;
    setState(() => _saving = true);
    final place = Place(
      id: widget.place?.id,
      name: _nameController.text.trim(),
      category: _category!,
      rating: _rating,
      notes: _notesController.text.trim(),
      imagePath: _imagePath,
      latitude: _latitude,
      longitude: _longitude,
    );
    try {
      final db = DatabaseHelper.instance;
      if (_editing) {
        if (await db.updatePlace(place) != 1) {
          throw StateError('Lugar não encontrado');
        }
      } else {
        await db.insertPlace(place);
      }
      _saved = true;
      if (_originalImagePath != _imagePath) {
        await _deletePhoto(_originalImagePath);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      debugPrint('Erro ao salvar: $error');
      _message('Não foi possível salvar o lugar.');
      if (!mounted && !_saved && _imagePath != _originalImagePath) {
        await _deletePhoto(_imagePath);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _imageSection() => Column(
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: _picking
            ? Container(
                height: 180,
                width: double.infinity,
                color: Theme.of(context).colorScheme.primaryContainer,
                child: const Center(child: CircularProgressIndicator()),
              )
            : PlacePhoto(
                imagePath: _imagePath,
                height: 180,
                placeholderText: 'Nenhuma foto selecionada',
              ),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _busy ? null : () => _selectImage(true),
              icon: const Icon(Icons.camera_alt_outlined),
              label: const Text('Câmera'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _busy ? null : () => _selectImage(false),
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Galeria'),
            ),
          ),
        ],
      ),
      if (_imagePath != null)
        TextButton.icon(
          onPressed: _busy ? null : _removeImage,
          icon: const Icon(Icons.delete_outline),
          label: const Text('Remover foto'),
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
        ),
    ],
  );
  Widget _notesSection() {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.edit_note, color: theme.colorScheme.primary, size: 26),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Anotações pessoais',
                style: theme.textTheme.titleMedium,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Registre suas experiências e observações sobre este lugar.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _notesController,
          enabled: !_busy,
          minLines: 4,
          maxLines: 8,
          maxLength: 1000,
          keyboardType: TextInputType.multiline,
          textInputAction: TextInputAction.newline,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText: 'O que você achou deste lugar?',
            alignLabelWithHint: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _locationSection() {
    final hasLocation = _latitude != null && _longitude != null;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outline),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(
            hasLocation ? Icons.location_on : Icons.location_on_outlined,
            size: 36,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 8),
          Text(
            _locating
                ? 'Capturando localização...'
                : hasLocation
                ? 'Localização capturada'
                : 'Localização não capturada',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          if (hasLocation) ...[
            const SizedBox(height: 12),
            Text('Latitude: ${_latitude!.toStringAsFixed(6)}'),
            const SizedBox(height: 4),
            Text('Longitude: ${_longitude!.toStringAsFixed(6)}'),
          ],
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _busy ? null : _captureLocation,
            icon: _locating
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location),
            label: Text(
              _locating
                  ? 'Obtendo localização...'
                  : hasLocation
                  ? 'Atualizar localização'
                  : 'Capturar localização',
            ),
          ),
          if (hasLocation)
            TextButton.icon(
              onPressed: _busy
                  ? null
                  : () {
                      setState(() {
                        _latitude = null;
                        _longitude = null;
                      });
                      _message('Localização removida.');
                    },
              icon: const Icon(Icons.delete_outline),
              label: const Text('Remover localização'),
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Editar lugar' : 'Novo lugar')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _imageSection(),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _nameController,
                  enabled: !_busy,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Nome do lugar',
                    hintText: 'Ex.: Parque da Cidade',
                    prefixIcon: Icon(Icons.place_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final name = value?.trim() ?? '';
                    if (name.isEmpty) return 'Informe o nome do lugar.';
                    if (name.runes.length < 3) {
                      return 'O nome deve ter pelo menos 3 caracteres.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Categoria',
                    prefixIcon: Icon(Icons.category_outlined),
                    border: OutlineInputBorder(),
                  ),
                  items: _categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: _busy
                      ? null
                      : (value) => setState(() => _category = value),
                  validator: (value) => value == null || value.isEmpty
                      ? 'Selecione uma categoria.'
                      : null,
                ),
                const SizedBox(height: 24),
                Column(
                  children: [
                    Text(
                      'Avaliação',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    StarRating(
                      rating: _rating,
                      size: 36,
                      onRatingChanged: _busy
                          ? null
                          : (value) => setState(() {
                              _rating = value;
                              _ratingError = false;
                            }),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _rating == 0
                          ? 'Selecione uma avaliação'
                          : '$_rating de 5 estrelas',
                    ),
                    if (_ratingError)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          'Selecione uma nota de 1 a 5.',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                _notesSection(),
                const SizedBox(height: 24),
                _locationSection(),
                const SizedBox(height: 24),
                SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: _busy ? null : _savePlace,
                    icon: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(
                      _saving
                          ? 'Salvando...'
                          : _editing
                          ? 'Salvar alterações'
                          : 'Salvar lugar',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
