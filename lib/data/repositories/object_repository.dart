import 'package:x_notebook/core/ui_text.dart';

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Offset, Rect;

import 'package:drift/drift.dart';

import '../../core/ids/id_generator.dart';
import '../../core/ink/ink_codec.dart';
import '../database/app_database.dart';
import '../models/object_content.dart';
import '../models/object_ops.dart';
import '../models/stroke_style.dart';

/// Nesneleri katman sırasında taşıma yönü (#18).
enum ZOrderMove { front, back, forward, backward }

/// #17 — Seçili nesnelere topluca uygulanan kısmi yama.
class ObjectPatch {
  const ObjectPatch({this.bounds, this.rotation, this.props, this.ink});

  final Rect? bounds;
  final double? rotation;
  final Map<String, dynamic>? props;
  final Uint8List? ink;
}

/// Sayfa nesneleri: izleme (#13), çizgi/şekil ekleme (#14, #16),
/// değiştirme/silme (#15, #17), çoğaltma ve katman sırası (#18).
class ObjectRepository {
  ObjectRepository(this._db, {IdGenerator? ids, int Function()? clock})
    : _ids = ids ?? UuidV7Generator(),
      _clock = clock ?? (() => DateTime.now().toUtc().millisecondsSinceEpoch);

  final AppDatabase _db;
  final IdGenerator _ids;
  final int Function() _clock;

  int _nowMs() => _clock();

  /// #13 — Sayfanın tüm nesnelerini `z_index` sırasıyla izler.
  Stream<List<PageObjectRow>> watchPageObjects(String pageId) {
    return (_db.select(_db.pageObjects)
          ..where((PageObjects o) => o.pageId.equals(pageId))
          ..orderBy(<OrderingTerm Function(PageObjects)>[
            (PageObjects o) => OrderingTerm.asc(o.zIndex),
            (PageObjects o) => OrderingTerm.asc(o.createdAt),
            (PageObjects o) => OrderingTerm.asc(o.id),
          ]))
        .watch();
  }

  /// #13 — Sayfanın tüm nesnelerini `z_index` sırasıyla anlık okur.
  Future<List<PageObjectRow>> getPageObjects(String pageId) {
    return (_db.select(_db.pageObjects)
          ..where((PageObjects o) => o.pageId.equals(pageId))
          ..orderBy(<OrderingTerm Function(PageObjects)>[
            (PageObjects o) => OrderingTerm.asc(o.zIndex),
            (PageObjects o) => OrderingTerm.asc(o.createdAt),
            (PageObjects o) => OrderingTerm.asc(o.id),
          ]))
        .get();
  }

  /// #14 — Pointer-up'ta çizgi ekler; bbox ve stil JSON'u hesaplanır.
  Future<PageObjectRow> addStroke(
    String pageId,
    Float32List ink,
    StrokeStyle style,
  ) async {
    if (ink.isEmpty) {
      throw ArgumentError.value(
        ink,
        'ink',
        uiText('Çizgi en az bir nokta içermeli.'),
      );
    }
    final PageRow? page = await (_db.select(
      _db.pages,
    )..where((Pages p) => p.id.equals(pageId))).getSingleOrNull();
    if (page == null) {
      throw StateError(
        (isEnglish ? 'Page not found: $pageId' : 'Sayfa bulunamadı: $pageId'),
      );
    }
    final int now = _nowMs();
    final int count = (await (_db.select(
      _db.pageObjects,
    )..where((PageObjects o) => o.pageId.equals(pageId))).get()).length;
    final PageObjectRow object = _buildStrokeObject(
      id: _ids.next(),
      pageId: pageId,
      zIndex: count,
      ink: ink,
      style: style,
      now: now,
    );
    await applyObjectChange(
      before: const <PageObjectRow>[],
      after: <PageObjectRow>[object],
    );
    return object;
  }

  /// Keep the photo editable and preserve its aspect ratio on either page orientation.
  Future<PageObjectRow> addFittedImage(
    PageRow page,
    MediaFileRow media,
    String source,
  ) {
    final w = media.width ?? 0;
    final h = media.height ?? 0;
    final aspect = w > 0 && h > 0 ? w / h : 1.0;
    final width = math.min(page.width, page.height * aspect) * .8;
    return addObject(
      pageId: page.id,
      kind: 'image',
      bounds: Rect.fromCenter(
        center: Offset(page.width / 2, page.height / 2),
        width: width,
        height: width / aspect,
      ),
      props: ImageContent(source: source).toProps(),
      mediaId: media.id,
    );
  }

