import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/app/providers.dart';
import 'package:x_notebook/core/media/image_pick_service.dart';
import 'package:x_notebook/core/pdf/pdf_pick_service.dart';
import 'package:x_notebook/data/models/object_content.dart';

import '../support/app_pump.dart';
import '../support/pdf_fakes.dart';

class _Picker implements ImagePickService {
  bool? camera;
  bool cancel = false;
  @override
  Future<PickedImage?> pickFromGallery() async {
    camera = false;
    return cancel ? null : PickedImage(bytes: kTinyPng, name: 'gallery.png');
  }

  @override
  Future<PickedImage?> captureWithCamera() async {
    camera = true;
    return cancel ? null : PickedImage(bytes: kTinyPng, name: 'camera.png');
  }
}

Future<void> choose(WidgetTester tester, String label) async {
  await tester.tap(find.text('Yeni'), kind: PointerDeviceKind.stylus);
  await pumpUi(tester);
  final item = find.text(label);
  await tester.ensureVisible(item);
  await pumpUi(tester);
  await tester.tap(item);
  await pumpUi(tester, frames: 32);
}

void main() {
  testWidgets('Android back dismisses New and allows reopening', (
    tester,
  ) async {
    final db = newTestDatabase();
    await pumpLibraryApp(tester, db);
    await tester.tap(find.text('Yeni'));
    await pumpUi(tester);
    await tester.binding.handlePopRoute();
    await pumpUi(tester, frames: 16);
    expect(find.text('Yeni ne oluşturulsun?'), findsNothing);
    await choose(tester, 'Not Defteri');
    expect(find.text('Yeni not defteri'), findsOneWidget);
    await disposeLibraryApp(tester, db);
  });

  for (final label in [
    'Not Defteri',
    'Metin belgesi',
    'Beyaz tahta',
    'Hızlı not',
    'Resim',
    'Fotoğraf çek',
    'Klasör',
    'İçe aktar',
  ]) {
    testWidgets('Yeni opens $label', (tester) async {
      final db = newTestDatabase();
      final picker = _Picker();
      final pdf = FakePdfPickService()
        ..next = PickedPdf(bytes: kFakePdfBytes, name: 'sample.pdf');
      await pumpLibraryApp(
        tester,
        db,
        size: const Size(1024, 640),
        overrides: [
          imagePickServiceProvider.overrideWithValue(picker),
          pdfPickServiceProvider.overrideWithValue(pdf),
          pdfEngineProvider.overrideWithValue(FakePdfEngine()),
        ],
      );
      await choose(tester, label);
      expect(find.text('Yeni ne oluşturulsun?'), findsNothing);
      if (label == 'Not Defteri') {
        expect(find.text('Yeni not defteri'), findsOneWidget);
      } else if (label == 'Klasör') {
        expect(find.byKey(const ValueKey('folder-name-input')), findsOneWidget);
      } else {
        final canvas = find.byKey(const ValueKey('ink-canvas'));
        expect(canvas, findsOneWidget);
        final doc = (await db.select(db.documents).get()).single;
        final page = (await db.select(db.pages).get()).single;
        if (label == 'Metin belgesi') {
          expect(doc.type, 'textdoc');
          await tester.tapAt(tester.getTopLeft(canvas) + const Offset(70, 70));
          await pumpUi(tester);
          expect(find.byKey(const ValueKey('text-edit-field')), findsOneWidget);
        } else if (label == 'Beyaz tahta') {
          expect(doc.type, 'whiteboard');
          expect(page.backgroundKind, 'blank');
          expect(page.width, greaterThan(page.height));
        } else if (label == 'İçe aktar') {
          expect(pdf.calls, 1);
          expect(doc.type, 'pdf');
        } else if (label == 'Hızlı not') {
          expect(doc.title, label);
        } else {
          expect(picker.camera, label == 'Fotoğraf çek');
          final obj = (await db.select(db.pageObjects).get()).single;
          expect(obj.kind, 'image');
          expect(obj.pageId, page.id);
          expect(
            ImageContent.fromProps(obj.props).source,
            picker.camera! ? 'camera' : 'gallery',
          );
        }
      }
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    });
  }
  testWidgets('Cancelled picker leaves the library untouched', (tester) async {
    final db = newTestDatabase();
    final picker = _Picker()..cancel = true;
    await pumpLibraryApp(
      tester,
      db,
      size: const Size(390, 690),
      overrides: [imagePickServiceProvider.overrideWithValue(picker)],
    );
    await choose(tester, 'Fotoğraf çek');
    expect(picker.camera, true);
    expect(await db.select(db.documents).get(), isEmpty);
    expect(find.text('Yeni'), findsOneWidget);
    await disposeLibraryApp(tester, db);
  });
}
