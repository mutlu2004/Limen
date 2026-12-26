import 'package:x_notebook/core/ui_text.dart';

import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// Seçilen PDF dosyasının adı ve baytları.
class PickedPdf {
  const PickedPdf({required Uint8List this.bytes, this.name}) : path = null;
  const PickedPdf.file({required String this.path, this.name}) : bytes = null;

  final String? path;

  final Uint8List? bytes;
  final String? name;
}

/// Sistem dosya seçici (SAF) soyutlaması; testler sahte uygulamayla değiştirir.
abstract class PdfPickService {
  Future<PickedPdf?> pickPdf();
}

/// Android sistem belge seçicisinden PDF seçer (`file_picker`).
class DevicePdfPickService implements PdfPickService {
  const DevicePdfPickService();

  @override
  Future<PickedPdf?> pickPdf() async {
    final List<PlatformFile> files = await FilePicker.pickFiles(
      dialogTitle: uiText('PDF seç'),
      type: FileType.custom,
      allowedExtensions: <String>['pdf'],
    );
    if (files.isEmpty) return null;
    final PlatformFile file = files.first;
    final path = file.path;
    if (path != null) return PickedPdf.file(path: path, name: file.name);
    final Uint8List bytes = await file.readAsBytes();
    return PickedPdf(bytes: bytes, name: file.name);
  }
}