  /// #16 — Şekil, metin, yapışkan, resim veya çıkartma ekler (tek tx).
  Future<PageObjectRow> addObject({
    required String pageId,
    required String kind,
    required Rect bounds,
    required Map<String, dynamic> props,
    String? mediaId,
    Uint8List? ink,
    double rotation = 0,
  }) async {
    const Set<String> kinds = <String>{
      'stroke',
      'shape',
      'text',
      'sticky',
      'image',
      'element',
    };
    if (!kinds.contains(kind)) {
      throw ArgumentError.value(kind, 'kind', uiText('Bilinmeyen nesne türü.'));
    }
    if (kind == 'stroke' && (ink == null || ink.isEmpty)) {
      throw ArgumentError.value(ink, 'ink', uiText('Çizgi mürekkep içermeli.'));
    }
    if (kind == 'image' && mediaId == null) {
      throw ArgumentError.value(
        mediaId,
        'mediaId',
        uiText('Resim medyası gerekli.'),
      );
    }
    final PageRow? page = await (_db.select(
      _db.pages,
    )..where((Pages p) => p.id.equals(pageId))).getSingleOrNull();
    if (page == null) {
      throw StateError(
        (isEnglish ? 'Page not found: $pageId' : 'Sayfa bulunamadı: $pageId'),
      );
    }
    final int now = _nowMs();
    final int count = (await (_db.select(
      _db.pageObjects,
    )..where((PageObjects o) => o.pageId.equals(pageId))).get()).length;
    final Rect normalized = Rect.fromLTRB(
      math.min(bounds.left, bounds.right).clamp(0.0, page.width),
      math.min(bounds.top, bounds.bottom).clamp(0.0, page.height),
      math.max(bounds.left, bounds.right).clamp(0.0, page.width),
      math.max(bounds.top, bounds.bottom).clamp(0.0, page.height),
    );
    final PageObjectRow object = PageObjectRow(
      id: _ids.next(),
      pageId: pageId,
      parentId: null,
      kind: kind,
      zIndex: count,
      x: normalized.left,
      y: normalized.top,
      width: normalized.width,
      height: normalized.height,
      rotation: rotation,
      mediaId: mediaId,
      ink: ink,
      props: jsonEncode(props),
      createdAt: now,
      updatedAt: now,
    );
    await applyObjectChange(
      before: const <PageObjectRow>[],
      after: <PageObjectRow>[object],
    );
    return object;
  }

  /// #19 — `text` / `sticky` metnini yazar ve `page_search('typed')` satırını
  /// aynı transaction içinde yeniler (sayfadaki tüm yazılı metinler birleşik).
  Future<PageObjectRow> setText(String objectId, String text) async {
    final PageObjectRow? existing = await (_db.select(
      _db.pageObjects,
    )..where((PageObjects o) => o.id.equals(objectId))).getSingleOrNull();
    if (existing == null) {
      throw StateError(
        (isEnglish
            ? 'Object not found: $objectId'
            : 'Nesne bulunamadı: $objectId'),
      );
    }
    if (existing.kind != 'text' && existing.kind != 'sticky') {
      throw ArgumentError(
        uiText('Yalnızca metin ve yapışkan notların metni yazılabilir.'),
      );
    }
    final int now = _nowMs();
    final Map<String, dynamic> props = decodeProps(existing.props);
    props['text'] = text;
    final String encoded = encodeProps(props);
    await _db.transaction(() async {
      await (_db.update(
        _db.pageObjects,
      )..where((PageObjects o) => o.id.equals(objectId))).write(
        PageObjectsCompanion(
          props: Value<String>(encoded),
          updatedAt: Value<int>(now),
        ),
      );
      await _refreshTypedSearch(existing.pageId);
      await _touchPageAndDocument(existing.pageId, now);
    });
    return PageObjectRow(
      id: existing.id,
      pageId: existing.pageId,
      parentId: existing.parentId,
      kind: existing.kind,
      zIndex: existing.zIndex,
      x: existing.x,
      y: existing.y,
      width: existing.width,
      height: existing.height,
      rotation: existing.rotation,
      mediaId: existing.mediaId,
      ink: existing.ink,
      props: encoded,
      createdAt: existing.createdAt,
      updatedAt: now,
    );
  }

