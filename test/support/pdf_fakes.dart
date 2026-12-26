import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:x_notebook/core/pdf/pdf_engine.dart';
import 'package:x_notebook/core/pdf/pdf_export_mode.dart';
import 'package:x_notebook/core/pdf/pdf_models.dart';
import 'package:x_notebook/core/pdf/pdf_pick_service.dart';
import 'package:x_notebook/core/services/export_service.dart';
import 'package:x_notebook/core/services/pdf_link_service.dart';
import 'package:x_notebook/core/services/share_service.dart';
import 'package:x_notebook/data/models/object_content.dart';
import 'package:x_notebook/features/pdf/pdf_page_rasterizer.dart';

/// Geçerli bir 1×1 saydam PNG.
final Uint8List kTinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

/// Sahte PDF motoru testlerinde kullanılacak asgari PDF baytları.
final Uint8List kFakePdfBytes = Uint8List.fromList(
  utf8.encode('%PDF-1.4\n% test amaçlı sahte pdf\n%%EOF\n'),
);

PdfPageSpec fakePage({
  int index = 0,
  double width = 595.28,
  double height = 841.89,
  String text = '',
}) {
  return PdfPageSpec(
    pageIndex: index,
    width: width,
    height: height,
    text: text,
  );
}

PdfRaster fakeRaster({
  int width = 2,
  int height = 2,
  int rgba = 0xFFEFF2F7,
}) {
  final int r = (rgba >> 16) & 0xFF;
  final int g = (rgba >> 8) & 0xFF;
  final int b = rgba & 0xFF;
  final int a = (rgba >> 24) & 0xFF;
  final Uint8List pixels = Uint8List(width * height * 4);
  for (int i = 0; i < pixels.length; i += 4) {
    pixels[i] = r;
    pixels[i + 1] = g;
    pixels[i + 2] = b;
    pixels[i + 3] = a;
  }
  return PdfRaster(width: width, height: height, rgba: pixels);
}

class FakePdfEngine implements PdfEngine {
  FakePdfEngine({PdfInspection? inspection})
    : inspection =
          inspection ??
          PdfInspection(pages: <PdfPageSpec>[fakePage()]);

  PdfInspection inspection;
  List<PdfLinkInfo> links = const <PdfLinkInfo>[];
  Object? inspectError;
  Object? renderError;
  Object? linkError;
  bool renderReturnsNull = false;
  int inspectCalls = 0;
  int renderCalls = 0;
  int linkCalls = 0;
  final List<String?> inspectSourceNames = <String?>[];
  final List<double> renderScales = <double>[];

  @override
  Future<PdfInspection> inspect(Uint8List bytes, {String? sourceName}) async {
    inspectCalls++;
    inspectSourceNames.add(sourceName);
    if (inspectError != null) throw inspectError!;
    return inspection;
  }

  @override
  Future<PdfRaster?> renderPage(
    Uint8List bytes,
    int pageIndex, {
    double scale = 1.5,
    String? sourceName,
  }) async {
    renderCalls++;
    renderScales.add(scale);
    if (renderError != null) throw renderError!;
    if (renderReturnsNull) return null;
    return fakeRaster();
  }

  @override
  Future<List<PdfLinkInfo>> loadLinks(
    Uint8List bytes,
    int pageIndex, {
    String? sourceName,
  }) async {
    linkCalls++;
    if (linkError != null) throw linkError!;
    return links;
  }
}

class FakePdfPickService implements PdfPickService {
  PickedPdf? next;
  Object? error;
  int calls = 0;

  @override
  Future<PickedPdf?> pickPdf() async {
    calls++;
    if (error != null) throw error!;
    return next;
  }
}

class FakeExportService implements ExportService {
  Uri? result = Uri.parse('content://downloads/export.pdf');
  final List<String> fileNames = <String>[];
  final List<Uint8List> payloads = <Uint8List>[];

  @override
  Future<Uri?> saveToDevice({
    required String fileName,
    required Uint8List bytes,
    String mimeType = 'application/pdf',
  }) async {
    fileNames.add(fileName);
    payloads.add(bytes);
    return result;
  }
}

class FakeShareService implements ShareService {
  final List<String> paths = <String>[];
  final List<String?> texts = <String?>[];

  @override
  Future<void> shareFile({required String path, String? text}) async {
    paths.add(path);
    texts.add(text);
  }
}

class FakePdfLinkService implements PdfLinkService {
  final List<String> opened = <String>[];
  bool result = true;

  @override
  Future<bool> openUrl(String url) async {
    opened.add(url);
    return result;
  }
}

class FakePageRasterizer implements PageRasterizer {
  int backgroundCalls = 0;
  int fullPageCalls = 0;
  int elementCalls = 0;
  final List<PageRasterRequest> requests = <PageRasterRequest>[];
  Uint8List png = kTinyPng;

  @override
  Future<Uint8List> rasterizeBackground(
    PageRasterRequest request, {
    double scale = 2.0,
  }) async {
    backgroundCalls++;
    requests.add(request);
    return png;
  }

  @override
  Future<Uint8List> rasterizeFullPage(
    PageRasterRequest request, {
    double scale = 2.0,
  }) async {
    fullPageCalls++;
    return png;
  }

  @override
  Future<Uint8List> rasterizeElement(
    ElementContent content, {
    Size size = const Size(112, 112),
    double scale = 2.0,
  }) async {
    elementCalls++;
    return png;
  }
}

const List<PdfExportMode> allExportModes = <PdfExportMode>[
  PdfExportMode.flattened,
  PdfExportMode.vector,
];
