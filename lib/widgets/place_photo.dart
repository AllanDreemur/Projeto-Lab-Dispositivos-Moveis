import 'dart:io';

import 'package:material_ui/material_ui.dart';

class PlacePhoto extends StatelessWidget {
  final String? imagePath;
  final double height;
  final String? placeholderText;
  const PlacePhoto({
    super.key,
    this.imagePath,
    required this.height,
    this.placeholderText,
  });
  Widget _placeholder(BuildContext context) => Container(
    width: double.infinity,
    height: height,
    color: Theme.of(context).colorScheme.primaryContainer,
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.image_outlined,
          size: 60,
          color: Theme.of(context).colorScheme.onPrimaryContainer,
        ),
        if (placeholderText != null) ...[
          const SizedBox(height: 8),
          Text(placeholderText!),
        ],
      ],
    ),
  );
  @override
  Widget build(BuildContext context) {
    final path = imagePath;
    if (path == null || path.isEmpty) return _placeholder(context);
    return Image.file(
      File(path),
      width: double.infinity,
      height: height,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => _placeholder(context),
    );
  }
}