  /// Sayfadaki metin kutusu + yapışkan not içeriklerini `page_search` FTS5
  /// tablosunun `typed` satırına tek parça olarak yazar (boşsa satırı siler).
  Future<void> _refreshTypedSearch(String pageId) async {
    final PageRow? page = await (_db.select(
      _db.pages,
    )..where((Pages p) => p.id.equals(pageId))).getSingleOrNull();
    if (page == null) return;
    final List<PageObjectRow> rows =
        await (_db.select(_db.pageObjects)
              ..where((PageObjects o) => o.pageId.equals(pageId))
              ..orderBy(<OrderingTerm Function(PageObjects)>[
                (PageObjects o) => OrderingTerm.asc(o.zIndex),
                (PageObjects o) => OrderingTerm.asc(o.createdAt),
                (PageObjects o) => OrderingTerm.asc(o.id),
              ]))
            .get();
    final List<String> texts = <String>[];
    for (final PageObjectRow row in rows) {
      if (row.kind == 'text') {
        final String text = TextBoxContent.fromProps(row.props).text.trim();
        if (text.isNotEmpty) texts.add(text);
      } else if (row.kind == 'sticky') {
        final String text = StickyNoteContent.fromProps(row.props).text.trim();
        if (text.isNotEmpty) texts.add(text);
      }
    }
    await _db.customStatement(
      "DELETE FROM page_search WHERE page_id = ? AND source = 'typed'",
      <Object?>[pageId],
    );
    if (texts.isNotEmpty) {
      await _db.customStatement(
        "INSERT INTO page_search (page_id, document_id, source, content) "
        "VALUES (?, ?, 'typed', ?)",
        <Object?>[pageId, page.documentId, texts.join('\n')],
      );
    }
  }

  /// #17 — Seçili nesnelere aynı yamayı tek tx'te uygular.
  Future<List<PageObjectRow>> updateObjects(
    List<String> ids,
    ObjectPatch patch,
  ) async {
    if (ids.isEmpty) return const <PageObjectRow>[];
    final List<PageObjectRow> rows = await (_db.select(
      _db.pageObjects,
    )..where((PageObjects o) => o.id.isIn(ids))).get();
    if (rows.isEmpty) return const <PageObjectRow>[];
    rows.sort((PageObjectRow a, PageObjectRow b) {
      final int c = a.zIndex.compareTo(b.zIndex);
      return c != 0 ? c : a.id.compareTo(b.id);
    });
    final int now = _nowMs();
    final List<PageObjectRow> updated = <PageObjectRow>[
      for (final PageObjectRow row in rows)
        PageObjectRow(
          id: row.id,
          pageId: row.pageId,
          parentId: row.parentId,
          kind: row.kind,
          zIndex: row.zIndex,
          x: patch.bounds?.left ?? row.x,
          y: patch.bounds?.top ?? row.y,
          width: patch.bounds?.width ?? row.width,
          height: patch.bounds?.height ?? row.height,
          rotation: patch.rotation ?? row.rotation,
          mediaId: row.mediaId,
          ink: patch.ink ?? row.ink,
          props: patch.props == null ? row.props : jsonEncode(patch.props),
          createdAt: row.createdAt,
          updatedAt: now,
        ),
    ];
    await applyObjectChange(before: rows, after: updated);
    return updated;
  }

  /// #18 — Seçili nesneleri kaydırarak çoğaltır; kopyalar en üste gelir.
  Future<List<PageObjectRow>> duplicateObjects(
    List<String> ids, {
    Offset offset = const Offset(12, 12),
  }) async {
    if (ids.isEmpty) return const <PageObjectRow>[];
    final List<PageObjectRow> rows = await (_db.select(
      _db.pageObjects,
    )..where((PageObjects o) => o.id.isIn(ids))).get();
    if (rows.isEmpty) return const <PageObjectRow>[];
    final String pageId = rows.first.pageId;
    final List<PageObjectRow> pageRows = await getPageObjects(pageId);
    final int baseZ = pageRows.length;
    rows.sort(
      (PageObjectRow a, PageObjectRow b) => a.zIndex.compareTo(b.zIndex),
    );
    final int now = _nowMs();
    final List<PageObjectRow> clones = <PageObjectRow>[
      for (int i = 0; i < rows.length; i++)
        if (rows[i].pageId == pageId)
          cloneRow(
            rows[i],
            id: _ids.next(),
            zIndex: baseZ + i,
            offset: offset,
            now: now,
          ),
    ];
    if (clones.isEmpty) return const <PageObjectRow>[];
    await applyObjectChange(before: const <PageObjectRow>[], after: clones);
    return clones;
  }

