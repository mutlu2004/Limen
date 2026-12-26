import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:x_notebook/app/providers.dart';
import 'package:x_notebook/core/ink/ink_codec.dart';
import 'package:x_notebook/core/media/image_pick_service.dart';
import 'package:x_notebook/core/media/media_paths.dart';
import 'package:x_notebook/core/services/share_service.dart';
import 'package:x_notebook/data/database/app_database.dart';
import 'package:x_notebook/data/models/element_catalog.dart';
import 'package:x_notebook/data/models/library_models.dart';
import 'package:x_notebook/data/models/object_content.dart';
import 'package:x_notebook/data/models/page_geometry.dart';
import 'package:x_notebook/data/repositories/document_repository.dart';
import 'package:x_notebook/data/repositories/settings_repository.dart';

import '../support/app_pump.dart';

final Uint8List kTinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

class FakeImagePickService implements ImagePickService {
  PickedImage? gallery;
  PickedImage? camera;
  int galleryCalls = 0;
  int cameraCalls = 0;
  Object? error;

  @override
  Future<PickedImage?> pickFromGallery() async {
    galleryCalls++;
    if (error != null) throw error!;
    return gallery;
  }

  @override
  Future<PickedImage?> captureWithCamera() async {
    cameraCalls++;
    if (error != null) throw error!;
    return camera;
  }
}

class FakeShareService implements ShareService {
  final List<String> paths = <String>[];

  @override
  Future<void> shareFile({required String path, String? text}) async {
    paths.add(path);
  }
}

Future<void> waitFor(
  WidgetTester tester,
  Finder finder, {
  String reason = 'öğe gelmedi',
}) async {
  await pumpUntil(
    tester,
    () async => finder.evaluate().isNotEmpty,
    reason: reason,
  );
  await tester.pump(const Duration(milliseconds: 250));
  await pumpUi(tester, frames: 4);
}

Future<void> waitUntil(
  WidgetTester tester,
  Future<bool> Function() condition, {
  String reason = 'koşul sağlanmadı',
}) async {
  await pumpUntil(tester, condition, reason: reason);
  await pumpUi(tester, frames: 4);
}

Future<void> openEditor(WidgetTester tester, String docId) async {
  await tester.tap(find.byKey(ValueKey<String>('doc-card-$docId')));
  await waitFor(
    tester,
    find.byKey(const ValueKey<String>('ink-canvas')),
    reason: 'editör açılmadı',
  );
}

Future<PageRow> seedNotebook(AppDatabase db, String title) async {
  final DocumentRepository docs = DocumentRepository(
    db,
    clock: () => testNowMs,
  );
  await docs.createNotebook(CreateNotebookInput(title: title));
  return (await db.select(db.pages).get()).single;
}

const Size a4 = Size(kA4WidthPt, kA4HeightPt);

Rect canvasRect(WidgetTester tester) =>
    tester.getRect(find.byKey(const ValueKey<String>('ink-canvas')));

Offset logicalToScreen(Rect rect, Offset logical) {
  return Offset(
    rect.left + logical.dx / a4.width * rect.width,
    rect.top + logical.dy / a4.height * rect.height,
  );
}

Future<void> tapCanvasTouch(WidgetTester tester, Offset logical) async {
  final Rect rect = canvasRect(tester);
  await tester.tapAt(logicalToScreen(rect, logical));
  await pumpUi(tester);
}

Future<void> drawLogicalPath(
  WidgetTester tester,
  List<Offset> logicalPoints, {
  int stepsPerSegment = 4,
}) async {
  final Rect rect = canvasRect(tester);
  final List<Offset> screen = logicalPoints
      .map((Offset p) => logicalToScreen(rect, p))
      .toList();
  final TestGesture gesture = await tester.startGesture(
    screen.first,
    kind: PointerDeviceKind.stylus,
  );
  for (int i = 1; i < screen.length; i++) {
    for (int s = 1; s <= stepsPerSegment; s++) {
      await gesture.moveTo(
        Offset.lerp(screen[i - 1], screen[i], s / stepsPerSegment)!,
      );
      await tester.pump(const Duration(milliseconds: 16));
    }
  }
  await gesture.up();
  await pumpUi(tester);
}

