import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class ImageService {
  static final instance = ImageService._();
  ImageService._();
  final _picker = ImagePicker();
  Future<String?> takePhoto() => _pick(ImageSource.camera);
  Future<String?> pickFromGallery() => _pick(ImageSource.gallery);
  Future<String?> _pick(ImageSource source) async {
    final image = await _picker.pickImage(
      source: source,
      maxWidth: 1920,
      maxHeight: 1920,
      imageQuality: 85,
    );
    return image == null ? null : await _save(image);
  }

  Future<Directory> _directory() async => Directory(
    p.join((await getApplicationDocumentsDirectory()).path, 'place_images'),
  );
  Future<String> _save(XFile image) async {
    final dir = await _directory();
    await dir.create(recursive: true);
    final ext = p.extension(image.path);
    final target = p.join(
      dir.path,
      'place_${DateTime.now().microsecondsSinceEpoch}${ext.isEmpty ? '.jpg' : ext}',
    );
    return (await File(image.path).copy(target)).path;
  }

  Future<void> deleteImage(String? imagePath) async {
    if (imagePath == null || imagePath.isEmpty) return;
    final dir = await _directory();
    if (!p.isWithin(dir.path, p.normalize(imagePath))) return;
    final file = File(imagePath);
    if (await file.exists()) await file.delete();
  }

  // Android may destroy the activity while the native picker is open.
  Future<String?> recoverLostImage() async {
    if (!Platform.isAndroid) return null;
    final response = await _picker.retrieveLostData();
    if (response.isEmpty) return null;
    final files = response.files;
    if (files != null && files.isNotEmpty) return _save(files.first);
    if (response.exception != null) throw response.exception!;
    return null;
  }
}
