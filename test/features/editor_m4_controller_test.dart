import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show Offset, Rect, Size;

import 'package:drift/drift.dart' show QueryRow;
import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/core/ink/ink_codec.dart';
import 'package:x_notebook/data/database/app_database.dart';
import 'package:x_notebook/data/models/editor_preferences.dart';
import 'package:x_notebook/data/models/element_catalog.dart';
import 'package:x_notebook/data/models/library_models.dart';
import 'package:x_notebook/data/models/object_content.dart';
import 'package:x_notebook/data/repositories/document_repository.dart';
import 'package:x_notebook/data/repositories/media_repository.dart';
import 'package:x_notebook/data/repositories/object_repository.dart';
import 'package:x_notebook/data/repositories/settings_repository.dart';
import 'package:x_notebook/features/editor/editor_controller.dart';
import 'package:x_notebook/features/editor/editor_state.dart';

import '../support/test_database.dart';

final Uint8List kTinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

Future<void> waitFor(
  bool Function() condition, {
  Duration timeout = const Duration(seconds: 3),
  String reason = 'koşul sağlanmadı',
}) async {
  final Stopwatch watch = Stopwatch()..start();
  while (!condition()) {
    if (watch.elapsed > timeout) fail('Zaman aşımı: $reason');
    await Future<void>.delayed(const Duration(milliseconds: 4));
  }
}

Future<void> waitForAsync(
  Future<bool> Function() condition, {
  Duration timeout = const Duration(seconds: 4),
  String reason = 'koşul sağlanmadı',
}) async {
  final Stopwatch watch = Stopwatch()..start();
  while (!await condition()) {
    if (watch.elapsed > timeout) fail('Zaman aşımı: $reason');
    await Future<void>.delayed(const Duration(milliseconds: 6));
  }
}

Float32List horizontalInk(
  double x,
  double y, {
  double length = 40,
  int points = 5,
}) {
  return encodeInkPoints(<InkPoint>[
    for (int i = 0; i < points; i++)
      InkPoint(
        x: x + length * i / (points - 1),
        y: y,
        pressure: 0.8,
        tMs: i * 16.0,
      ),
  ]);
}

