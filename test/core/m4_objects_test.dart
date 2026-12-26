import 'dart:typed_data';
import 'dart:ui' show Offset, Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/core/ink/ink_codec.dart';
import 'package:x_notebook/core/media/media_paths.dart';
import 'package:x_notebook/data/database/app_database.dart';
import 'package:x_notebook/data/models/element_catalog.dart';
import 'package:x_notebook/data/models/object_content.dart';
import 'package:x_notebook/data/models/object_hierarchy.dart';

PageObjectRow _row({
  required String id,
  String? parentId,
  String kind = 'stroke',
  int zIndex = 0,
  double x = 0,
  double y = 0,
  double width = 10,
  double height = 10,
  double rotation = 0,
  String props = '{}',
  Uint8List? ink,
}) {
  return PageObjectRow(
    id: id,
    pageId: 'page',
    parentId: parentId,
    kind: kind,
    zIndex: zIndex,
    x: x,
    y: y,
    width: width,
    height: height,
    rotation: rotation,
    mediaId: null,
    ink: ink,
    props: props,
    createdAt: zIndex,
    updatedAt: zIndex,
  );
}

void main() {
  group('içerik modelleri', () {
    test('yapışkan paleti 9 renk ve varsayılan sarı', () {
      expect(kStickyColorOptions.length, 9);
      expect(kStickyColorOptions.map((StickyColorOption o) => o.key).toSet().length, 9);
      expect(kDefaultStickyColorKey, 'yellow');
      expect(stickyColorOption('yok').key, 'yellow');
      expect(isStickyColorKey('teal'), isTrue);
      expect(isStickyColorKey('mor'), isFalse);
    });

    test('TextBoxContent props gidiş-dönüşü ve bozuk JSON toleransı', () {
      const TextBoxContent content = TextBoxContent(
        text: 'Merhaba dünya',
        fontSize: 26,
        bold: true,
        italic: true,
        underline: true,
        align: 'center',
        color: 0xFFB3261E,
        highlightColor: 0xFFFFE45C,
        pinned: true,
      );
      final TextBoxContent parsed = TextBoxContent.fromProps(
        encodeProps(content.toProps()),
      );
      expect(parsed.text, 'Merhaba dünya');
      expect(parsed.fontSize, 26);
      expect(parsed.bold, isTrue);
      expect(parsed.italic, isTrue);
      expect(parsed.underline, isTrue);
      expect(parsed.align, 'center');
      expect(parsed.color, 0xFFB3261E);
      expect(parsed.highlightColor, 0xFFFFE45C);
      expect(parsed.pinned, isTrue);
      expect(content.copyWith(clearHighlight: true).highlightColor, isNull);

      final TextBoxContent fallback = TextBoxContent.fromProps('bozuk');
      expect(fallback.text, '');
      expect(fallback.fontSize, kDefaultTextSize);
      expect(fallback.align, 'left');
      expect(fallback.highlightColor, isNull);
      final TextBoxContent badAlign = TextBoxContent.fromProps(
        '{"align":"justify","font_size":-4}',
      );
      expect(badAlign.align, 'left');
      expect(badAlign.fontSize, kDefaultTextSize);
    });

    test('StickyNoteContent, ImageCrop/ImageContent ve ElementContent ayrıştırma', () {
      final StickyNoteContent sticky = StickyNoteContent.fromProps(
        '{"text":"not","color":"teal","collapsed":true}',
      );
      expect(sticky.text, 'not');
      expect(sticky.colorKey, 'teal');
      expect(sticky.collapsed, isTrue);
      expect(
        StickyNoteContent.fromProps('{"color":"gecersiz"}').colorKey,
        kDefaultStickyColorKey,
      );

      final ImageContent image = ImageContent.fromProps(
        '{"source":"camera","crop":{"x":0.1,"y":0.2,"w":0.5,"h":0.6},"opacity":0.5}',
      );
      expect(image.source, 'camera');
      expect(image.crop.x, closeTo(0.1, 0.0001));
      expect(image.crop.width, closeTo(0.5, 0.0001));
      expect(image.opacity, 0.5);
      final ImageCrop clamped = const ImageCrop(
        x: 0.9,
        y: 0.8,
        width: 0.5,
        height: 0.5,
      ).normalized();
      expect(clamped.x + clamped.width, closeTo(1.0, 0.0001));
      expect(clamped.y + clamped.height, closeTo(1.0, 0.0001));
      expect(ImageCrop.full.isFull, isTrue);
      expect(image.copyWith(crop: ImageCrop.full).crop.isFull, isTrue);

      final ElementContent? element = ElementContent.fromProps(
        '{"pack_key":"kagit-dostlari","element_key":"kalp","is_gif":false}',
      );
      expect(element, isNotNull);
      expect(element!.packKey, 'kagit-dostlari');
      expect(element.elementKey, 'kalp');
      expect(element.isGif, isFalse);
      expect(ElementContent.fromProps('{"pack_key":"x"}'), isNull);
    });
  });

  group('ElementCatalog (#20)', () {
    test('çıkartma ve GIF sekmeleri, kategoriler ve paket başlıkları', () {
      final List<ElementRef> stickers = ElementCatalog.list(ElementTab.stickers);
      expect(stickers.length, 20);
      expect(stickers.every((ElementRef e) => !e.isGif), isTrue);
      expect(
        stickers.map((ElementRef e) => e.packKey).toSet(),
        <String>{'kagit-dostlari', 'defter-notlari'},
      );
      expect(stickers.first.packSubtitle, isNotEmpty);

      final List<ElementRef> gifs = ElementCatalog.list(ElementTab.gifs);
      expect(gifs.length, 6);
      expect(gifs.every((ElementRef e) => e.isGif), isTrue);
      expect(gifs.every((ElementRef e) => e.tab == ElementTab.gifs), isTrue);

      final List<ElementRef> nature = ElementCatalog.list(
        ElementTab.stickers,
        category: 'doga',
      );
      expect(nature, isNotEmpty);
      expect(nature.every((ElementRef e) => e.category == 'doga'), isTrue);
      expect(nature.length, lessThan(stickers.length));

      expect(
        ElementCatalog.list(ElementTab.stickers, category: 'tumu').length,
        stickers.length,
      );
      expect(
        ElementCatalog.list(ElementTab.gifs, category: 'notlar'),
        isEmpty,
      );
      for (final ElementRef ref in ElementCatalog.all) {
        expect(
          kElementCategories.any((ElementCategory c) => c.key == ref.category),
          isTrue,
          reason: '${ref.elementKey} bilinmeyen kategoride',
        );
        expect(
          ElementCatalog.find(ref.packKey, ref.elementKey)?.name,
          ref.name,
        );
      }
      expect(ElementCatalog.find('yok', 'kalp'), isNull);
    });
  });

  group('nesne hiyerarşisi', () {
    Float32List childInk() => encodeInkPoints(<InkPoint>[
      const InkPoint(x: 20, y: 20, pressure: 0.8, tMs: 0),
      const InkPoint(x: 60, y: 40, pressure: 0.8, tMs: 16),
    ]);

    List<PageObjectRow> family() {
      final Float32List ink = childInk();
      return <PageObjectRow>[
        _row(
          id: 'sticky',
          kind: 'sticky',
          zIndex: 0,
          x: 100,
          y: 100,
          width: 160,
          height: 160,
          props: '{"text":"","color":"yellow"}',
        ),
        _row(
          id: 'child',
          parentId: 'sticky',
          zIndex: 1,
          x: 20,
          y: 20,
          width: 40,
          height: 20,
          ink: inkToBytes(ink),
        ),
        _row(id: 'other', zIndex: 2, x: 400, y: 400, width: 30, height: 30),
      ];
    }

    test('köken haritası, torun seçimi ve normalizasyon', () {
      final List<PageObjectRow> rows = family();
      final Map<String, Offset> origins = buildObjectOrigins(rows);
      expect(origins['sticky'], Offset.zero);
      expect(origins['child'], const Offset(100, 100));
      expect(origins['other'], Offset.zero);

      expect(
        expandSelectionWithDescendants(<String>{'sticky'}, rows),
        <String>{'sticky', 'child'},
      );
      expect(
        normalizeSelection(<String>{'sticky', 'child'}, rows),
        <String>{'sticky'},
      );
      expect(
        normalizeSelection(<String>{'child'}, rows),
        <String>{'child'},
      );
      expect(subtreeIdsOf('other', rows), <String>{'other'});
      expect(
        expandRowsWithDescendants(rows, <String>{'sticky'})
            .map((PageObjectRow r) => r.id),
        <String>['sticky', 'child'],
      );
    });

    test('klonlama: ebeveyn + çocuk birlikte, çocuk tek başına dünya koordinatına çevrilir', () {
      final List<PageObjectRow> rows = family();
      int counter = 0;
      String nextId() => 'clone-${counter++}';
      final List<PageObjectRow> scope = expandRowsWithDescendants(
        rows,
        <String>{'sticky'},
      );
      final List<PageObjectRow> clones = cloneRowsWithHierarchy(
        sources: scope,
        all: rows,
        nextId: nextId,
        baseZ: 3,
        offset: const Offset(12, 12),
        now: 500,
      );
      expect(clones.length, 2);
      final PageObjectRow parentClone = clones.firstWhere(
        (PageObjectRow r) => r.kind == 'sticky',
      );
      final PageObjectRow childClone = clones.firstWhere(
        (PageObjectRow r) => r.kind == 'stroke',
      );
      expect(parentClone.parentId, isNull);
      expect(parentClone.x, 112);
      expect(parentClone.y, 112);
      expect(parentClone.zIndex, 3);
      expect(childClone.parentId, parentClone.id);
      expect(childClone.x, 20);
      expect(childClone.y, 20);
      expect(childClone.zIndex, 4);
      expect(childClone.ink, isNotNull);

      // Yalnızca çocuk kopyalanırsa kök olur ve sayfa koordinatına taşınır.
      final List<PageObjectRow> solo = cloneRowsWithHierarchy(
        sources: <PageObjectRow>[rows[1]],
        all: rows,
        nextId: nextId,
        baseZ: 3,
        offset: const Offset(5, 5),
        now: 500,
      );
      expect(solo.single.parentId, isNull);
      expect(solo.single.x, 100 + 20 + 5);
      expect(solo.single.y, 100 + 20 + 5);
      final List<InkPoint> ink = decodeInkPoints(inkFromBytes(solo.single.ink!));
      expect(ink.first.x, 125);
      expect(ink.first.y, 125);
      expect(ink.last.x, 165);
      expect(ink.last.y, 145);
    });

    test('ölçekleme: kök grup pivotu etrafında, çocuk göreli koordinatta ölçeklenir', () {
      final List<PageObjectRow> rows = family();
      final List<PageObjectRow> updated = transformRowsWithHierarchy(
        all: rows,
        selectedIds: <String>{'sticky'},
        scaleFactor: 1.5,
        pivot: const Offset(180, 180),
        now: 700,
      );
      final PageObjectRow parent = updated.firstWhere(
        (PageObjectRow r) => r.id == 'sticky',
      );
      final PageObjectRow child = updated.firstWhere(
        (PageObjectRow r) => r.id == 'child',
      );
      expect(parent.x, closeTo(60, 0.001));
      expect(parent.y, closeTo(60, 0.001));
      expect(parent.width, closeTo(240, 0.001));
      expect(parent.height, closeTo(240, 0.001));
      expect(child.parentId, 'sticky');
      expect(child.x, closeTo(30, 0.001));
      expect(child.y, closeTo(30, 0.001));
      expect(child.width, closeTo(60, 0.001));
      expect(child.height, closeTo(30, 0.001));
      final List<InkPoint> ink = decodeInkPoints(inkFromBytes(child.ink!));
      expect(ink.first.x, closeTo(30, 0.01));
      expect(ink.last.x, closeTo(90, 0.01));
      expect(updated.any((PageObjectRow r) => r.id == 'other'), isFalse);
    });

    test('döndürme: kök döner, doğrudan çocuk yörüngelenir, torun kendi dönüşünü alır', () {
      final List<PageObjectRow> rows = family();
      // İkinci seviye torun: çocuğun içinde (ebeveyni child).
      rows.add(
        _row(id: 'grand', parentId: 'child', zIndex: 3, x: 5, y: 5, width: 4, height: 4),
      );
      final List<PageObjectRow> updated = transformRowsWithHierarchy(
        all: rows,
        selectedIds: <String>{'sticky'},
        rotateDegrees: 90,
        now: 900,
      );
      final PageObjectRow parent = updated.firstWhere(
        (PageObjectRow r) => r.id == 'sticky',
      );
      final PageObjectRow child = updated.firstWhere(
        (PageObjectRow r) => r.id == 'child',
      );
      final PageObjectRow grand = updated.firstWhere(
        (PageObjectRow r) => r.id == 'grand',
      );
      expect(parent.rotation, 90);
      // Çocuk merkezi (40,30) → ebeveyn merkezi (80,80) etrafında 90° → (130,40).
      expect(child.x, closeTo(110, 0.001));
      expect(child.y, closeTo(30, 0.001));
      expect(child.rotation, 90);
      expect(grand.x, 5);
      expect(grand.y, 5);
      expect(grand.rotation, 90);

      // Yalnızca çocuk seçilirse kök gibi kendi merkezinde döner.
      final List<PageObjectRow> soloChild = transformRowsWithHierarchy(
        all: rows,
        selectedIds: <String>{'child'},
        rotateDegrees: 45,
        now: 900,
      );
      final PageObjectRow childOnly = soloChild.firstWhere(
        (PageObjectRow r) => r.id == 'child',
      );
      expect(childOnly.x, 20);
      expect(childOnly.y, 20);
      expect(childOnly.rotation, 45);
      expect(soloChild.any((PageObjectRow r) => r.id == 'sticky'), isFalse);
    });

    test('dünya dikdörtgeni kökeni ekler', () {
      final List<PageObjectRow> rows = family();
      final Map<String, Offset> origins = buildObjectOrigins(rows);
      expect(worldObjectRect(rows[1], origins), const Rect.fromLTWH(120, 120, 40, 20));
    });
  });

  group('medya yolu yardımcıları', () {
    test('depolama yolu yıl/id/uzantı üretir ve kök dışına çıkmaz', () {
      final int ms = DateTime.utc(2026, 12, 24).millisecondsSinceEpoch;
      expect(
        mediaStoragePathFor(id: 'abc', extension: 'PNG', nowMs: ms),
        'media/2026/abc.png',
      );
      expect(imageExtensionForMime('image/jpeg'), 'jpg');
      expect(imageExtensionForMime('image/webp'), 'webp');
      expect(imageExtensionForMime('application/octet-stream'), 'img');
      expect(
        sniffImageMimeType(<int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 1]),
        'image/png',
      );
      expect(sniffImageMimeType(<int>[0xFF, 0xD8, 0xFF, 0xE0]), 'image/jpeg');
      expect(sniffImageMimeType(<int>[1, 2, 3]), isNull);
    });
  });
}
