import 'dart:async';
import 'dart:ui' as ui;

import 'pdf_models.dart';

/// Ham RGBA piksel baytlarını `ui.Image`'a çevirir. Çağıran `dispose` eder.
Future<ui.Image> pdfRasterToUiImage(PdfRaster raster) async {
  final ui.ImmutableBuffer buffer = await ui.ImmutableBuffer.fromUint8List(
    raster.rgba,
  );
  ui.ImageDescriptor? descriptor;
  ui.Codec? codec;
  try {
    descriptor = ui.ImageDescriptor.raw(
      buffer,
      width: raster.width,
      height: raster.height,
      pixelFormat: ui.PixelFormat.rgba8888,
    );
    codec = await descriptor.instantiateCodec();
    final ui.FrameInfo frame = await codec.getNextFrame();
    return frame.image;
  } finally {
    codec?.dispose();
    descriptor?.dispose();
    buffer.dispose();
  }
}
