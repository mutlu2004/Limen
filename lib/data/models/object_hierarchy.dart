/// Nesne hiyerarşisi (yapışkan not → içindeki çizgi/nesne `parent_id`) için
/// saf yardımcılar: köken haritası, seçim genişletme, klonlama, ölçekleme ve
/// döndürme. Koordinatlar: kök nesneler sayfa koordinatında, çocuklar
/// ebeveynin sol-üst köşesine göredir.
library;

import 'dart:math' as math;
import 'dart:ui' show Offset, Rect, Size;

import '../../core/ink/ink_transform.dart';
import '../database/app_database.dart';
import 'object_ops.dart';

/// Her nesne için, kendi yerel koordinatına eklenince sayfa koordinatına
/// çeviren köken (kök nesnelerde `Offset.zero`).
Map<String, Offset> buildObjectOrigins(List<PageObjectRow> objects) {
  final Map<String, PageObjectRow> byId = <String, PageObjectRow>{
    for (final PageObjectRow row in objects) row.id: row,
  };
  final Map<String, Offset> origins = <String, Offset>{};
  Offset resolve(PageObjectRow row, Set<String> visiting) {
    final Offset? cached = origins[row.id];
    if (cached != null) return cached;
    final String? parentId = row.parentId;
    if (parentId == null || !byId.containsKey(parentId) || visiting.contains(row.id)) {
      origins[row.id] = Offset.zero;
      return Offset.zero;
    }
    visiting.add(row.id);
    final PageObjectRow parent = byId[parentId]!;
    final Offset origin =
        resolve(parent, visiting) + Offset(parent.x, parent.y);
    origins[row.id] = origin;
    return origin;
  }

  for (final PageObjectRow row in objects) {
    resolve(row, <String>{});
  }
  return origins;
}

int _depthOf(PageObjectRow row, Map<String, PageObjectRow> byId) {
  int depth = 0;
  String? parentId = row.parentId;
  final Set<String> seen = <String>{};
  while (parentId != null && byId.containsKey(parentId) && seen.add(parentId)) {
    depth++;
    parentId = byId[parentId]!.parentId;
  }
  return depth;
}

/// [id] ve tüm torunlarının kimlikleri.
Set<String> subtreeIdsOf(String id, List<PageObjectRow> objects) {
  final Set<String> result = <String>{id};
  bool changed = true;
  while (changed) {
    changed = false;
    for (final PageObjectRow row in objects) {
      final String? parentId = row.parentId;
      if (parentId != null &&
          result.contains(parentId) &&
          result.add(row.id)) {
        changed = true;
      }
    }
  }
  return result;
}

/// Seçili kimlikler ve tüm torunları.
Set<String> expandSelectionWithDescendants(
  Set<String> ids,
  List<PageObjectRow> objects,
) {
  final Set<String> result = Set<String>.of(ids);
  bool changed = true;
  while (changed) {
    changed = false;
    for (final PageObjectRow row in objects) {
      final String? parentId = row.parentId;
      if (parentId != null &&
          result.contains(parentId) &&
          result.add(row.id)) {
        changed = true;
      }
    }
  }
  return result;
}

/// Ata nesnesi de seçiliyse torunu seçim kümesinden çıkarır (çift dönüşümü
/// önler; seçim çerçevesi yalnız kökleri gösterir).
Set<String> normalizeSelection(Set<String> ids, List<PageObjectRow> objects) {
  final Map<String, PageObjectRow> byId = <String, PageObjectRow>{
    for (final PageObjectRow row in objects) row.id: row,
  };
  final Set<String> result = <String>{};
  for (final String id in ids) {
    bool coveredByAncestor = false;
    String? parentId = byId[id]?.parentId;
    final Set<String> seen = <String>{};
    while (parentId != null && seen.add(parentId)) {
      if (ids.contains(parentId)) {
        coveredByAncestor = true;
        break;
      }
      parentId = byId[parentId]?.parentId;
    }
    if (!coveredByAncestor) result.add(id);
  }
  return result;
}

