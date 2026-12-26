import 'package:x_notebook/core/ui_text.dart';

import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// #37 — SAF "farklı kaydet": üretilen PDF baytlarını kullanıcının seçtiği
/// konuma yazar. Kullanıcı iptal ederse `null` döner.
abstract class ExportService {
  Future<Uri?> saveToDevice({
    required String fileName,
    required Uint8List bytes,
    String mimeType = 'application/pdf',
  });
}

class DeviceExportService implements ExportService {
  const DeviceExportService();

  @override
  Future<Uri?> saveToDevice({
    required String fileName,
    required Uint8List bytes,
    String mimeType = 'application/pdf',
  }) {
    return FilePicker.saveFile(
      dialogTitle: uiText('PDF kaydet'),
      fileName: fileName,
      bytes: bytes,
      mimeType: mimeType,
    );
  }
}
