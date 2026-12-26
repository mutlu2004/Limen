import 'package:x_notebook/core/ui_text.dart';

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'dart:ui' show Color, Offset, Path, PathMetric, Rect, Size, Tangent;

import '../../core/ids/id_generator.dart';
import '../../core/ink/ink_codec.dart';
import '../../core/ink/ink_path.dart';
import '../../core/ink/shape_geometry.dart';
import '../../core/pdf/pdf_engine.dart';
import '../../core/pdf/pdf_export_mode.dart';
import '../../core/pdf/pdf_models.dart';
import '../../data/database/app_database.dart';
import '../../data/models/object_content.dart';
import '../../data/models/object_ops.dart';
import '../../data/models/shape_style.dart';
import '../../data/models/stroke_style.dart';
import '../../data/repositories/document_repository.dart';
import '../../data/repositories/media_repository.dart';
import '../../data/repositories/object_repository.dart';
import '../../data/repositories/page_repository.dart';
import '../../design_system/app_tokens.dart' show AppPalette;
import '../../design_system/palette_keys.dart';
import 'pdf_page_rasterizer.dart';

/// #35 — `PdfExport.export(documentId, mode)`: bir belgeyi tek PDF dosyasına
/// çevirir.
///
/// - `flattened`: her sayfa raster görüntü + PDF (mürekkep/nesneler dahil).
/// - `vector`: PDF/şablon arka planı raster; çizgi, şekil ve metinler PDF
///   vektör nesneleri olarak gömülür (Noto Sans Türkçe gliflerle).
///
/// Çıktı dosyası çakışırsa adına `(1)`, `(2)` … eklenir.
class PdfExport {
  PdfExport(
    this._db, {
    required this.engine,
    required this.media,
    this.outputDirectory,
    PageRasterizer? rasterizer,
    IdGenerator? ids,
    int Function()? clock,
  }) : _rasterizer = rasterizer ?? const FlutterPageRasterizer(),
       _ids = ids ?? UuidV7Generator(),
       _clock = clock ?? (() => DateTime.now().toUtc().millisecondsSinceEpoch);

  final AppDatabase _db;
  final PdfEngine engine;
  final MediaRepository media;
  final Directory? outputDirectory;
  final PageRasterizer _rasterizer;
  final IdGenerator _ids;
  final int Function() _clock;

  DocumentRepository _docs() =>
      DocumentRepository(_db, ids: _ids, clock: _clock);
  PageRepository _pages() => PageRepository(_db, ids: _ids, clock: _clock);
  ObjectRepository _objects() =>
      ObjectRepository(_db, ids: _ids, clock: _clock);

  /// Belgeyi seçilen biçimde çözer ve çakışmasız adla diske yazar.
  Future<File> export(String documentId, PdfExportMode mode) async {
    final DocumentRow? document = await _docs().getDocument(documentId);
    if (document == null || document.deletedAt != null) {
      throw StateError(uiText('Belge bulunamadı.'));
    }
    final Uint8List bytes = await buildPdfBytes(documentId, mode);
    return writeExportFile(document.title, bytes);
  }

  /// Çakışma olursa ` (1)`, ` (2)` ekleyerek PDF baytlarını yazar.
  Future<File> writeExportFile(String title, Uint8List bytes) async {
    final Directory directory =
        outputDirectory ??
        Directory(p.join(Directory.systemTemp.path, 'x_notebook_exports'));
    if (!directory.existsSync()) directory.createSync(recursive: true);
    final String base = _safeBaseName(title);
    int suffix = 0;
    while (true) {
      final String name = suffix == 0 ? '$base.pdf' : '$base ($suffix).pdf';
      final File file = File(p.join(directory.path, name));
      if (!file.existsSync()) {
        file.writeAsBytesSync(bytes, flush: true);
        return file;
      }
      suffix++;
    }
  }