  /// #18 — Katman sırasını değiştirir (öne/arkaya/ileri/geri).
  Future<void> reorderZ(List<String> ids, ZOrderMove move) async {
    if (ids.isEmpty) return;
    final List<PageObjectRow> rows = await (_db.select(
      _db.pageObjects,
    )..where((PageObjects o) => o.id.isIn(ids))).get();
    if (rows.isEmpty) return;
    final String pageId = rows.first.pageId;
    final List<PageObjectRow> all = await getPageObjects(pageId);
    final List<String> before = all.map((PageObjectRow o) => o.id).toList();
    final List<String> after = orderIdsWithMove(before, ids.toSet(), move);
    if (_sameOrder(before, after)) return;
    await setOrder(pageId, after);
  }

  /// Sayfadaki `z_index` sırasını verilen listeye göre yeniden yazar.
  Future<void> setOrder(String pageId, List<String> orderedIds) async {
    await _db.transaction(() async {
      final List<PageObjectRow> all = await (_db.select(
        _db.pageObjects,
      )..where((PageObjects o) => o.pageId.equals(pageId))).get();
      final Map<String, PageObjectRow> byId = <String, PageObjectRow>{
        for (final PageObjectRow row in all) row.id: row,
      };
      final List<String> finalOrder = <String>[];
      for (final String id in orderedIds) {
        if (byId.containsKey(id) && !finalOrder.contains(id)) {
          finalOrder.add(id);
        }
      }
      for (final PageObjectRow row in all) {
        if (!finalOrder.contains(row.id)) finalOrder.add(row.id);
      }
      final int now = _nowMs();
      for (int i = 0; i < finalOrder.length; i++) {
        final PageObjectRow row = byId[finalOrder[i]]!;
        if (row.zIndex == i) continue;
        await (_db.update(
          _db.pageObjects,
        )..where((PageObjects o) => o.id.equals(row.id))).write(
          PageObjectsCompanion(
            zIndex: Value<int>(i),
            updatedAt: Value<int>(now),
          ),
        );
      }
      await _touchPageAndDocument(pageId, now);
    });
  }

  Future<void> _touchPageAndDocument(String pageId, int now) async {
    await (_db.update(
      _db.pages,
    )..where((Pages p) => p.id.equals(pageId))).write(
      PagesCompanion(
        updatedAt: Value<int>(now),
        ocrState: const Value<String>('pending'),
      ),
    );
    final PageRow? page = await (_db.select(
      _db.pages,
    )..where((Pages p) => p.id.equals(pageId))).getSingleOrNull();
    if (page != null) {
      await (_db.update(_db.documents)
            ..where((Documents d) => d.id.equals(page.documentId)))
          .write(DocumentsCompanion(updatedAt: Value<int>(now)));
    }
  }

  /// #15 — Mevcut çizginin mürekkebini/stilini değiştirir (kısmi silme sonrası).
  Future<PageObjectRow> replaceStroke(
    String id,
    Float32List ink,
    StrokeStyle style,
  ) async {
    if (ink.isEmpty) {
      throw ArgumentError.value(
        ink,
        'ink',
        uiText('Çizgi en az bir nokta içermeli.'),
      );
    }
    final PageObjectRow? existing = await (_db.select(
      _db.pageObjects,
    )..where((PageObjects o) => o.id.equals(id))).getSingleOrNull();
    if (existing == null) {
      throw StateError(
        (isEnglish ? 'Object not found: $id' : 'Nesne bulunamadı: $id'),
      );
    }
    if (existing.kind != 'stroke') {
      throw ArgumentError(uiText('Yalnızca çizgi nesneleri değiştirilebilir.'));
    }
    final int now = _nowMs();
    final Rect bounds = inkBounds(ink);
    final PageObjectRow updated = PageObjectRow(
      id: existing.id,
      pageId: existing.pageId,
      parentId: existing.parentId,
      kind: 'stroke',
      zIndex: existing.zIndex,
      x: bounds.left,
      y: bounds.top,
      width: bounds.width,
      height: bounds.height,
      rotation: existing.rotation,
      mediaId: existing.mediaId,
      ink: inkToBytes(ink),
      props: jsonEncode(style.toJson()),
      createdAt: existing.createdAt,
      updatedAt: now,
    );
    await applyObjectChange(
      before: <PageObjectRow>[existing],
      after: <PageObjectRow>[updated],
    );
    return updated;
  }