/// Seçimi torunlarıyla birlikte değişiklik listesine çevirir (önce kökler).
List<PageObjectRow> expandRowsWithDescendants(
  List<PageObjectRow> objects,
  Set<String> ids,
) {
  final Set<String> all = expandSelectionWithDescendants(ids, objects);
  return objects
      .where((PageObjectRow row) => all.contains(row.id))
      .toList(growable: false);
}

/// Seçili kökleri (ve istenirse torunlarını) yeni kimliklerle klonlar.
///
/// - Kök kopyalar [offset] kadar kayar; ebeveyni de klonlanan çocuklar göreli
///   konumlarını korur ve yeni ebeveyne bağlanır.
/// - Ebeveyni kaynak kümede olmayan çocuk kök olarak, sayfa koordinatına
///   çevrilerek kopyalanır.
List<PageObjectRow> cloneRowsWithHierarchy({
  required List<PageObjectRow> sources,
  required List<PageObjectRow> all,
  required String Function() nextId,
  required int baseZ,
  required Offset offset,
  required int now,
}) {
  if (sources.isEmpty) return const <PageObjectRow>[];
  final Map<String, PageObjectRow> sourceById = <String, PageObjectRow>{
    for (final PageObjectRow row in sources) row.id: row,
  };
  final Map<String, PageObjectRow> allById = <String, PageObjectRow>{
    for (final PageObjectRow row in all) row.id: row,
  };
  final Map<String, Offset> origins = buildObjectOrigins(all);
  final List<PageObjectRow> ordered = List<PageObjectRow>.of(sources)
    ..sort((PageObjectRow a, PageObjectRow b) {
      final int depthCmp = _depthOf(
        a,
        allById,
      ).compareTo(_depthOf(b, allById));
      if (depthCmp != 0) return depthCmp;
      final int z = a.zIndex.compareTo(b.zIndex);
      if (z != 0) return z;
      return a.id.compareTo(b.id);
    });
  final Map<String, String> idMap = <String, String>{};
  final List<PageObjectRow> clones = <PageObjectRow>[];
  for (int i = 0; i < ordered.length; i++) {
    final PageObjectRow source = ordered[i];
    final String newId = nextId();
    final String? parentId = source.parentId;
    final bool parentCloned =
        parentId != null &&
        sourceById.containsKey(parentId) &&
        idMap.containsKey(parentId);
    if (parentCloned) {
      // Çocuk: göreli koordinat ve mürekkep aynen kalır, ebeveyn bağlanır.
      idMap[source.id] = newId;
      clones.add(
        PageObjectRow(
          id: newId,
          pageId: source.pageId,
          parentId: idMap[parentId],
          kind: source.kind,
          zIndex: baseZ + i,
          x: source.x,
          y: source.y,
          width: source.width,
          height: source.height,
          rotation: source.rotation,
          mediaId: source.mediaId,
          ink: source.ink,
          props: source.props,
          createdAt: now,
          updatedAt: now,
        ),
      );
      continue;
    }
    idMap[source.id] = newId;
    if (parentId != null) {
      // Ebeveynsiz kopyalanan çocuk: dünya koordinatına taşınır.
      final Offset origin = origins[source.id] ?? Offset.zero;
      clones.add(
        translateRow(
          source,
          origin + offset,
          id: newId,
          zIndex: baseZ + i,
          clearParent: true,
          now: now,
        ),
      );
    } else {
      clones.add(
        cloneRow(
          source,
          id: newId,
          zIndex: baseZ + i,
          offset: offset,
          now: now,
        ),
      );
    }
  }
  return clones;
}