  String _safeBaseName(String title) {
    String cleaned = title
        .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), '_')
        .trim()
        .replaceAll(RegExp(r'[. ]+$'), '');
    if (cleaned.isEmpty) cleaned = uiText('Belge');
    if (cleaned.length > 80) cleaned = cleaned.substring(0, 80).trim();
    if (cleaned.isEmpty) cleaned = uiText('Belge');
    return cleaned;
  }

  /// PDF baytlarını üretir (dosya yazmaz; testler ve paylaşım için kullanışlı).
  Future<Uint8List> buildPdfBytes(String documentId, PdfExportMode mode) async {
    final DocumentRow? document = await _docs().getDocument(documentId);
    if (document == null || document.deletedAt != null) {
      throw StateError(uiText('Belge bulunamadı.'));
    }
    final List<PageRow> pages = await _pages().getPages(documentId);
    if (pages.isEmpty) {
      throw StateError(uiText('Bu belgede dışa aktarılacak sayfa yok.'));
    }
    final List<TemplateRow> templates = await _db.select(_db.templates).get();
    final Map<String, String> paperStyleByTemplate = <String, String>{
      for (final TemplateRow template in templates)
        template.id: template.paperStyle,
    };

    final Map<String, Uint8List?> mediaBytes = <String, Uint8List?>{};
    final Map<String, ui.Image?> decodedImages = <String, ui.Image?>{};

    Future<Uint8List?> bytesFor(String mediaId) async {
      if (mediaBytes.containsKey(mediaId)) return mediaBytes[mediaId];
      final MediaFileRow? row = await media.getById(mediaId);
      final Uint8List? bytes = row == null ? null : await media.readBytes(row);
      mediaBytes[mediaId] = bytes;
      return bytes;
    }

    Future<ui.Image?> decodedImageFor(String mediaId) async {
      if (decodedImages.containsKey(mediaId)) return decodedImages[mediaId];
      final Uint8List? bytes = await bytesFor(mediaId);
      if (bytes == null || bytes.isEmpty) {
        decodedImages[mediaId] = null;
        return null;
      }
      try {
        final ui.Codec codec = await ui.instantiateImageCodec(bytes);
        final ui.FrameInfo frame = await codec.getNextFrame();
        codec.dispose();
        decodedImages[mediaId] = frame.image;
        return frame.image;
      } catch (_) {
        decodedImages[mediaId] = null;
        return null;
      }
    }

    final List<_PageBundle> bundles = <_PageBundle>[];
    final List<ui.Image> openedImages = <ui.Image>[];
    try {
      for (final PageRow page in pages) {
        final List<PageObjectRow> objects = await _objects().getPageObjects(
          page.id,
        );
        final Map<String, ui.Image> pageImages = <String, ui.Image>{};
        for (final PageObjectRow object in objects) {
          final String? mediaId = object.mediaId;
          if (object.kind != 'image' || mediaId == null) continue;
          final ui.Image? image = await decodedImageFor(mediaId);
          if (image != null) {
            pageImages[mediaId] = image;
            if (!openedImages.contains(image)) openedImages.add(image);
          }
        }

        PdfRaster? pdfRaster;
        if (page.backgroundKind == 'pdf') {
          final String? mediaId = page.backgroundMediaId;
          final int? pageIndex = page.pdfPageIndex;
          if (mediaId == null || pageIndex == null) {
            throw StateError(uiText('PDF sayfası kaynağı eksik.'));
          }
          final Uint8List? bytes = await bytesFor(mediaId);
          if (bytes == null) {
            throw StateError(uiText('PDF kaynağı bulunamadı.'));
          }
          try {
            pdfRaster = await engine.renderPage(
              bytes,
              pageIndex,
              scale: 1.6,
              sourceName: mediaId,
            );
          } catch (_) {
            pdfRaster = null;
          }
          if (pdfRaster == null) {
            throw StateError(uiText('PDF sayfası görüntülenemedi.'));
          }
        }

        final String templateId =
            page.templateId ?? document.templateId ?? 'kareli';
        final String paperStyle =
            paperStyleByTemplate[templateId] ??
            (page.backgroundKind == 'blank' ? 'blank' : 'grid');
        final Color paperColor = page.backgroundKind == 'pdf'
            ? const Color(0xFFFFFFFF)
            : paperColorForPalette(AppPalette.light, document.paperColor);
        final Color lineColor = page.backgroundKind == 'pdf'
            ? const Color(0xFFD3D5D5)
            : paperLineColorForPalette(AppPalette.light, document.paperColor);
        final PageRasterRequest request = PageRasterRequest(
          page: page,
          paperStyle: paperStyle,
          paperColor: paperColor,
          lineColor: lineColor,
          objects: objects,
          images: pageImages,
          pdfRaster: pdfRaster,
        );
        final Uint8List backgroundPng = await _rasterizer.rasterizeBackground(
          request,
          scale: 2.0,
        );
        Uint8List? fullPng;
        if (mode == PdfExportMode.flattened) {
          fullPng = await _rasterizer.rasterizeFullPage(request, scale: 2.0);
        }
        bundles.add(
          _PageBundle(
            request: request,
            backgroundPng: backgroundPng,
            fullPng: fullPng,
          ),
        );
      }

      final _PdfFonts fonts = await _PdfFonts.load();
      final Map<String, Uint8List> elementPngs = <String, Uint8List>{};
      if (mode == PdfExportMode.vector) {
        for (final _PageBundle bundle in bundles) {
          for (final PageObjectRow object in bundle.request.objects) {
            if (object.kind != 'element') continue;
            final ElementContent? content = ElementContent.fromProps(
              object.props,
            );
            if (content == null) continue;
            try {
              elementPngs[object.id] = await _rasterizer.rasterizeElement(
                content,
                size: Size(
                  math.max(1, object.width),
                  math.max(1, object.height),
                ),
                scale: 1.5,
              );
            } catch (_) {
              // Çıkartma rasterleştirilemezse sayfada boş bırakılır.
            }
          }
        }
      }

      final pw.Document pdf = pw.Document(
        title: document.title,
        author: 'Limen',
        creator: 'Limen',
      );
      final pw.ThemeData theme = pw.ThemeData.withFont(
        base: fonts.regular,
        bold: fonts.bold,
        italic: fonts.italic,
        boldItalic: fonts.boldItalic,
      );
      for (final _PageBundle bundle in bundles) {
        final PageRow page = bundle.request.page;
        pdf.addPage(
          pw.Page(
            pageFormat: PdfPageFormat(page.width, page.height),
            margin: pw.EdgeInsets.zero,
            theme: theme,
            build: (pw.Context context) {
              if (mode == PdfExportMode.flattened) {
                return pw.Image(
                  pw.MemoryImage(bundle.fullPng!),
                  fit: pw.BoxFit.fill,
                );
              }
              return pw.SizedBox(
                width: page.width,
                height: page.height,
                child: pw.Stack(
                  children: _vectorPageChildren(
                    request: bundle.request,
                    backgroundPng: bundle.backgroundPng,
                    fonts: fonts,
                    elementPngs: elementPngs,
                    mediaBytes: mediaBytes,
                  ),
                ),
              );
            },
          ),
        );
      }
      return await pdf.save();
    } finally {
      for (final ui.Image image in openedImages) {
        image.dispose();
      }
    }
  }

  List<pw.Widget> _vectorPageChildren({
    required PageRasterRequest request,
    required Uint8List backgroundPng,
    required _PdfFonts fonts,
    required Map<String, Uint8List> elementPngs,
    required Map<String, Uint8List?> mediaBytes,
  }) {
    final Size pageSize = Size(request.page.width, request.page.height);
    final List<pw.Widget> children = <pw.Widget>[
      pw.Positioned.fill(
        child: pw.Image(pw.MemoryImage(backgroundPng), fit: pw.BoxFit.fill),
      ),
    ];
    final Map<String, List<PageObjectRow>> childrenByParent =
        <String, List<PageObjectRow>>{};
    for (final PageObjectRow object in request.objects) {
      final String? parentId = object.parentId;
      if (parentId != null) {
        childrenByParent
            .putIfAbsent(parentId, () => <PageObjectRow>[])
            .add(object);
      }
    }
    final Set<String> liveIds = request.objects
        .map((PageObjectRow o) => o.id)
        .toSet();
    for (final PageObjectRow object in request.objects) {
      final String? parentId = object.parentId;
      if (parentId != null && liveIds.contains(parentId)) continue;
      children.addAll(
        _vectorObject(
          object,
          canvasSize: pageSize,
          childrenByParent: childrenByParent,
          fonts: fonts,
          elementPngs: elementPngs,
          mediaBytes: mediaBytes,
        ),
      );
    }
    return children;
  }

  List<pw.Widget> _vectorObject(
    PageObjectRow row, {
    required Size canvasSize,
    required Map<String, List<PageObjectRow>> childrenByParent,
    required _PdfFonts fonts,
    required Map<String, Uint8List> elementPngs,
    required Map<String, Uint8List?> mediaBytes,
  }) {
    switch (row.kind) {
      case 'stroke':
        return <pw.Widget>[
          _fullCanvasPaint(canvasSize, (PdfGraphics canvas) {
            final Uint8List? inkBytes = row.ink;
            if (inkBytes == null) return;
            _drawInkOnPdf(
              canvas,
              ink: inkFromBytes(inkBytes),
              style: parseStrokeStyle(row.props),
              canvasHeight: canvasSize.height,
              rotation: row.rotation,
              center: Offset(row.x + row.width / 2, row.y + row.height / 2),
            );
          }),
        ];
      case 'shape':
        return <pw.Widget>[
          _fullCanvasPaint(canvasSize, (PdfGraphics canvas) {
            _drawShapeOnPdf(canvas, row: row, canvasHeight: canvasSize.height);
          }),
        ];
      case 'text':
        final TextBoxContent content = TextBoxContent.fromProps(row.props);
        if (content.text.isEmpty) return const <pw.Widget>[];
        return <pw.Widget>[
          pw.Positioned(
            left: row.x,
            top: row.y,
            child: pw.Transform.rotate(
              angle: row.rotation * math.pi / 180,
              alignment: pw.Alignment.center,
              child: pw.SizedBox(
                width: math.max(1, row.width),
                height: math.max(1, row.height),
                child: pw.Stack(
                  children: <pw.Widget>[
                    if (content.highlightColor != null)
                      pw.Positioned.fill(
                        child: pw.Container(
                          color: _pdfColorWithAlpha(
                            content.highlightColor!,
                            0.45,
                          ),
                        ),
                      ),
                    pw.Positioned(
                      left: 0,
                      top: 0,
                      child: pw.SizedBox(
                        width: math.max(1, row.width),
                        child: pw.Text(
                          content.text,
                          textAlign: _pdfTextAlign(content.align),
                          style: _textBoxPdfStyle(content, fonts),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ];
      case 'sticky':
        final StickyNoteContent content = StickyNoteContent.fromProps(
          row.props,
        );
        final Color fill = Color(stickyColorOption(content.colorKey).argb);
        final Size stickySize = Size(
          math.max(1, row.width),
          math.max(1, row.height),
        );
        final List<PageObjectRow> children =
            childrenByParent[row.id] ?? const <PageObjectRow>[];
        final List<pw.Widget> inner = <pw.Widget>[
          pw.Positioned(
            left: 1.5,
            top: 2.5,
            child: pw.Container(
              width: stickySize.width,
              height: stickySize.height,
              decoration: pw.BoxDecoration(
                color: const PdfColor(0, 0, 0, 0.18),
                borderRadius: pw.BorderRadius.circular(6),
              ),
            ),
          ),
          pw.Positioned.fill(
            child: pw.Container(
              decoration: pw.BoxDecoration(
                color: PdfColor.fromInt(fill.toARGB32()),
                borderRadius: pw.BorderRadius.circular(6),
                border: pw.Border.all(
                  color: PdfColor.fromInt(
                    Color.lerp(fill, const Color(0xFF000000), 0.18)!.toARGB32(),
                  ),
                  width: 1,
                ),
              ),
            ),
          ),
        ];
        if (content.text.isNotEmpty) {
          inner.add(
            pw.Positioned(
              left: 12,
              top: 12,
              right: 12,
              bottom: 12,
              child: pw.Text(
                content.text,
                style: const pw.TextStyle(
                  color: PdfColor.fromInt(0xFF2B2A26),
                  fontSize: 15,
                  lineSpacing: 4,
                ),
              ),
            ),
          );
        }
        for (final PageObjectRow child in children) {
          inner.addAll(
            _vectorObject(
              child,
              canvasSize: stickySize,
              childrenByParent: childrenByParent,
              fonts: fonts,
              elementPngs: elementPngs,
              mediaBytes: mediaBytes,
            ),
          );
        }
        return <pw.Widget>[
          pw.Positioned(
            left: row.x,
            top: row.y,
            child: pw.Transform.rotate(
              angle: row.rotation * math.pi / 180,
              alignment: pw.Alignment.center,
              child: pw.ClipRRect(
                horizontalRadius: 6,
                verticalRadius: 6,
                child: pw.SizedBox(
                  width: stickySize.width,
                  height: stickySize.height,
                  child: pw.Stack(children: inner),
                ),
              ),
            ),
          ),
        ];
      case 'image':
        final ImageContent content = ImageContent.fromProps(row.props);
        final Uint8List? bytes = row.mediaId == null
            ? null
            : mediaBytes[row.mediaId!];
        final pw.MemoryImage? memory = _safeMemoryImage(bytes);
        final double width = math.max(1, row.width);
        final double height = math.max(1, row.height);
        pw.Widget inner;
        if (memory == null) {
          inner = pw.Container(
            width: width,
            height: height,
            color: const PdfColor.fromInt(0xFFE3DFD8),
            alignment: pw.Alignment.center,
            child: pw.Text(
              uiText('Resim'),
              style: const pw.TextStyle(
                color: PdfColor.fromInt(0xFF9B958C),
                fontSize: 12,
              ),
            ),
          );
        } else {
          final ImageCrop crop = content.crop;
          final double fullWidth = width / math.max(0.04, crop.width);
          final double fullHeight = height / math.max(0.04, crop.height);
          inner = pw.ClipRRect(
            horizontalRadius: 4,
            verticalRadius: 4,
            child: pw.SizedBox(
              width: width,
              height: height,
              child: pw.Stack(
                children: <pw.Widget>[
                  pw.Positioned(
                    left: -crop.x * fullWidth,
                    top: -crop.y * fullHeight,
                    child: pw.Image(
                      memory,
                      width: fullWidth,
                      height: fullHeight,
                      fit: pw.BoxFit.fill,
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        final pw.Widget rotated = pw.Transform.rotate(
          angle: row.rotation * math.pi / 180,
          alignment: pw.Alignment.center,
          child: inner,
        );
        final pw.Widget faded = content.opacity < 0.999
            ? pw.Opacity(
                opacity: content.opacity.clamp(0.0, 1.0),
                child: rotated,
              )
            : rotated;
        return <pw.Widget>[
          pw.Positioned(left: row.x, top: row.y, child: faded),
        ];
      case 'element':
        final Uint8List? png = elementPngs[row.id];
        if (png == null) return const <pw.Widget>[];
        final pw.MemoryImage? memory = _safeMemoryImage(png);
        if (memory == null) return const <pw.Widget>[];
        return <pw.Widget>[
          pw.Positioned(
            left: row.x,
            top: row.y,
            child: pw.Transform.rotate(
              angle: row.rotation * math.pi / 180,
              alignment: pw.Alignment.center,
              child: pw.SizedBox(
                width: math.max(1, row.width),
                height: math.max(1, row.height),
                child: pw.Image(memory, fit: pw.BoxFit.fill),
              ),
            ),
          ),
        ];
      default:
        return const <pw.Widget>[];
    }
  }

  pw.Widget _fullCanvasPaint(
    Size canvasSize,
    void Function(PdfGraphics canvas) paint,
  ) {
    return pw.Positioned(
      left: 0,
      top: 0,
      child: pw.SizedBox(
        width: canvasSize.width,
        height: canvasSize.height,
        child: pw.CustomPaint(
          size: PdfPoint(canvasSize.width, canvasSize.height),
          painter: (PdfGraphics canvas, PdfPoint size) => paint(canvas),
        ),
      ),
    );
  }

  pw.MemoryImage? _safeMemoryImage(Uint8List? bytes) {
    if (bytes == null || bytes.isEmpty) return null;
    try {
      return pw.MemoryImage(bytes);
    } catch (_) {
      return null;
    }
  }
}

class _PageBundle {
  const _PageBundle({
    required this.request,
    required this.backgroundPng,
    required this.fullPng,
  });

  final PageRasterRequest request;
  final Uint8List backgroundPng;
  final Uint8List? fullPng;
}

class _PdfFonts {
  const _PdfFonts({
    required this.regular,
    required this.bold,
    required this.italic,
    required this.boldItalic,
  });

  final pw.Font regular;
  final pw.Font bold;
  final pw.Font italic;
  final pw.Font boldItalic;

  static Future<_PdfFonts>? _cached;

  static Future<_PdfFonts> load() => _cached ??= _load();

  static Future<_PdfFonts> _load() async {
    Future<pw.Font> read(String asset) async =>
        pw.Font.ttf(await rootBundle.load(asset));
    return _PdfFonts(
      regular: await read('assets/fonts/NotoSans-Regular.ttf'),
      bold: await read('assets/fonts/NotoSans-Bold.ttf'),
      italic: await read('assets/fonts/NotoSans-Italic.ttf'),
      boldItalic: await read('assets/fonts/NotoSans-BoldItalic.ttf'),
    );
  }
}

PdfColor _pdfColorWithAlpha(int argb, double factor) {
  final int alpha = (argb >> 24) & 0xFF;
  final double a = (alpha / 255.0) * factor.clamp(0.0, 1.0);
  return PdfColor.fromInt(
    ((a * 255).round().clamp(0, 255) << 24) | (argb & 0x00FFFFFF),
  );
}

pw.TextAlign _pdfTextAlign(String align) {
  switch (align) {
    case 'center':
      return pw.TextAlign.center;
    case 'right':
      return pw.TextAlign.right;
    default:
      return pw.TextAlign.left;
  }
}

pw.TextStyle _textBoxPdfStyle(TextBoxContent content, _PdfFonts fonts) {
  final bool bold = content.bold;
  final bool italic = content.italic;
  return pw.TextStyle(
    color: PdfColor.fromInt(content.color),
    fontSize: content.fontSize,
    fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
    fontStyle: italic ? pw.FontStyle.italic : pw.FontStyle.normal,
    font: !bold && !italic ? fonts.regular : null,
    fontNormal: fonts.regular,
    fontBold: fonts.bold,
    fontItalic: fonts.italic,
    fontBoldItalic: fonts.boldItalic,
    decoration: content.underline ? pw.TextDecoration.underline : null,
    lineSpacing: content.fontSize * 0.3,
  );
}

Offset _rotatePoint(Offset point, Offset center, double degrees) {
  if (degrees == 0) return point;
  final double radians = degrees * math.pi / 180;
  final double dx = point.dx - center.dx;
  final double dy = point.dy - center.dy;
  final double cosA = math.cos(radians);
  final double sinA = math.sin(radians);
  return Offset(
    center.dx + dx * cosA - dy * sinA,
    center.dy + dx * sinA + dy * cosA,
  );
}

Offset _pdfPoint(
  Offset pagePoint,
  double canvasHeight, {
  double rotation = 0,
  Offset center = Offset.zero,
}) {
  final Offset rotated = _rotatePoint(pagePoint, center, rotation);
  return Offset(rotated.dx, canvasHeight - rotated.dy);
}

void _drawInkOnPdf(
  PdfGraphics canvas, {
  required Float32List ink,
  required StrokeStyle style,
  required double canvasHeight,
  double rotation = 0,
  Offset center = Offset.zero,
}) {
  final int count = ink.length ~/ kInkStride;
  if (count == 0) return;
  final Color combined = colorFromArgb(style.color, opacity: style.opacity);
  final double opacity = combined.a;
  final PdfColor color = PdfColor.fromInt(combined.toARGB32());
  canvas.saveContext();
  if (count == 1) {
    final Offset pt = _pdfPoint(
      Offset(ink[0], ink[1]),
      canvasHeight,
      rotation: rotation,
      center: center,
    );
    canvas
      ..setGraphicState(PdfGraphicState(fillOpacity: opacity))
      ..setFillColor(color)
      ..drawEllipse(pt.dx, pt.dy, style.width / 2, style.width / 2)
      ..fillPath();
    canvas.restoreContext();
    return;
  }
  canvas
    ..setGraphicState(PdfGraphicState(strokeOpacity: opacity))
    ..setStrokeColor(color)
    ..setLineWidth(math.max(0.2, style.width))
    ..setLineCap(PdfLineCap.round)
    ..setLineJoin(PdfLineJoin.round);
  if (style.pattern == 'dashed') {
    canvas.setLineDashPattern(<num>[
      math.max(6, style.width * 1.8),
      math.max(4, style.width * 1.2),
    ]);
  } else {
    canvas.setLineDashPattern(<num>[]);
  }
  final Offset first = _pdfPoint(
    Offset(ink[0], ink[1]),
    canvasHeight,
    rotation: rotation,
    center: center,
  );
  canvas.moveTo(first.dx, first.dy);
  for (int i = 1; i < count; i++) {
    final int base = i * kInkStride;
    final Offset p = _pdfPoint(
      Offset(ink[base], ink[base + 1]),
      canvasHeight,
      rotation: rotation,
      center: center,
    );
    canvas.lineTo(p.dx, p.dy);
  }
  canvas.strokePath();
  canvas.restoreContext();
}

List<({List<Offset> points, bool closed})> _samplePath(Path path) {
  final List<({List<Offset> points, bool closed})> contours =
      <({List<Offset> points, bool closed})>[];
  for (final PathMetric metric in path.computeMetrics()) {
    if (metric.length <= 0) continue;
    final List<Offset> points = <Offset>[];
    const double step = 1.5;
    for (double d = 0; d < metric.length; d += step) {
      final Tangent? tangent = metric.getTangentForOffset(d);
      if (tangent != null) points.add(tangent.position);
    }
    final Tangent? last = metric.getTangentForOffset(metric.length);
    if (last != null) points.add(last.position);
    if (points.length >= 2) {
      contours.add((points: points, closed: metric.isClosed));
    }
  }
  return contours;
}

void _emitPdfContours(
  PdfGraphics canvas,
  List<({List<Offset> points, bool closed})> contours,
  double canvasHeight, {
  required double rotation,
  required Offset center,
}) {
  for (final ({List<Offset> points, bool closed}) contour in contours) {
    if (contour.points.isEmpty) continue;
    final Offset first = _pdfPoint(
      contour.points.first,
      canvasHeight,
      rotation: rotation,
      center: center,
    );
    canvas.moveTo(first.dx, first.dy);
    for (int i = 1; i < contour.points.length; i++) {
      final Offset p = _pdfPoint(
        contour.points[i],
        canvasHeight,
        rotation: rotation,
        center: center,
      );
      canvas.lineTo(p.dx, p.dy);
    }
    if (contour.closed) canvas.closePath();
  }
}

void _drawShapeOnPdf(
  PdfGraphics canvas, {
  required PageObjectRow row,
  required double canvasHeight,
}) {
  final ShapeStyle style = parseShapeStyle(row.props);
  final Rect rect = Rect.fromLTWH(row.x, row.y, row.width, row.height);
  final Float32List? ink = row.ink == null ? null : inkFromBytes(row.ink!);
  final Path path = buildShapePath(style, rect, ink: ink);
  final List<({List<Offset> points, bool closed})> contours = _samplePath(path);
  if (contours.isEmpty) return;
  final Offset center = Offset(row.x + row.width / 2, row.y + row.height / 2);
  canvas.saveContext();
  final int? fill = style.fillColor;
  if (fill != null) {
    final double alpha = ((fill >> 24) & 0xFF) / 255.0;
    canvas.setGraphicState(
      PdfGraphicState(fillOpacity: (alpha * 0.85).clamp(0.0, 1.0)),
    );
    canvas.setFillColor(PdfColor.fromInt(fill | 0xFF000000));
    _emitPdfContours(
      canvas,
      contours,
      canvasHeight,
      rotation: row.rotation,
      center: center,
    );
    canvas.fillPath();
  }
  final double strokeAlpha = ((style.strokeColor >> 24) & 0xFF) / 255.0;
  canvas
    ..setGraphicState(
      PdfGraphicState(strokeOpacity: strokeAlpha.clamp(0.0, 1.0)),
    )
    ..setStrokeColor(PdfColor.fromInt(style.strokeColor | 0xFF000000))
    ..setLineWidth(math.max(0.2, style.strokeWidth))
    ..setLineCap(PdfLineCap.round)
    ..setLineJoin(PdfLineJoin.round);
  if (style.dash) {
    canvas.setLineDashPattern(<num>[
      math.max(6, style.strokeWidth * 1.8),
      math.max(4, style.strokeWidth * 1.2),
    ]);
  } else {
    canvas.setLineDashPattern(<num>[]);
  }
  _emitPdfContours(
    canvas,
    contours,
    canvasHeight,
    rotation: row.rotation,
    center: center,
  );
  canvas.strokePath();
  canvas.restoreContext();
}
