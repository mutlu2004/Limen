import 'dart:math' as math;
import 'dart:ui' show Offset, Rect;

import '../../core/ink/lasso_geometry.dart';
import '../../core/ink/ink_transform.dart';
import '../../core/ink/shape_geometry.dart';
import '../../data/database/app_database.dart';
import '../../data/models/object_hierarchy.dart';
import '../../data/models/object_ops.dart';

/// Nesnenin lasso filtresindeki anahtarı.
String lassoFilterKeyFor(PageObjectRow row) {
  switch (row.kind) {
    case 'stroke':
      final String tool = parseStrokeStyle(row.props).tool;
      return tool == 'tape' ? 'tape' : 'handwriting';
    case 'shape':
      final ShapeKind kind = ShapeKind.fromStyle(
        parseShapeStyle(row.props).shape,
      );
      return kind.open ? 'arrows' : 'shapes';
    case 'text':
      return 'text_boxes';
    case 'sticky':
      return 'sticky_notes';
    case 'image':
    case 'element':
      return 'images';
    default:
      return 'shapes';
  }
}

bool lassoAllows(PageObjectRow row, Map<String, bool> filter) {
  final String key = lassoFilterKeyFor(row);
  return filter[key] ?? false;
}

/// Lasso filtresine uyan nesnelerden serbest poligon veya dikdörtgenle
/// kesişenlerin kimlikleri (yapışkan not içindeki çocuklar ebeveyn kökeniyle).
Set<String> selectIdsWithLasso(
  List<PageObjectRow> objects, {
  List<Offset>? polygon,
  Rect? rect,
  required Map<String, bool> filter,
}) {
  final Map<String, Offset> origins = buildObjectOrigins(objects);
  final Set<String> selected = <String>{};
  for (final PageObjectRow row in objects) {
    if (!lassoAllows(row, filter)) continue;
    final Offset origin = origins[row.id] ?? Offset.zero;
    final Rect localBox = objectAabb(row, pad: 2);
    final Rect box = localBox.shift(origin);
    bool hit;
    if (polygon != null) {
      hit = polygonIntersectsRect(polygon, box);
    } else if (rect != null) {
      hit = rectsOverlap(rect, box);
    } else {
      hit = false;
    }
    if (hit) selected.add(row.id);
  }
  return normalizeSelection(selected, objects);
}

/// Tek dokunuşla en üstteki uygun nesneyi seçer ("hızlı seçim").
String? hitTestObjectId(
  List<PageObjectRow> objects,
  Offset point,
  Map<String, bool> filter, {
  double tolerance = 8,
}) {
  final Map<String, Offset> origins = buildObjectOrigins(objects);
  final List<PageObjectRow> ordered = List<PageObjectRow>.of(objects)
    ..sort((PageObjectRow a, PageObjectRow b) => b.zIndex.compareTo(a.zIndex));
  for (final PageObjectRow row in ordered) {
    if (!lassoAllows(row, filter)) continue;
    final Offset origin = origins[row.id] ?? Offset.zero;
    final Offset center = objectCenter(row) + origin;
    final Offset local = rotateAround(
      point,
      center,
      -row.rotation * math.pi / 180,
    );
    final Rect rect = Rect.fromLTWH(
      row.x + origin.dx,
      row.y + origin.dy,
      row.width,
      row.height,
    );
    if (rect.inflate(tolerance).contains(local)) return row.id;
  }
  return null;
}
