import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// Seçilen/çekilen görselin ham verisi.
class PickedImage {
  const PickedImage({required this.bytes, this.name, this.mimeType});
  final Uint8List bytes;
  final String? name;
  final String? mimeType;
}

/// Cihaz galerisi / kamera soyutlaması; testler sahte uygulamayla değiştirir.
abstract class ImagePickService {
  Future<PickedImage?> pickFromGallery();
  Future<PickedImage?> captureWithCamera();
}

/// Android `image_picker` (sistem galeri seçici + kamera) uygulaması.
class DeviceImagePickService implements ImagePickService {
  DeviceImagePickService({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<PickedImage?> pickFromGallery() =>
      _pick(ImageSource.gallery, maxWidth: 2048);

  @override
  Future<PickedImage?> captureWithCamera() =>
      _pick(ImageSource.camera, maxWidth: 2048);

  Future<PickedImage?> _pick(ImageSource source, {double? maxWidth}) async {
    final XFile? file = await _picker.pickImage(
      source: source,
      maxWidth: maxWidth,
      imageQuality: 92,
    );
    if (file == null) return null;
    final Uint8List bytes = await file.readAsBytes();
    if (bytes.isEmpty) return null;
    return PickedImage(
      bytes: bytes,
      name: file.name,
      mimeType: file.mimeType,
    );
  }
}