void main() {
  late AppDatabase db;
  late DocumentRepository docs;
  late ObjectRepository objects;
  late SettingsRepository settings;
  late int fakeNow;

  int tick() {
    fakeNow += 10;
    return fakeNow;
  }

  setUp(() {
    fakeNow = DateTime.utc(2026, 12, 25, 9).millisecondsSinceEpoch;
    db = createMemoryDatabase();
    docs = DocumentRepository(db, clock: tick);
    objects = ObjectRepository(db, clock: tick);
    settings = SettingsRepository(db, clock: tick);
  });

  tearDown(() async {
    await db.close();
  });

  Future<PageRow> newPage(String title) async {
    await docs.createNotebook(CreateNotebookInput(title: title));
    return (await db.select(db.pages).get()).single;
  }

  Future<EditorController> makeController(String pageId) async {
    final EditorController controller = EditorController(
      objectRepo: objects,
      pageId: pageId,
      clock: tick,
      settingsRepo: settings,
    );
    await waitFor(
      () => !controller.state.isLoading,
      reason: 'editör yüklenmedi',
    );
    return controller;
  }

  Future<List<String>> typedSearch() async {
    final List<QueryRow> rows = await db
        .customSelect(
          "SELECT content FROM page_search WHERE source = 'typed' ORDER BY rowid",
        )
        .get();
    return rows.map((QueryRow r) => r.read<String>('content')).toList();
  }

  test('metin ve yapışkan paleti tercihleri tool_styles içinde kalıcıdır', () async {
    final PageRow page = await newPage('M4 Stiller');
    final EditorController c1 = await makeController(page.id);
    addTearDown(c1.dispose);

    expect(c1.state.stickyColorKey, kDefaultStickyColorKey);
    expect(c1.state.textSize, kDefaultTextSize);
    expect(c1.state.textBold, isFalse);
    expect(c1.state.textHighlightColor, isNull);

    c1.setStickyColor('gecersiz');
    expect(c1.state.stickyColorKey, kDefaultStickyColorKey);
    c1.setStickyColor('teal');
    c1.setTextSize(26);
    c1.setTextColor(0xFFB3261E);
    c1.setTextBold(true);
    c1.setTextItalic(true);
    c1.setTextUnderline(true);
    c1.setTextAlign('center');
    c1.setTextHighlightColor(0xFFFFE45C);
    c1.setTextPinned(true);
    expect(c1.state.stickyColorKey, 'teal');
    expect(c1.state.textAlign, 'center');

    await waitForAsync(() async {
      final Map<String, dynamic> styles = parseToolStyles(
        (await settings.get()).toolStyles,
      );
      final Map<String, dynamic>? sticky = toolStyleMap(styles['sticky']);
      final Map<String, dynamic>? text = toolStyleMap(styles['text']);
      return sticky?['color'] == 'teal' &&
          text?['font_size'] == 26.0 &&
          text?['color'] == 0xFFB3261E &&
          text?['bold'] == true &&
          text?['italic'] == true &&
          text?['underline'] == true &&
          text?['align'] == 'center' &&
          text?['highlight_color'] == 0xFFFFE45C &&
          text?['pinned'] == true;
    }, reason: 'M4 tercihleri yazılmadı');

    final EditorController c2 = await makeController(page.id);
    addTearDown(c2.dispose);
    await waitFor(
      () =>
          c2.state.stickyColorKey == 'teal' &&
          c2.state.textSize == 26 &&
          c2.state.textBold &&
          c2.state.textPinned,
      reason: 'M4 tercihleri geri yüklenmedi',
    );
    expect(c2.state.textColor, 0xFFB3261E);
    expect(c2.state.textItalic, isTrue);
    expect(c2.state.textUnderline, isTrue);
    expect(c2.state.textAlign, 'center');
    expect(c2.state.textHighlightColor, 0xFFFFE45C);

    // Vurgu kaldırma da kalıcıdır.
    c2.setTextHighlightColor(null);
    await waitForAsync(() async {
      final Map<String, dynamic> styles = parseToolStyles(
        (await settings.get()).toolStyles,
      );
      return (toolStyleMap(styles['text'])?['highlight_color']) == null;
    }, reason: 'vurgu kaldırma yazılmadı');
  });

  test('metin kutusu: yerleştir, yaz, ara, biçimlendir, sabitle, geri al', () async {
    final PageRow page = await newPage('Metin');
    final EditorController c = await makeController(page.id);
    addTearDown(c.dispose);
    c.setPageSize(const Size(595.28, 841.89));

    c.setTextSize(26);
    c.setTextBold(true);
    c.setTool(EditorTool.text);
    final PageObjectRow? created = await c.addTextBoxAt(const Offset(60, 80));
    expect(created, isNotNull);
    final String id = created!.id;
    await waitFor(() => c.state.objects.length == 1, reason: 'metin eklenmedi');
    expect(c.state.tool, EditorTool.lasso, reason: 'metin aracı lasso\'ya dönmeli');
    expect(c.state.editingTextId, id);
    expect(c.state.editingDraft, '');
    final PageObjectRow row = c.state.objects.single;
    expect(row.kind, 'text');
    expect(row.x, 60);
    expect(row.y, 80);
    expect(row.width, 240);
    expect(row.rotation, 0);
    final TextBoxContent initial = TextBoxContent.fromProps(row.props);
    expect(initial.text, '');
    expect(initial.fontSize, 26);
    expect(initial.bold, isTrue);
    expect(initial.align, 'left');

    // Boş metin kutusu kaydedilince kaldırılır (görünmez kalmasın).
    c.updateTextDraft('   ');
    await c.commitTextEdit();
    await waitFor(() => c.state.objects.isEmpty, reason: 'boş metin kutusu silinmedi');
    expect(c.state.editingTextId, isNull);
    expect(await typedSearch(), isEmpty);
    await c.undo();
    await waitFor(() => c.state.objects.length == 1, reason: 'boş kutu geri alınmadı');
    await c.redo();
    await waitFor(() => c.state.objects.isEmpty);

    // Dolu metin: yaz, kaydet, arama indeksine yansısın.
    final PageObjectRow? second = await c.addTextBoxAt(const Offset(70, 120));
    expect(second, isNotNull);
    final String textId = second!.id;
    await waitFor(() => c.state.objects.length == 1);
    c.updateTextDraft('Merhaba dünya');
    await c.commitTextEdit();
    await waitFor(
      () =>
          c.state.editingTextId == null &&
          c.state.objects.length == 1 &&
          TextBoxContent.fromProps(c.state.objects.single.props).text ==
              'Merhaba dünya',
      reason: 'metin kaydedilmedi',
    );
    expect(await typedSearch(), <String>['Merhaba dünya']);

    // Seçince palet nesnenin stilini alır.
    c.selectAtPoint(const Offset(90, 130));
    expect(c.state.selectedIds, <String>{textId});
    expect(c.state.textSize, 26);
    expect(c.state.textBold, isTrue);

    // Biçimlendirme seçili metne uygulanır: renk, hizalama, vurgu, sabitleme.
    c.setTextColor(0xFFB3261E);
    await waitFor(
      () => TextBoxContent.fromProps(c.state.objects.single.props).color ==
          0xFFB3261E,
      reason: 'metin rengi uygulanmadı',
    );
    c.setTextAlign('center');
    await waitFor(
      () => TextBoxContent.fromProps(c.state.objects.single.props).align ==
          'center',
      reason: 'hizalama uygulanmadı',
    );
    c.setTextHighlightColor(0xFFFFE45C);
    await waitFor(
      () =>
          TextBoxContent.fromProps(c.state.objects.single.props).highlightColor ==
          0xFFFFE45C,
      reason: 'vurgu uygulanmadı',
    );
    c.setTextPinned(true);
    await waitFor(
      () => TextBoxContent.fromProps(c.state.objects.single.props).pinned,
      reason: 'sabitleme uygulanmadı',
    );
    final TextBoxContent formatted = TextBoxContent.fromProps(
      c.state.objects.single.props,
    );
    expect(formatted.text, 'Merhaba dünya');
    expect(formatted.italic, isFalse);
    expect(formatted.underline, isFalse);
    expect(formatted.fontSize, 26);
    expect(formatted.bold, isTrue);

    await c.undo();
    await waitFor(
      () => !TextBoxContent.fromProps(c.state.objects.single.props).pinned,
      reason: 'sabitleme geri alınmadı',
    );
    await c.redo();
    await waitFor(
      () => TextBoxContent.fromProps(c.state.objects.single.props).pinned,
    );

    // Nesne menüsündeki "Metni düzenle" akışı: düzenlemeyi başlat ve güncelle.
    c.beginTextEdit(textId);
    expect(c.state.editingTextId, textId);
    expect(c.state.editingDraft, 'Merhaba dünya');
    expect(c.state.selectedIds, isEmpty);
    c.updateTextDraft('Güncel not');
    await c.commitTextEdit();
    await waitFor(
      () =>
          TextBoxContent.fromProps(c.state.objects.single.props).text ==
          'Güncel not',
      reason: 'metin güncellenmedi',
    );
    expect(await typedSearch(), <String>['Güncel not']);
    expect(TextBoxContent.fromProps(c.state.objects.single.props).color, 0xFFB3261E);

    // Salt okunur: yeni metin açılmaz, düzenleme başlamaz, kaydetme yazmaz.
    c.setReadOnly(true);
    expect(await c.addTextBoxAt(const Offset(300, 300)), isNull);
    c.beginTextEdit(textId);
    expect(c.state.editingTextId, isNull);
  });

  test('yapışkan not: 9 renk, içine çizim (parent_id), silgi, ölçek, döndür, çoğalt, sil/geri al', () async {
    final PageRow page = await newPage('Yapışkan');
    final EditorController c = await makeController(page.id);
    addTearDown(c.dispose);
    c.setPageSize(const Size(595.28, 841.89));
    c.setAlignObjects(false);
    expect(kStickyColorOptions.length, 9);

    c.setStickyColor('teal');
    c.setTool(EditorTool.sticky);
    final PageObjectRow? note = await c.addStickyNoteAt(const Offset(100, 100));
    expect(note, isNotNull);
    final String noteId = note!.id;
    await waitFor(() => c.state.objects.length == 1, reason: 'not eklenmedi');
    expect(c.state.tool, EditorTool.lasso, reason: 'not aracı lasso\'ya dönmeli');
    expect(c.state.editingTextId, noteId);
    final PageObjectRow stickyRow = c.state.objects.single;
    expect(stickyRow.kind, 'sticky');
    expect(stickyRow.x, 100);
    expect(stickyRow.y, 100);
    expect(stickyRow.width, 168);
    expect(stickyRow.height, 168);
    expect(StickyNoteContent.fromProps(stickyRow.props).colorKey, 'teal');

    c.updateTextDraft('Plan notu');
    await c.commitTextEdit();
    await waitFor(
      () =>
          c.state.editingTextId == null &&
          StickyNoteContent.fromProps(c.state.objects.single.props).text ==
              'Plan notu',
      reason: 'yapışkan metin kaydedilmedi',
    );
    expect(await typedSearch(), <String>['Plan notu']);

    // Notun içine çizgi: parent_id = not, koordinatlar nota göre göreli.
    c.setTool(EditorTool.pen);
    await c.commitStroke(horizontalInk(10, 20, length: 40), parentId: noteId);
    await waitFor(() => c.state.objects.length == 2, reason: 'iç çizgi eklenmedi');
    final PageObjectRow child = c.state.objects.firstWhere(
      (PageObjectRow o) => o.parentId == noteId,
    );
    expect(child.kind, 'stroke');
    expect(child.parentId, noteId);
    expect(child.x, closeTo(10, 0.001));
    expect(child.y, closeTo(20, 0.001));
    expect(child.width, closeTo(40, 0.001));
    expect(child.height, closeTo(0, 0.001));
    final List<InkPoint> childPoints = decodeInkPoints(inkFromBytes(child.ink!));
    expect(childPoints.first.x, closeTo(10, 0.001));
    expect(childPoints.last.x, closeTo(50, 0.001));
    expect(await typedSearch(), <String>['Plan notu']);

    // Silgi sayfa koordinatındaki yolu kullanır; iç çizgiyi bulup siler.
    c.setTool(EditorTool.eraser);
    c.setEraserMode(EraserMode.stroke);
    c.setEraserFilter('pen', true);
    await c.eraseAlong(
      const <Offset>[Offset(115, 120), Offset(145, 120)],
      8,
    );
    await waitFor(() => c.state.objects.length == 1, reason: 'iç çizgi silinmedi');
    expect(c.state.objects.single.id, noteId);
    await c.undo();
    await waitFor(() => c.state.objects.length == 2, reason: 'silme geri alınmadı');

    // Not seçili: ölçekle → iç çizgi göreli ölçeklenir.
    c.setTool(EditorTool.lasso);
    c.setLassoFilter('sticky_notes', true);
    c.selectAtPoint(const Offset(250, 250));
    expect(c.state.selectedIds, <String>{noteId});

    // Sürükleyerek taşıma: kök kayar, iç çizgi göreli kalır; geri alınır.
    await c.moveSelection(const Offset(25, -10));
    await waitFor(
      () => (c.state.objects
                  .firstWhere((PageObjectRow o) => o.id == noteId)
                  .x -
              125)
          .abs() <
          0.001,
      reason: 'not taşınmadı',
    );
    final PageObjectRow movedChild = c.state.objects.firstWhere(
      (PageObjectRow o) => o.parentId == noteId,
    );
    expect(movedChild.x, 10);
    expect(movedChild.y, 20);
    await c.undo();
    await waitFor(
      () => (c.state.objects
                  .firstWhere((PageObjectRow o) => o.id == noteId)
                  .x -
              100)
          .abs() <
          0.001,
      reason: 'taşıma geri alınmadı',
    );
    expect(
      c.state.objects
          .firstWhere((PageObjectRow o) => o.id == noteId)
          .y,
      closeTo(100, 0.001),
    );

    c.selectAtPoint(const Offset(250, 250));
    expect(c.state.selectedIds, <String>{noteId});
    await c.resizeSelection(1.12);
    await waitFor(
      () =>
          (c.state.objects
                      .firstWhere((PageObjectRow o) => o.id == noteId)
                      .width -
                  168 * 1.12)
              .abs() <
          0.05,
      reason: 'not ölçeklenmedi',
    );
    final PageObjectRow scaledChild = c.state.objects.firstWhere(
      (PageObjectRow o) => o.parentId == noteId,
    );
    expect(scaledChild.x, closeTo(10 * 1.12, 0.05));
    expect(scaledChild.y, closeTo(20 * 1.12, 0.05));
    expect(scaledChild.width, closeTo(40 * 1.12, 0.05));
    await c.undo();
    await waitFor(
      () => (c.state.objects.firstWhere((PageObjectRow o) => o.id == noteId).width - 168).abs() < 0.001,
      reason: 'ölçek geri alınmadı',
    );

    // Döndür: not 90°, iç çizgi not merkezi etrafında yörüngelenir.
    c.selectAtPoint(const Offset(250, 250));
    expect(c.state.selectedIds, <String>{noteId});
    await c.rotateSelection(90);
    await waitFor(
      () =>
          c.state.objects
                  .firstWhere((PageObjectRow o) => o.id == noteId)
                  .rotation ==
              90,
      reason: 'not döndürülmedi',
    );
    final PageObjectRow rotatedChild = c.state.objects.firstWhere(
      (PageObjectRow o) => o.parentId == noteId,
    );
    expect(rotatedChild.rotation, 90);
    expect(rotatedChild.x, closeTo(128, 0.05));
    expect(rotatedChild.y, closeTo(30, 0.05));
    await c.undo();
    await waitFor(
      () => c.state.objects
          .firstWhere((PageObjectRow o) => o.id == noteId)
          .rotation ==
          0,
      reason: 'döndürme geri alınmadı',
    );

    // Çoğalt: ebeveyn + çocuk birlikte klonlanır; çocuk yeni ebeveyne bağlıdır.
    c.selectAtPoint(const Offset(250, 250));
    await c.duplicateSelection();
    await waitFor(() => c.state.objects.length == 4, reason: 'çoğaltma eklemedi');
    expect(c.state.selectedIds.length, 1);
    final String cloneNoteId = c.state.selectedIds.single;
    expect(cloneNoteId, isNot(noteId));
    final PageObjectRow cloneNote = c.state.objects.firstWhere(
      (PageObjectRow o) => o.id == cloneNoteId,
    );
    expect(cloneNote.kind, 'sticky');
    expect(cloneNote.x, 112);
    expect(cloneNote.y, 112);
    final PageObjectRow cloneChild = c.state.objects.firstWhere(
      (PageObjectRow o) => o.parentId == cloneNoteId,
    );
    expect(cloneChild.x, 10);
    expect(cloneChild.y, 20);
    expect(cloneChild.width, 40);
    await c.undo();
    await waitFor(() => c.state.objects.length == 2, reason: 'çoğaltma geri alınmadı');

    // Sil: not + iç çizgi birlikte gider; geri alınca ikisi de döner.
    c.selectAtPoint(const Offset(250, 250));
    await c.deleteSelection();
    await waitFor(() => c.state.objects.isEmpty, reason: 'not silinmedi');
    expect(c.state.selectedIds, isEmpty);
    await c.undo();
    await waitFor(() => c.state.objects.length == 2, reason: 'silme geri alınmadı');
    expect(
      c.state.objects.any((PageObjectRow o) => o.parentId == noteId),
      isTrue,
    );

    // Salt okunur: yeni not eklenmez.
    c.setReadOnly(true);
    expect(await c.addStickyNoteAt(const Offset(300, 300)), isNull);
  });

  test('resim: içe aktarılan medyayla ekleme, kırpma; çıkartma/GIF ekleme lasso\'ya döner', () async {
    final PageRow page = await newPage('Resim ve Çıkartma');
    final EditorController c = await makeController(page.id);
    addTearDown(c.dispose);
    c.setPageSize(const Size(595.28, 841.89));
    c.setAlignObjects(false);

    final MediaRepository mediaRepo = MediaRepository(db, clock: tick);
    final MediaFileRow media = await mediaRepo.importImage(
      bytes: kTinyPng,
      source: 'camera',
      width: 400,
      height: 300,
    );

    c.setTool(EditorTool.pen);
    final PageObjectRow? image = await c.insertImage(
      media: media,
      source: 'camera',
      pixelWidth: 400,
      pixelHeight: 300,
    );
    expect(image, isNotNull);
    await waitFor(() => c.state.objects.length == 1, reason: 'resim eklenmedi');
    final PageObjectRow imageRow = c.state.objects.single;
    expect(imageRow.kind, 'image');
    expect(imageRow.mediaId, media.id);
    expect(imageRow.width, closeTo(240, 0.001));
    expect(imageRow.height, closeTo(180, 0.001));
    expect(c.state.tool, EditorTool.lasso, reason: 'resim aracı lasso\'ya dönmeli');
    expect(c.state.selectedIds, <String>{imageRow.id});
    final ImageContent imageContent = ImageContent.fromProps(imageRow.props);
    expect(imageContent.source, 'camera');
    expect(imageContent.crop.isFull, isTrue);

    await c.cropImage(
      imageRow.id,
      const ImageCrop(x: 0.1, y: 0.2, width: 0.5, height: 0.6),
    );
    await waitFor(
      () {
        final PageObjectRow row = c.state.objects.single;
        return (ImageContent.fromProps(row.props).crop.x - 0.1).abs() < 0.0001;
      },
      reason: 'kırpma uygulanmadı',
    );
    final ImageCrop cropped = ImageContent.fromProps(
      c.state.objects.single.props,
    ).crop;
    expect(cropped.y, closeTo(0.2, 0.0001));
    expect(cropped.width, closeTo(0.5, 0.0001));
    expect(cropped.height, closeTo(0.6, 0.0001));
    await c.undo();
    await waitFor(
      () => ImageContent.fromProps(c.state.objects.single.props).crop.isFull,
      reason: 'kırpma geri alınmadı',
    );

    // Çıkartma (GIF): tek kullanımdan sonra lasso'ya döner ve seçilir.
    final ElementRef gif = ElementCatalog.find('hareketli-dostlar', 'nabiz-kalp')!;
    c.setTool(EditorTool.shape);
    final PageObjectRow? gifRow = await c.addElement(element: gif);
    expect(gifRow, isNotNull);
    await waitFor(() => c.state.objects.length == 2, reason: 'GIF eklenmedi');
    final PageObjectRow placedGif = c.state.objects.firstWhere(
      (PageObjectRow o) => o.kind == 'element',
    );
    expect(placedGif.width, 112);
    expect(placedGif.height, 112);
    final ElementContent gifContent = ElementContent.fromProps(placedGif.props)!;
    expect(gifContent.packKey, 'hareketli-dostlar');
    expect(gifContent.elementKey, 'nabiz-kalp');
    expect(gifContent.isGif, isTrue);
    expect(c.state.tool, EditorTool.lasso);
    expect(c.state.selectedIds, <String>{placedGif.id});

    final ElementRef sticker = ElementCatalog.find('kagit-dostlari', 'kalp')!;
    c.setTool(EditorTool.lasso);
    final PageObjectRow? stickerRow = await c.addElement(element: sticker);
    expect(stickerRow, isNotNull);
    await waitFor(() => c.state.objects.length == 3, reason: 'çıkartma eklenmedi');
    final ElementContent stickerContent = ElementContent.fromProps(
      c.state.objects.last.props,
    )!;
    expect(stickerContent.elementKey, 'kalp');
    expect(stickerContent.isGif, isFalse);

    // Salt okunur: resim/çıkartma eklenmez, kırpma değişmez.
    c.setReadOnly(true);
    expect(await c.insertImage(media: media), isNull);
    expect(await c.addElement(element: sticker), isNull);
    await c.cropImage(
      imageRow.id,
      const ImageCrop(x: 0.3, y: 0.3, width: 0.3, height: 0.3),
    );
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(
      ImageContent.fromProps(
        c.state.objects.firstWhere((PageObjectRow o) => o.id == imageRow.id).props,
      ).crop.isFull,
      isTrue,
    );
    // Lasso filtresi resimleri kapsar.
    c.setReadOnly(false);
    c.setTool(EditorTool.lasso);
    c.clearSelection();
    final PageObjectRow img = c.state.objects.firstWhere(
      (PageObjectRow o) => o.kind == 'image',
    );
    // Çıkartmalar merkezde üstte; resmin sol üst bölgesine dokunulur.
    c.selectAtPoint(Offset(img.x + 20, img.y + 20));
    expect(c.state.selectedIds, <String>{img.id});
    expect(Rect.fromLTWH(img.x, img.y, img.width, img.height).width, greaterThan(200));
  });
}
