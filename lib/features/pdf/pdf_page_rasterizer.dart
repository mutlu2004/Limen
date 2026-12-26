import 'package:x_notebook/core/ui_text.dart';

import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/pdf/pdf_models.dart';
import '../../core/pdf/pdf_raster_image.dart';
import '../../data/database/app_database.dart';
import '../../data/models/object_content.dart';
import '../editor/ink_painter.dart';
import '../editor/object_painters.dart';
import '../editor/paper_painter.dart';

/// Bir sayfanın rasterleştirilmesi için gereken tüm girdiler.
class PageRasterRequest {
  const PageRasterRequest({
    required this.page,
    required this.paperStyle,
    required this.paperColor,
    required this.lineColor,
    required this.objects,
    this.images = const <String, ui.Image>{},
    this.pdfRaster,
  });

  final PageRow page;
  final String paperStyle;
  final Color paperColor;
  final Color lineColor;
  final List<PageObjectRow> objects;
  final Map<String, ui.Image> images;

  /// PDF arka planı (PDF sayfalarında); şablon sayfalarında `null`.
  final PdfRaster? pdfRaster;
}

/// Flattened PDF için tüm sayfayı, vektör PDF için arka planı ve tek
/// çıkartma/GIF'leri PNG baytlarına çevirir.
abstract class PageRasterizer {
  Future<Uint8List> rasterizeBackground(
    PageRasterRequest request, {
    double scale = 2.0,
  });

  Future<Uint8List> rasterizeFullPage(
    PageRasterRequest request, {
    double scale = 2.0,
  });

  Future<Uint8List> rasterizeElement(
    ElementContent content, {
    Size size = const Size(112, 112),
    double scale = 2.0,
  });
}

/// `dart:ui` `PictureRecorder` + mevcut Flutter boyacılarını kullanan üretim
/// rasterleştiricisi.
class FlutterPageRasterizer implements PageRasterizer {
  const FlutterPageRasterizer();

  Future<Uint8List> _rasterize(
    Size logicalSize,
    double scale,
    Future<void> Function(Canvas canvas) paint,
  ) async {
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(recorder);
    canvas.scale(scale);
    await paint(canvas);
    final ui.Picture picture = recorder.endRecording();
    final int pixelWidth = (logicalSize.width * scale).round().clamp(1, 8192);
    final int pixelHeight = (logicalSize.height * scale).round().clamp(1, 8192);
    final ui.Image image = await picture.toImage(pixelWidth, pixelHeight);
    try {
      final ByteData? data = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      if (data == null) {
        throw StateError(uiText('Sayfa görüntüsü kodlanamadı.'));
      }
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    } finally {
      image.dispose();
      picture.dispose();
    }
  }

  Future<void> _paintBackground(
    Canvas canvas,
    Size logicalSize,
    PageRasterRequest request,
  ) async {
    final PdfRaster? raster = request.pdfRaster;
    if (raster != null) {
      final ui.Image image = await pdfRasterToUiImage(raster);
      try {
        canvas.drawImageRect(
          image,
          Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
          Offset.zero & logicalSize,
          Paint()..filterQuality = FilterQuality.medium,
        );
      } finally {
        image.dispose();
      }
      return;
    }
    PaperPainter(
      paperStyle: request.paperStyle,
      paperColor: request.paperColor,
      lineColor: request.lineColor,
    ).paint(canvas, logicalSize);
  }

  @override
  Future<Uint8List> rasterizeBackground(
    PageRasterRequest request, {
    double scale = 2.0,
  }) {
    final Size size = Size(request.page.width, request.page.height);
    return _rasterize(
      size,
      scale,
      (Canvas canvas) => _paintBackground(canvas, size, request),
    );
  }

  @override
  Future<Uint8List> rasterizeFullPage(
    PageRasterRequest request, {
    double scale = 2.0,
  }) {
    final Size size = Size(request.page.width, request.page.height);
    return _rasterize(size, scale, (Canvas canvas) async {
      await _paintBackground(canvas, size, request);
      CommittedInkPainter(
        objects: request.objects,
        pageSize: size,
        images: request.images,
        animationPhase: 0,
      ).paint(canvas, size);
    });
  }

  @override
  Future<Uint8List> rasterizeElement(
    ElementContent content, {
    Size size = const Size(112, 112),
    double scale = 2.0,
  }) {
    return _rasterize(size, scale, (Canvas canvas) async {
      paintElementArt(
        canvas,
        Offset.zero & size,
        content.elementKey,
        phase: 0,
        animated: false,
      );
    });
  }
}