  /// #15 — Nesneleri siler (geri alma için çağıran anlık görüntüyü saklar).
  Future<void> deleteObjects(List<String> ids) async {
    if (ids.isEmpty) return;
    final List<PageObjectRow> rows = await (_db.select(
      _db.pageObjects,
    )..where((PageObjects o) => o.id.isIn(ids))).get();
    if (rows.isEmpty) return;
    await applyObjectChange(before: rows, after: const <PageObjectRow>[]);
  }

  /// Tek transaction'da `before` nesnelerini `after` ile değiştirir ve
  /// sayfa `z_index` sırasını yoğun tamsayılara yeniden numaralar.
  ///
  /// - `before` boş, `after` dolu: ekleme (yeni çizgiler/dallar).
  /// - `after` boş, `before` dolu: silme.
  /// - Aynı id iki tarafta: yerinde güncelleme.
  /// - Farklı id'ler: `before`un konumuna yeni nesneler yerleşir (bölme).
  Future<void> applyObjectChange({
    required List<PageObjectRow> before,
    required List<PageObjectRow> after,
  }) async {
    if (before.isEmpty && after.isEmpty) return;
    final String pageId = after.isNotEmpty
        ? after.first.pageId
        : before.first.pageId;
    await _db.transaction(() async {
      final int now = _nowMs();
      final List<PageObjectRow> existing =
          await (_db.select(_db.pageObjects)
                ..where((PageObjects o) => o.pageId.equals(pageId))
                ..orderBy(<OrderingTerm Function(PageObjects)>[
                  (PageObjects o) => OrderingTerm.asc(o.zIndex),
                  (PageObjects o) => OrderingTerm.asc(o.createdAt),
                  (PageObjects o) => OrderingTerm.asc(o.id),
                ]))
              .get();
      final Set<String> existingIds = existing
          .map((PageObjectRow o) => o.id)
          .toSet();
      final Set<String> beforeIds = before
          .map((PageObjectRow o) => o.id)
          .toSet();
      final Map<String, PageObjectRow> afterById = <String, PageObjectRow>{
        for (final PageObjectRow o in after) o.id: o,
      };

      final List<_OrderedObject> ordered = <_OrderedObject>[];
      for (final PageObjectRow current in existing) {
        if (beforeIds.contains(current.id)) {
          final PageObjectRow? replacement = afterById[current.id];
          if (replacement != null) {
            ordered.add(_OrderedObject(replacement, current.zIndex.toDouble()));
          }
          continue;
        }
        ordered.add(
          _OrderedObject(
            afterById[current.id] ?? current,
            current.zIndex.toDouble(),
          ),
        );
      }

      final List<PageObjectRow> newAfter =
          after
              .where((PageObjectRow o) => !existingIds.contains(o.id))
              .toList(growable: false)
            ..sort((PageObjectRow a, PageObjectRow b) {
              final int c = a.zIndex.compareTo(b.zIndex);
              if (c != 0) return c;
              final int t = a.createdAt.compareTo(b.createdAt);
              if (t != 0) return t;
              return a.id.compareTo(b.id);
            });
      final double baseKey = before.isEmpty
          ? 0
          : before
                .map((PageObjectRow o) => o.zIndex)
                .reduce(math.min)
                .toDouble();
      final int newCount = newAfter.length;
      for (int i = 0; i < newCount; i++) {
        final PageObjectRow object = newAfter[i];
        final double key = before.isEmpty
            ? object.zIndex.toDouble()
            : baseKey + (i + 1) / (newCount + 1);
        ordered.add(_OrderedObject(object, key));
      }
      // `after` içinde olup yukarıdaki listeye girmeyen varsa sona ekle.
      final Set<String> placedIds = ordered
          .map((_OrderedObject e) => e.object.id)
          .toSet();
      for (final PageObjectRow object in after) {
        if (!placedIds.contains(object.id)) {
          ordered.add(_OrderedObject(object, ordered.length.toDouble()));
        }
      }

      ordered.sort((_OrderedObject a, _OrderedObject b) {
        final int c = a.key.compareTo(b.key);
        if (c != 0) return c;
        final int t = a.object.createdAt.compareTo(b.object.createdAt);
        if (t != 0) return t;
        return a.object.id.compareTo(b.object.id);
      });

      final Set<String> afterIds = afterById.keys.toSet();
      final List<String> deleteIds = beforeIds
          .where((String id) => !afterIds.contains(id))
          .toList(growable: false);
      if (deleteIds.isNotEmpty) {
        await (_db.delete(
          _db.pageObjects,
        )..where((PageObjects o) => o.id.isIn(deleteIds))).go();
      }

      for (int i = 0; i < ordered.length; i++) {
        final PageObjectRow object = ordered[i].object;
        final bool isAfter = afterIds.contains(object.id);
        if (isAfter) {
          final PageObjectRow finalRow = PageObjectRow(
            id: object.id,
            pageId: object.pageId,
            parentId: object.parentId,
            kind: object.kind,
            zIndex: i,
            x: object.x,
            y: object.y,
            width: object.width,
            height: object.height,
            rotation: object.rotation,
            mediaId: object.mediaId,
            ink: object.ink,
            props: object.props,
            createdAt: object.createdAt,
            updatedAt: now,
          );
          await _db.into(_db.pageObjects).insertOnConflictUpdate(finalRow);
        } else if (object.zIndex != i) {
          await (_db.update(_db.pageObjects)
                ..where((PageObjects o) => o.id.equals(object.id)))
              .write(PageObjectsCompanion(zIndex: Value<int>(i)));
        }
      }

      await _refreshTypedSearch(pageId);
      await _touchPageAndDocument(pageId, now);
    });
  }