/// Seçili kökler + torunlarını ölçekler (`scaleFactor`) ve/veya döndürür
/// (`rotateDegrees`). Sonuç `all` sırasını korur.
List<PageObjectRow> transformRowsWithHierarchy({
  required List<PageObjectRow> all,
  required Set<String> selectedIds,
  Offset pivot = Offset.zero,
  double? scaleFactor,
  double? rotateDegrees,
  required int now,
}) {
  if (selectedIds.isEmpty || (scaleFactor == null && rotateDegrees == null)) {
    return const <PageObjectRow>[];
  }
  final Set<String> normalized = normalizeSelection(selectedIds, all);
  final Set<String> affected = expandSelectionWithDescendants(
    normalized,
    all,
  );
  final Map<String, PageObjectRow> byId = <String, PageObjectRow>{
    for (final PageObjectRow row in all) row.id: row,
  };
  final Map<String, Offset> origins = buildObjectOrigins(all);
  final Map<String, PageObjectRow> updated = <String, PageObjectRow>{};
  final double? factor = scaleFactor;
  final double? degrees = rotateDegrees;

  // 1) Kökler: grup pivotu etrafında. Ebeveyni seçili olmayan bir çocuk kök
  // sayılır; koordinatı ebeveyne göre olduğundan pivot da o kökene çevrilir.
  for (final PageObjectRow row in all) {
    if (!affected.contains(row.id)) continue;
    if (!normalized.contains(row.id)) continue;
    PageObjectRow next = row;
    if (factor != null) {
      final Offset localPivot = pivot - (origins[row.id] ?? Offset.zero);
      next = scaleRow(next, factor, localPivot, now: now);
    }
    if (degrees != null) {
      next = rotateRow(next, degrees, now: now);
    }
    updated[row.id] = next;
  }

  // 2) Torunlar: ölçekte göreli konum/boyut doğrudan çarpanla; döndürmede
  // kökün doğrudan çocuğu kök merkezi etrafında yörüngelenir, daha derin
  // torunların yalnızca kendi dönüşü artar.
  for (final PageObjectRow row in all) {
    if (!affected.contains(row.id) || normalized.contains(row.id)) continue;
    // Bu satırın hangi seçili köke bağlı olduğunu ve ebeveynini bul.
    PageObjectRow? parent = row.parentId == null ? null : byId[row.parentId];
    if (parent == null) continue;
    PageObjectRow next = row;
    if (factor != null) {
      next = scaleRow(next, factor, Offset.zero, now: now);
    }
    if (degrees != null) {
      if (normalized.contains(parent.id)) {
        final Size parentSize = Size(parent.width, parent.height);
        final Offset parentCenter = Offset(
          parentSize.width / 2,
          parentSize.height / 2,
        );
        final Offset childCenter = Offset(
          next.x + next.width / 2,
          next.y + next.height / 2,
        );
        final Offset newCenter = rotateAround(
          childCenter,
          parentCenter,
          degrees * math.pi / 180,
        );
        final Offset delta = Offset(
          newCenter.dx - next.width / 2 - next.x,
          newCenter.dy - next.height / 2 - next.y,
        );
        next = translateRow(rotateRow(next, degrees, now: now), delta, now: now);
      } else {
        next = rotateRow(next, degrees, now: now);
      }
    }
    updated[row.id] = next;
  }

  return <PageObjectRow>[
    for (final PageObjectRow row in all)
      if (updated.containsKey(row.id)) updated[row.id]!,
  ];
}

/// Bir nesnenin sayfa koordinatlarındaki eksen hizalı kutusu (çocuklarda
/// ebeveyn kökeni eklenir).
Rect worldObjectRect(PageObjectRow row, Map<String, Offset> origins) {
  final Offset origin = origins[row.id] ?? Offset.zero;
  return Rect.fromLTWH(
    row.x + origin.dx,
    row.y + origin.dy,
    row.width,
    row.height,
  );
}

/// Seçili köklerin sayfa koordinatlarındaki birleşik sınır kutusu.
Rect? worldBoundsForRows(
  Iterable<PageObjectRow> rows,
  Map<String, Offset> origins,
) {
  Rect? box;
  for (final PageObjectRow row in rows) {
    final Offset origin = origins[row.id] ?? Offset.zero;
    final Rect local = objectAabb(row).shift(origin);
    box = box == null ? local : box.expandToInclude(local);
  }
  return box;
}
