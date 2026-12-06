import 'package:material_ui/material_ui.dart';

import '../database/database_helper.dart';
import '../models/place.dart';
import '../services/image_service.dart';
import '../widgets/place_card.dart';
import 'place_details_screen.dart';
import 'place_form_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  final Future<List<Place>> Function()? loadPlaces;
  const HomeScreen({super.key, this.loadPlaces});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Place> _places = [];
  bool _isLoading = true;
  String? _error;
  @override
  void initState() {
    super.initState();
    _loadPlaces();
    if (widget.loadPlaces == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _recoverImage();
      });
    }
  }

  Future<void> _recoverImage() async {
    try {
      final path = await ImageService.instance.recoverLostImage();
      if (path == null) return;
      if (!mounted) {
        await ImageService.instance.deleteImage(path);
        return;
      }
      // A recovered photo is offered as a new draft, never overwrites an existing place.
      await _openPlaceForm(recoveredImagePath: path);
    } catch (error) {
      debugPrint('Erro ao recuperar imagem: $error');
    }
  }

  Future<void> _loadPlaces() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final places =
          await (widget.loadPlaces?.call() ??
              DatabaseHelper.instance.getPlaces());
      if (mounted) {
        setState(() {
          _places = places;
          _isLoading = false;
        });
      }
    } catch (error) {
      debugPrint('Erro ao carregar lugares: $error');
      if (mounted) {
        setState(() {
          _error = 'Não foi possível carregar os lugares.';
          _isLoading = false;
        });
      }
    }
  }

  void _message(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _openPlaceForm({String? recoveredImagePath}) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PlaceFormScreen(recoveredImagePath: recoveredImagePath),
      ),
    );
    if (!mounted || result != true) return;
    await _loadPlaces();
    _message('Lugar cadastrado com sucesso!');
  }

  Future<void> _openPlaceDetails(Place place) async {
    final deleted = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => PlaceDetailsScreen(place: place)),
    );
    if (!mounted) return;
    await _loadPlaces();
    if (deleted == true) _message('Lugar excluído com sucesso!');
  }

  Widget _buildEmptyState() => LayoutBuilder(
    builder: (context, constraints) => RefreshIndicator(
      onRefresh: _loadPlaces,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.map_outlined,
                    size: 100,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Nenhum lugar cadastrado',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Registre os lugares que você visitou e guarde suas melhores experiências.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
  Widget _buildBody() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 72,
                color: Theme.of(context).colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _loadPlaces,
                icon: const Icon(Icons.refresh),
                label: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
      );
    }
    if (_places.isEmpty) return _buildEmptyState();
    return RefreshIndicator(
      onRefresh: _loadPlaces,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        itemCount: _places.length,
        itemBuilder: (_, index) {
          final place = _places[index];
          return PlaceCard(
            key: ValueKey(place.id),
            place: place,
            onTap: () => _openPlaceDetails(place),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Meus Lugares'),
      centerTitle: false,
      actions: [
        IconButton(
          tooltip: 'Configurações',
          icon: const Icon(Icons.settings_outlined),
          onPressed: () => Navigator.push<void>(
            context,
            MaterialPageRoute(builder: (_) => const SettingsScreen()),
          ),
        ),
      ],
    ),
    body: _buildBody(),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () => _openPlaceForm(),
      icon: const Icon(Icons.add),
      label: const Text('Novo lugar'),
    ),
  );
}