  PageObjectRow _buildStrokeObject({
    required String id,
    required String pageId,
    required int zIndex,
    required Float32List ink,
    required StrokeStyle style,
    required int now,
  }) {
    final Rect bounds = inkBounds(ink);
    return PageObjectRow(
      id: id,
      pageId: pageId,
      parentId: null,
      kind: 'stroke',
      zIndex: zIndex,
      x: bounds.left,
      y: bounds.top,
      width: bounds.width,
      height: bounds.height,
      rotation: 0,
      mediaId: null,
      ink: inkToBytes(ink),
      props: jsonEncode(style.toJson()),
      createdAt: now,
      updatedAt: now,
    );
  }
}

class _OrderedObject {
  const _OrderedObject(this.object, this.key);
  final PageObjectRow object;
  final double key;
}

/// Seçili kimlikleri katman sırasında `move` yönünde taşır.
List<String> orderIdsWithMove(
  List<String> ordered,
  Set<String> selected,
  ZOrderMove move,
) {
  final List<String> result = List<String>.of(ordered);
  switch (move) {
    case ZOrderMove.front:
      final List<String> chosen = result
          .where(selected.contains)
          .toList(growable: false);
      final List<String> rest = result
          .where((String id) => !selected.contains(id))
          .toList(growable: false);
      return <String>[...rest, ...chosen];
    case ZOrderMove.back:
      final List<String> chosen = result
          .where(selected.contains)
          .toList(growable: false);
      final List<String> rest = result
          .where((String id) => !selected.contains(id))
          .toList(growable: false);
      return <String>[...chosen, ...rest];
    case ZOrderMove.forward:
      for (int i = result.length - 2; i >= 0; i--) {
        if (selected.contains(result[i]) && !selected.contains(result[i + 1])) {
          final String tmp = result[i];
          result[i] = result[i + 1];
          result[i + 1] = tmp;
        }
      }
      return result;
    case ZOrderMove.backward:
      for (int i = 1; i < result.length; i++) {
        if (selected.contains(result[i]) && !selected.contains(result[i - 1])) {
          final String tmp = result[i];
          result[i] = result[i - 1];
          result[i - 1] = tmp;
        }
      }
      return result;
  }
}

bool _sameOrder(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (int i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