Future<void> tapLogical(WidgetTester tester, Offset logical) async {
  final Rect rect = canvasRect(tester);
  final TestGesture gesture = await tester.startGesture(
    logicalToScreen(rect, logical),
    kind: PointerDeviceKind.stylus,
    pointer: 77,
  );
  await tester.pump(const Duration(milliseconds: 16));
  await gesture.up();
  await pumpUi(tester);
}

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  testWidgets(
    'S10 metin aracı: yerleştir, yaz, kaydet, biçimlendir (kalın/hizalama/vurgu/renk/sabitle), yeniden düzenle',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      final PageRow page = await seedNotebook(db, 'M4 Metin');
      await pumpLibraryApp(tester, db);
      await openEditor(tester, page.documentId);

      await waitFor(tester, find.byTooltip('Metin'));
      await tester.tap(find.byTooltip('Metin'));
      await pumpUi(tester);
      expect(
        find.byKey(const ValueKey<String>('text-palette')),
        findsOneWidget,
      );

      addTearDown(tester.view.resetViewInsets);
      tester.view.viewInsets = const FakeViewPadding(bottom: 380);
      await pumpUi(tester);
      expect(
        tester.getSize(find.byKey(const ValueKey('text-palette'))).height,
        lessThan(64),
      );
      tester.view.resetViewInsets();
      await pumpUi(tester);
      // Parmak dokunuşuyla boş metin kutusu ekle → yerinde düzenleme açılır.
      await tapCanvasTouch(tester, const Offset(80, 120));
      await waitFor(
        tester,
        find.byKey(const ValueKey<String>('text-edit-field')),
        reason: 'metin düzenleme alanı açılmadı',
      );
      await waitUntil(tester, () async {
        final List<PageObjectRow> rows = await db.select(db.pageObjects).get();
        return rows.length == 1 &&
            rows.single.kind == 'text' &&
            (rows.single.x - 80).abs() < 0.01 &&
            (rows.single.y - 120).abs() < 0.01;
      }, reason: 'metin kutusu eklenmedi');
      final String textId = (await db.select(db.pageObjects).get()).single.id;

      await tester.enterText(
        find.byKey(const ValueKey<String>('text-edit-field')),
        'Merhaba sınıf',
      );
      await pumpUi(tester);
      await tester.tap(find.byKey(const ValueKey<String>('text-edit-done')));
      await pumpUi(tester);
      await waitUntil(tester, () async {
        final PageObjectRow row =
            (await db.select(db.pageObjects).get()).single;
        return TextBoxContent.fromProps(row.props).text == 'Merhaba sınıf';
      }, reason: 'metin kaydedilmedi');
      expect(
        find.byKey(const ValueKey<String>('text-edit-field')),
        findsNothing,
      );
      // Araç lasso'ya döndü; metin paleti kapandı.
      expect(find.byKey(const ValueKey<String>('text-palette')), findsNothing);
      final List<dynamic> searchRows = await db
          .customSelect(
            "SELECT content FROM page_search WHERE source = 'typed'",
          )
          .get();
      expect(searchRows.length, 1);
      expect(
        (searchRows.single as dynamic).read<String>('content'),
        'Merhaba sınıf',
      );

      // Lasso ile metne dokun → seçilir, nesne menüsü ve metin paleti açılır.
      await tapLogical(tester, const Offset(100, 135));
      await waitFor(
        tester,
        find.byKey(const ValueKey<String>('object-menu')),
        reason: 'metin seçilemedi',
      );
      expect(
        find.byKey(const ValueKey<String>('object-action-edit-text')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('text-palette')),
        findsOneWidget,
      );

      Future<void> styleTap(String key) async {
        final Finder button = find.byKey(ValueKey<String>(key));
        await tester.ensureVisible(button);
        await pumpUi(tester);
        await tester.tap(button);
        await pumpUi(tester, frames: 6);
      }

      await styleTap('text-toggle-bold');
      await waitUntil(
        tester,
        () async => TextBoxContent.fromProps(
          (await db.select(db.pageObjects).get()).single.props,
        ).bold,
        reason: 'kalın uygulanmadı',
      );
      await styleTap('text-align-center');
      await waitUntil(
        tester,
        () async =>
            TextBoxContent.fromProps(
              (await db.select(db.pageObjects).get()).single.props,
            ).align ==
            'center',
        reason: 'hizalama uygulanmadı',
      );
      await styleTap('text-highlight-yellow');
      await waitUntil(
        tester,
        () async =>
            TextBoxContent.fromProps(
              (await db.select(db.pageObjects).get()).single.props,
            ).highlightColor ==
            0xFFFFE45C,
        reason: 'vurgu uygulanmadı',
      );
      await styleTap('text-color-Kırmızı');
      await waitUntil(
        tester,
        () async =>
            TextBoxContent.fromProps(
              (await db.select(db.pageObjects).get()).single.props,
            ).color ==
            0xFFB3261E,
        reason: 'renk uygulanmadı',
      );
      await styleTap('text-toggle-pinned');
      await waitUntil(
        tester,
        () async => TextBoxContent.fromProps(
          (await db.select(db.pageObjects).get()).single.props,
        ).pinned,
        reason: 'sabitleme uygulanmadı',
      );
      final TextBoxContent styled = TextBoxContent.fromProps(
        (await db.select(db.pageObjects).get()).single.props,
      );
      expect(styled.text, 'Merhaba sınıf');
      expect(styled.bold, isTrue);
      expect(styled.align, 'center');
      expect(styled.highlightColor, 0xFFFFE45C);
      expect(styled.color, 0xFFB3261E);
      expect(styled.pinned, isTrue);

      // Sürükleyerek taşıma: seçili metin kutusu kalemle sürüklenince kayar.
      final Rect pageRect = canvasRect(tester);
      final TestGesture drag = await tester.startGesture(
        logicalToScreen(pageRect, const Offset(100, 135)),
        kind: PointerDeviceKind.stylus,
        pointer: 91,
      );
      await tester.pump(const Duration(milliseconds: 16));
      await drag.moveTo(logicalToScreen(pageRect, const Offset(130, 155)));
      await tester.pump(const Duration(milliseconds: 16));
      await drag.up();
      await pumpUi(tester, frames: 6);
      await waitUntil(tester, () async {
        final PageObjectRow row =
            (await db.select(db.pageObjects).get()).single;
        return (row.x - 110).abs() < 0.5 && (row.y - 140).abs() < 0.5;
      }, reason: 'metin sürüklenerek taşınmadı');
      await tester.tap(find.byTooltip('Geri al'));
      await waitUntil(tester, () async {
        final PageObjectRow row =
            (await db.select(db.pageObjects).get()).single;
        return (row.x - 80).abs() < 0.01 && (row.y - 120).abs() < 0.01;
      }, reason: 'taşıma geri alınmadı');
      await pumpUi(tester, frames: 4);

      // Nesne menüsü "Metni düzenle" → mevcut metinle düzenleme açılır.
      await tester.tap(
        find.byKey(const ValueKey<String>('object-action-edit-text')),
      );
      await pumpUi(tester);
      await waitFor(
        tester,
        find.byKey(const ValueKey<String>('text-edit-field')),
        reason: 'yeniden düzenleme açılmadı',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('text-edit-field')),
        'Güncel metin',
      );
      await pumpUi(tester);
      await tester.tap(find.byKey(const ValueKey<String>('text-edit-done')));
      await pumpUi(tester);
      await waitUntil(tester, () async {
        final PageObjectRow row =
            (await db.select(db.pageObjects).get()).single;
        return row.id == textId &&
            TextBoxContent.fromProps(row.props).text == 'Güncel metin';
      }, reason: 'metin güncellenmedi');
      final List<dynamic> searchAfter = await db
          .customSelect(
            "SELECT content FROM page_search WHERE source = 'typed'",
          )
          .get();
      expect(
        (searchAfter.single as dynamic).read<String>('content'),
        'Güncel metin',
      );
      expect(find.byKey(const ValueKey<String>('text-palette')), findsNothing);
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );

  testWidgets(
    'S27 yapışkan not: 9 renkli sağ palet + genişletme, yerleştir, yaz, içine çiz, ölçekle/geri al',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      final PageRow page = await seedNotebook(db, 'M4 Yapışkan');
      await pumpLibraryApp(tester, db);
      await openEditor(tester, page.documentId);

      await tester.tap(find.byTooltip('Yapışkan notlar'));
      await pumpUi(tester);
      await waitFor(
        tester,
        find.byKey(const ValueKey<String>('sticky-palette')),
      );
      for (final StickyColorOption option in kStickyColorOptions) {
        expect(
          find.byKey(ValueKey<String>('sticky-color-${option.key}')),
          findsOneWidget,
        );
      }
      expect(kStickyColorOptions.length, 9);

      await tester.tap(
        find.byKey(const ValueKey<String>('sticky-palette-expand')),
      );
      await pumpUi(tester);
      expect(find.text('Pembe'), findsOneWidget);
      expect(find.text('Turkuaz'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('sticky-color-teal')));
      await pumpUi(tester);
      await waitUntil(
        tester,
        () async => (await SettingsRepository(
          db,
        ).get()).toolStyles.contains('"sticky":{"color":"teal"}'),
        reason: 'yapışkan rengi kaydedilmedi',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('sticky-palette-expand')),
      );
      await pumpUi(tester);

      await tapCanvasTouch(tester, const Offset(100, 120));
      await waitFor(
        tester,
        find.byKey(const ValueKey<String>('text-edit-field')),
        reason: 'yapışkan not düzenlemesi açılmadı',
      );
      await waitUntil(tester, () async {
        final List<PageObjectRow> rows = await db.select(db.pageObjects).get();
        return rows.length == 1 && rows.single.kind == 'sticky';
      }, reason: 'yapışkan not eklenmedi');
      final PageObjectRow noteRow =
          (await db.select(db.pageObjects).get()).single;
      expect(noteRow.x, closeTo(100, 0.01));
      expect(noteRow.y, closeTo(120, 0.01));
      expect(noteRow.width, 168);
      expect(StickyNoteContent.fromProps(noteRow.props).colorKey, 'teal');
      await enterStickyText(tester, 'Alışveriş listesi');
      await waitUntil(
        tester,
        () async =>
            StickyNoteContent.fromProps(
              (await db.select(db.pageObjects).get()).single.props,
            ).text ==
            'Alışveriş listesi',
        reason: 'yapışkan metin kaydedilmedi',
      );
      expect(
        find.byKey(const ValueKey<String>('sticky-palette')),
        findsNothing,
      );
      final List<dynamic> searchRows = await db
          .customSelect(
            "SELECT content FROM page_search WHERE source = 'typed'",
          )
          .get();
      expect(
        (searchRows.single as dynamic).read<String>('content'),
        'Alışveriş listesi',
      );

      // Kalemle notun içine çiz → parent_id = not, mürekkep nota göre göreli.
      await tester.tap(find.byTooltip('Kalem'));
      await pumpUi(tester);
      await drawLogicalPath(tester, const <Offset>[
        Offset(130, 160),
        Offset(155, 160),
        Offset(180, 180),
      ]);
      await waitUntil(
        tester,
        () async => (await db.select(db.pageObjects).get()).length == 2,
        reason: 'not içine çizgi eklenmedi',
      );
      final List<PageObjectRow> withChild = await db
          .select(db.pageObjects)
          .get();
      final PageObjectRow parent = withChild.firstWhere(
        (PageObjectRow r) => r.id == noteRow.id,
      );
      final PageObjectRow child = withChild.firstWhere(
        (PageObjectRow r) => r.id != noteRow.id,
      );
      expect(child.kind, 'stroke');
      expect(child.parentId, noteRow.id);
      expect(parent.parentId, isNull);
      expect(child.x, closeTo(30, 1.2));
      expect(child.y, closeTo(40, 1.2));
      final InkPoint firstPoint = decodeInkPoints(inkFromBytes(child.ink!))
          .first;
      expect(firstPoint.x, closeTo(30, 1.2));
      expect(firstPoint.y, closeTo(40, 1.2));

      // Lasso'da Yapışkan Notlar filtresi açıkken nota dokun → seçilir.
      await tester.tap(find.byTooltip('Lasso seçenekleri'));
      await pumpUi(tester);
      await waitFor(
        tester,
        find.byKey(const ValueKey<String>('lasso-options')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('lasso-filter-sticky_notes')),
      );
      await pumpUi(tester);
      // Seçenekler popover'ı ESC ile kapanır; Lasso aracı zaten etkin.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await pumpUi(tester);
      // Lasso aracına geç.
      await tester.tap(find.byTooltip('Lasso seçenekleri'));
      await pumpUi(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await pumpUi(tester);

      await tapLogical(tester, const Offset(230, 230));
      await waitFor(
        tester,
        find.byKey(const ValueKey<String>('object-menu')),
        reason: 'yapışkan not seçilemedi',
      );
      expect(find.text('1 nesne'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('object-action-edit-text')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('object-action-enlarge')),
      );
      await waitUntil(tester, () async {
        final PageObjectRow sticky = (await db.select(db.pageObjects).get())
            .firstWhere((PageObjectRow r) => r.id == noteRow.id);
        return sticky.width > 180;
      }, reason: 'yapışkan not büyütülmedi');
      final List<PageObjectRow> enlarged = await db
          .select(db.pageObjects)
          .get();
      final PageObjectRow scaledNote = enlarged.firstWhere(
        (PageObjectRow r) => r.id == noteRow.id,
      );
      final PageObjectRow scaledChild = enlarged.firstWhere(
        (PageObjectRow r) => r.parentId == noteRow.id,
      );
      expect(scaledNote.width, closeTo(168 * 1.12, 0.1));
      expect(scaledChild.parentId, noteRow.id);
      expect(scaledChild.x, closeTo(30 * 1.12, 1.5));

      await tester.tap(find.byTooltip('Geri al'));
      await waitUntil(tester, () async {
        final PageObjectRow sticky = (await db.select(db.pageObjects).get())
            .firstWhere((PageObjectRow r) => r.id == noteRow.id);
        return (sticky.width - 168).abs() < 0.05;
      }, reason: 'büyütme geri alınmadı');
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );

  testWidgets(
    'S27 resim menüsü: Resim ekle / Fotoğraf çek, kırp, paylaş; S23 Resim satırı yeni sayfa açar',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      final PageRow page = await seedNotebook(db, 'M4 Resim');
      final Directory temp = Directory.systemTemp.createTempSync(
        'xnotebook_m4_w_',
      );
      final Directory mediaRoot = Directory(p.join(temp.path, 'media'));
      final FakeImagePickService picker = FakeImagePickService()
        ..gallery = PickedImage(
          bytes: kTinyPng,
          name: 'kucuk.png',
          mimeType: 'image/png',
        )
        ..camera = PickedImage(
          bytes: kTinyPng,
          name: 'kare.png',
          mimeType: 'image/png',
        );
      final FakeShareService share = FakeShareService();
      addTearDown(() {
        if (temp.existsSync()) temp.deleteSync(recursive: true);
      });

      await pumpLibraryApp(
        tester,
        db,
        overrides: <Override>[
          mediaRootProvider.overrideWithValue(mediaRoot),
          imagePickServiceProvider.overrideWithValue(picker),
          shareServiceProvider.overrideWithValue(share),
        ],
      );
      await openEditor(tester, page.documentId);
      await waitFor(tester, find.byTooltip('Resim seçenekleri'));

      await tester.tap(find.byTooltip('Resim seçenekleri'));
      await pumpUi(tester);
      await waitFor(
        tester,
        find.byKey(const ValueKey<String>('image-insert-gallery')),
      );
      expect(find.text('Resim ekle'), findsOneWidget);
      expect(find.text('Fotoğraf çek'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey<String>('image-insert-gallery')),
      );
      await pumpUi(tester);
      await waitUntil(tester, () async {
        final List<PageObjectRow> rows = await db.select(db.pageObjects).get();
        return rows.length == 1 && rows.single.kind == 'image';
      }, reason: 'resim eklenmedi');
      expect(picker.galleryCalls, 1);
      expect(picker.cameraCalls, 0);
      final MediaFileRow media = (await db.select(db.mediaFiles).get()).single;
      expect(media.kind, 'image');
      final File stored = resolveMediaFile(mediaRoot, media.storagePath);
      expect(stored.existsSync(), isTrue);
      expect(stored.readAsBytesSync(), kTinyPng);

      // Resim seçili geldi; nesne menüsünde Kırp ve Paylaş var.
      await waitFor(
        tester,
        find.byKey(const ValueKey<String>('object-action-crop')),
      );
      expect(
        find.byKey(const ValueKey<String>('object-action-share')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('object-action-crop')),
      );
      await pumpUi(tester);
      await waitFor(tester, find.text('Resmi kırp'));
      for (final String key in <String>['left', 'right', 'top', 'bottom']) {
        expect(
          find.byKey(ValueKey<String>('crop-slider-$key')),
          findsOneWidget,
        );
      }
      await tester.drag(
        find.byKey(const ValueKey<String>('crop-slider-right')),
        const Offset(-60, 0),
      );
      await pumpUi(tester);
      await tester.tap(find.byKey(const ValueKey<String>('crop-apply')));
      await pumpUi(tester);
      await waitUntil(tester, () async {
        final PageObjectRow row =
            (await db.select(db.pageObjects).get()).single;
        return ImageContent.fromProps(row.props).crop.width < 0.99;
      }, reason: 'kırpma uygulanmadı');
      final ImageContent cropped = ImageContent.fromProps(
        (await db.select(db.pageObjects).get()).single.props,
      );
      expect(cropped.crop.x, 0);
      expect(cropped.crop.y, 0);
      expect(cropped.crop.width, lessThan(0.99));
      expect(cropped.crop.height, 1);

      // Paylaş → sistem paylaşım servisine dosya yolu gider.
      await waitFor(
        tester,
        find.byKey(const ValueKey<String>('object-action-share')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('object-action-share')),
      );
      await waitUntil(
        tester,
        () async => share.paths.length == 1,
        reason: 'paylaşım çağrılmadı',
      );
      expect(File(share.paths.single).existsSync(), isTrue);
      expect(File(share.paths.single).readAsBytesSync(), kTinyPng);

      // Fotoğraf çek → ikinci resim nesnesi (aynı içerik medyada tekilleşir).
      await tester.tap(find.byTooltip('Resim seçenekleri'));
      await pumpUi(tester);
      await waitFor(
        tester,
        find.byKey(const ValueKey<String>('image-insert-camera')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('image-insert-camera')),
      );
      await pumpUi(tester);
      await waitUntil(
        tester,
        () async =>
            (await db.select(db.pageObjects).get())
                .where((PageObjectRow r) => r.kind == 'image')
                .length ==
            2,
        reason: 'kamera resmi eklenmedi',
      );
      expect(picker.cameraCalls, 1);
      expect((await db.select(db.mediaFiles).get()).length, 1);
      final List<PageObjectRow> twoImages = await db
          .select(db.pageObjects)
          .get();
      expect(
        twoImages.every(
          (PageObjectRow r) =>
              ImageContent.fromProps(r.props).source == 'camera' ||
              ImageContent.fromProps(r.props).source == 'gallery',
        ),
        isTrue,
      );

      // S23 "Resim" satırı: yeni sayfa + sayfaya sığdırılmış resim.
      await tester.tap(find.byTooltip('Sayfa ekle'));
      await pumpUi(tester);
      await waitFor(tester, find.text('Resim'));
      await tester.tap(find.text('Resim'));
      await pumpUi(tester);
      await waitUntil(
        tester,
        () async => (await db.select(db.pages).get()).length == 2,
        reason: 'resim sayfası eklenmedi',
      );
      expect(picker.galleryCalls, 2);
      final List<PageRow> pages = await db.select(db.pages).get();
      final PageRow second = pages.firstWhere((PageRow r) => r.id != page.id);
      final List<PageObjectRow> secondPageObjects = await db
          .select(db.pageObjects)
          .get()
          .then(
            (List<PageObjectRow> rows) =>
                rows.where((PageObjectRow r) => r.pageId == second.id).toList(),
          );
      expect(secondPageObjects.length, 1);
      expect(secondPageObjects.single.kind, 'image');
      expect(secondPageObjects.single.width, lessThanOrEqualTo(second.width));
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );

  testWidgets(
    'S27 çıkartma/GIF seçici: sekmeler, 5 kategori, paket başlığı, 3 sütun; seçince eklenir',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      final PageRow page = await seedNotebook(db, 'M4 Çıkartma');
      await pumpLibraryApp(tester, db);
      await openEditor(tester, page.documentId);

      await tester.tap(find.byTooltip('Çıkartmalar'));
      await pumpUi(tester);
      await waitFor(
        tester,
        find.byKey(const ValueKey<String>('element-picker')),
      );
      expect(find.text('Çıkartmalar'), findsWidgets);
      expect(find.text('GIF\'ler'), findsOneWidget);
      for (final ElementCategory category in kElementCategories) {
        expect(
          find.byKey(ValueKey<String>('element-category-${category.key}')),
          findsOneWidget,
        );
      }
      expect(kElementCategories.length, 5);
      expect(find.text('Kâğıt Dostları'), findsOneWidget);
      expect(find.text('Kendi paketimiz'), findsWidgets);
      expect(
        find.byKey(const ValueKey<String>('element-tile-gulen-yuz')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('element-category-simgeler')),
      );
      await pumpUi(tester);
      expect(
        find.byKey(const ValueKey<String>('element-tile-kalp')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('element-tile-gulen-yuz')),
        findsNothing,
      );
      await tester.tap(find.byKey(const ValueKey<String>('element-tile-kalp')));
      await pumpUi(tester);
      await waitUntil(tester, () async {
        final List<PageObjectRow> rows = await db.select(db.pageObjects).get();
        return rows.length == 1 && rows.single.kind == 'element';
      }, reason: 'çıkartma eklenmedi');
      final PageObjectRow sticker =
          (await db.select(db.pageObjects).get()).single;
      final ElementContent stickerContent = ElementContent.fromProps(
        sticker.props,
      )!;
      expect(stickerContent.packKey, 'kagit-dostlari');
      expect(stickerContent.elementKey, 'kalp');
      expect(stickerContent.isGif, isFalse);
      expect(sticker.width, 112);
      expect(find.byKey(const ValueKey<String>('object-menu')), findsOneWidget);
      // Lasso'da boş alana dokunmak seçimi bırakır (menü kapanır).
      await tapLogical(tester, const Offset(40, 300));
      await pumpUi(tester);
      expect(find.byKey(const ValueKey<String>('object-menu')), findsNothing);

      await tester.tap(find.byTooltip('Çıkartmalar'));
      await pumpUi(tester);
      await waitFor(
        tester,
        find.byKey(const ValueKey<String>('element-picker')),
      );
      await tester.tap(find.text('GIF\'ler'));
      await pumpUi(tester);
      expect(find.text('Hareketli Dostlar'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('element-tile-nabiz-kalp')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('element-category-doga')),
      );
      await pumpUi(tester);
      expect(
        find.byKey(const ValueKey<String>('element-tile-yagmur-bulut')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('element-tile-yagmur-bulut')),
      );
      await pumpUi(tester);
      await waitUntil(
        tester,
        () async => (await db.select(db.pageObjects).get()).length == 2,
        reason: 'GIF eklenmedi',
      );
      final PageObjectRow gifRow = (await db.select(db.pageObjects).get())
          .firstWhere(
            (PageObjectRow r) => r.kind == 'element' && r.id != sticker.id,
          );
      final ElementContent gifContent = ElementContent.fromProps(gifRow.props)!;
      expect(gifContent.packKey, 'hareketli-dostlar');
      expect(gifContent.elementKey, 'yagmur-bulut');
      expect(gifContent.isGif, isTrue);
      // GIF animasyonu birkaç kare boyunca hatasız çalışır.
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );

  testWidgets(
    '390 px dar düzen: taşma menüsünden metin/yapışkan/çıkartma/resim; paletler ve seçici taşmaz',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      final PageRow page = await seedNotebook(db, 'M4 Dar');
      final Directory temp = Directory.systemTemp.createTempSync(
        'xnotebook_m4_n_',
      );
      final Directory mediaRoot = Directory(p.join(temp.path, 'media'));
      final FakeImagePickService picker = FakeImagePickService()
        ..gallery = PickedImage(bytes: kTinyPng, name: 'dar.png');
      addTearDown(() {
        if (temp.existsSync()) temp.deleteSync(recursive: true);
      });
      await pumpLibraryApp(
        tester,
        db,
        size: const Size(390, 844),
        overrides: <Override>[
          mediaRootProvider.overrideWithValue(mediaRoot),
          imagePickServiceProvider.overrideWithValue(picker),
        ],
      );
      await openEditor(tester, page.documentId);

      expect(find.byTooltip('Diğer araçlar'), findsOneWidget);
      await tester.tap(find.byTooltip('Diğer araçlar'));
      await pumpUi(tester);
      for (final String key in <String>[
        'text',
        'elements',
        'image',
        'sticky',
      ]) {
        expect(
          find.byKey(ValueKey<String>('toolbar-overflow-$key')),
          findsOneWidget,
        );
      }
      await tester.tap(
        find.byKey(const ValueKey<String>('toolbar-overflow-text')),
      );
      await pumpUi(tester);
      await waitFor(tester, find.byKey(const ValueKey<String>('text-palette')));
      await tapCanvasTouch(tester, const Offset(60, 100));
      await waitFor(
        tester,
        find.byKey(const ValueKey<String>('text-edit-field')),
        reason: 'dar düzende metin açılmadı',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('text-edit-field')),
        'Dar metin',
      );
      await pumpUi(tester);
      await tester.tap(find.byKey(const ValueKey<String>('text-edit-done')));
      await pumpUi(tester);
      await waitUntil(
        tester,
        () async => (await db.select(db.pageObjects).get()).any(
          (PageObjectRow r) =>
              r.kind == 'text' &&
              TextBoxContent.fromProps(r.props).text == 'Dar metin',
        ),
        reason: 'dar düzende metin kaydedilmedi',
      );
      expect(tester.takeException(), isNull);

      await tester.tap(find.byTooltip('Diğer araçlar'));
      await pumpUi(tester);
      await tester.tap(
        find.byKey(const ValueKey<String>('toolbar-overflow-sticky')),
      );
      await pumpUi(tester);
      await waitFor(
        tester,
        find.byKey(const ValueKey<String>('sticky-palette')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('sticky-palette-expand')),
      );
      await pumpUi(tester);
      expect(find.text('Pembe'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tapCanvasTouch(tester, const Offset(60, 240));
      await waitFor(
        tester,
        find.byKey(const ValueKey<String>('text-edit-field')),
        reason: 'dar düzende yapışkan not açılmadı',
      );
      await enterStickyText(tester, 'Dar not');
      await waitUntil(
        tester,
        () async => (await db.select(db.pageObjects).get()).any(
          (PageObjectRow r) =>
              r.kind == 'sticky' &&
              StickyNoteContent.fromProps(r.props).text == 'Dar not',
        ),
        reason: 'dar düzende yapışkan not kaydedilmedi',
      );
      expect(tester.takeException(), isNull);

      await tester.tap(find.byTooltip('Diğer araçlar'));
      await pumpUi(tester);
      await tester.tap(
        find.byKey(const ValueKey<String>('toolbar-overflow-elements')),
      );
      await pumpUi(tester);
      await waitFor(
        tester,
        find.byKey(const ValueKey<String>('element-picker')),
      );
      expect(tester.takeException(), isNull);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await pumpUi(tester);

      await tester.tap(find.byTooltip('Diğer araçlar'));
      await pumpUi(tester);
      await tester.tap(
        find.byKey(const ValueKey<String>('toolbar-overflow-image')),
      );
      await pumpUi(tester);
      await waitFor(
        tester,
        find.byKey(const ValueKey<String>('image-insert-gallery')),
      );
      expect(tester.takeException(), isNull);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await pumpUi(tester);
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );
}

Future<void> enterStickyText(WidgetTester tester, String text) async {
  await tester.enterText(
    find.byKey(const ValueKey<String>('text-edit-field')),
    text,
  );
  await pumpUi(tester);
  await tester.tap(find.byKey(const ValueKey<String>('text-edit-done')));
  await pumpUi(tester);
}
