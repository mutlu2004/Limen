/// Sayfa nesnesi satırı dönüşümleri (taşıma, ölçekleme, döndürme, renk).
///
/// Repository ve editör denetleyicisi aynı saf fonksiyonları kullanır; böylece
/// geri alma/ileri alma satır anlık görüntüleriyle birebir tutarlıdır.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Offset, Rect;

import '../../core/ink/ink_codec.dart';
import '../../core/ink/ink_transform.dart';
import '../database/app_database.dart';
import 'object_content.dart';
import 'shape_style.dart';
import 'stroke_style.dart';

StrokeStyle parseStrokeStyle(String props) {
  try {
    final Object? decoded = jsonDecode(props);
    if (decoded is Map<String, dynamic>) {
      return StrokeStyle.fromJson(decoded);
    }
    if (decoded is Map) {
      return StrokeStyle.fromJson(
        decoded.map(
          (Object? key, Object? value) =>
              MapEntry<String, dynamic>(key.toString(), value),
        ),
      );
    }
  } catch (_) {
    // Bozuk props satırı çizimi engellemez; varsayılan kalem stili kullanılır.
  }
  return const StrokeStyle(color: 0xFF1B1B1B, width: 4.0);
}

ShapeStyle parseShapeStyle(String props) {
  try {
    final Object? decoded = jsonDecode(props);
    if (decoded is Map<String, dynamic>) {
      return ShapeStyle.fromJson(decoded);
    }
    if (decoded is Map) {
      return ShapeStyle.fromJson(
        decoded.map(
          (Object? key, Object? value) =>
              MapEntry<String, dynamic>(key.toString(), value),
        ),
      );
    }
  } catch (_) {
    // Bozuk props satırı varsayılan dikdörtgene düşer.
  }
  return const ShapeStyle(shape: 'rect', strokeColor: 0xFF1B1B1B);
}

Offset objectCenter(PageObjectRow row) {
  return Offset(row.x + row.width / 2, row.y + row.height / 2);
}

/// Nesnenin dönüşsüz yerel dikdörtgeni; çizgi gibi sıfır kalınlıklı
/// nesnelerde seçim/isabet için `pad` kadar genişletilebilir.
Rect objectLocalRect(PageObjectRow row, {double pad = 0}) {
  final Rect base = Rect.fromLTWH(row.x, row.y, row.width, row.height);
  return pad == 0 ? base : base.inflate(pad);
}

/// Nesnenin sayfa koordinatlarındaki eksen hizalı sınır kutusu.
Rect objectAabb(PageObjectRow row, {double pad = 0}) {
  final Rect local = objectLocalRect(row, pad: pad);
  return rotatedRectBounds(
    local,
    row.rotation * math.pi / 180,
    local.center,
  );
}

/// Birden çok nesnenin birleşik sınır kutusu.
Rect? objectsBounds(Iterable<PageObjectRow> rows, {double pad = 0}) {
  Rect? box;
  for (final PageObjectRow row in rows) {
    final Rect r = objectAabb(row, pad: pad);
    box = box == null ? r : box.expandToInclude(r);
  }
  return box;
}

PageObjectRow _copyRow(
  PageObjectRow row, {
  String? id,
  String? parentId,
  bool clearParent = false,
  int? zIndex,
  double? x,
  double? y,
  double? width,
  double? height,
  double? rotation,
  Uint8List? ink,
  String? props,
  int? createdAt,
  int? updatedAt,
}) {
  return PageObjectRow(
    id: id ?? row.id,
    pageId: row.pageId,
    parentId: clearParent ? null : (parentId ?? row.parentId),
    kind: row.kind,
    zIndex: zIndex ?? row.zIndex,
    x: x ?? row.x,
    y: y ?? row.y,
    width: width ?? row.width,
    height: height ?? row.height,
    rotation: rotation ?? row.rotation,
    mediaId: row.mediaId,
    ink: ink ?? row.ink,
    props: props ?? row.props,
    createdAt: createdAt ?? row.createdAt,
    updatedAt: updatedAt ?? row.updatedAt,
  );
}

/// Nesneyi sayfa koordinatlarında taşır; çizgi mürekkebi de kayar.
PageObjectRow translateRow(
  PageObjectRow row,
  Offset delta, {
  String? id,
  int? zIndex,
  bool clearParent = false,
  int? now,
}) {
  if (row.ink == null || row.kind != 'stroke') {
    return _copyRow(
      row,
      id: id,
      clearParent: clearParent,
      zIndex: zIndex,
      x: row.x + delta.dx,
      y: row.y + delta.dy,
      updatedAt: now,
    );
  }
  final Float32List moved = translateInk(inkFromBytes(row.ink!), delta);
  final Rect bounds = inkBounds(moved);
  return _copyRow(
    row,
    id: id,
    clearParent: clearParent,
    zIndex: zIndex,
    x: bounds.left,
    y: bounds.top,
    width: bounds.width,
    height: bounds.height,
    ink: inkToBytes(moved),
    updatedAt: now,
  );
}

/// Nesneyi `pivot` etrafında oransal ölçekler.
PageObjectRow scaleRow(
  PageObjectRow row,
  double factor,
  Offset pivot, {
  int? now,
}) {
  if (row.kind == 'stroke' && row.ink != null) {
    final Float32List scaled = scaleInk(inkFromBytes(row.ink!), factor, pivot);
    final Rect bounds = inkBounds(scaled);
    return _copyRow(
      row,
      x: bounds.left,
      y: bounds.top,
      width: bounds.width,
      height: bounds.height,
      ink: inkToBytes(scaled),
      updatedAt: now,
    );
  }
  final Offset center = objectCenter(row);
  final Offset newCenter = pivot + (center - pivot) * factor;
  final double newW = row.width * factor;
  final double newH = row.height * factor;
  return _copyRow(
    row,
    x: newCenter.dx - newW / 2,
    y: newCenter.dy - newH / 2,
    width: newW,
    height: newH,
    updatedAt: now,
  );
}

/// Nesneyi kendi merkezi etrafında döndürür (derece).
PageObjectRow rotateRow(PageObjectRow row, double degrees, {int? now}) {
  final double next = ((row.rotation + degrees) % 360 + 360) % 360;
  return _copyRow(row, rotation: next, updatedAt: now);
}

/// Verilen ARGB'ye en yakın yapışkan not paleti anahtarı (renklendirme için).
String nearestStickyColorKey(int argb) {
  int distance(StickyColorOption option) {
    final int dr = ((argb >> 16) & 0xFF) - ((option.argb >> 16) & 0xFF);
    final int dg = ((argb >> 8) & 0xFF) - ((option.argb >> 8) & 0xFF);
    final int db = (argb & 0xFF) - (option.argb & 0xFF);
    return dr * dr + dg * dg + db * db;
  }

  StickyColorOption best = kStickyColorOptions.first;
  int bestDistance = distance(best);
  for (final StickyColorOption option in kStickyColorOptions.skip(1)) {
    final int d = distance(option);
    if (d < bestDistance) {
      best = option;
      bestDistance = d;
    }
  }
  return best.key;
}

/// Çizgi/şekil rengini değiştirir; diğer türlerde `color` varsa günceller.
PageObjectRow recolorRow(PageObjectRow row, int argb, {int? now}) {
  Map<String, dynamic> props;
  try {
    final Object? decoded = jsonDecode(row.props);
    props = decoded is Map
        ? decoded.map(
            (Object? k, Object? v) =>
                MapEntry<String, dynamic>(k.toString(), v),
          )
        : <String, dynamic>{};
  } catch (_) {
    props = <String, dynamic>{};
  }
  if (row.kind == 'sticky') {
    props['color'] = nearestStickyColorKey(argb);
  } else if (row.kind == 'shape' || props.containsKey('stroke_color')) {
    props['stroke_color'] = argb;
  } else {
    props['color'] = argb;
  }
  return _copyRow(row, props: jsonEncode(props), updatedAt: now);
}

/// Seçimi çoğaltmak/yapıştırmak için yeni kimlikli, kaydırılmış kopya.
PageObjectRow cloneRow(
  PageObjectRow row, {
  required String id,
  required int zIndex,
  Offset offset = Offset.zero,
  int? now,
}) {
  final PageObjectRow moved = translateRow(
    row,
    offset,
    id: id,
    zIndex: zIndex,
    clearParent: true,
    now: now,
  );
  return _copyRow(
    moved,
    id: id,
    clearParent: true,
    zIndex: zIndex,
    createdAt: now ?? moved.createdAt,
    updatedAt: now ?? moved.updatedAt,
  );
}

PageObjectRow rowWithUpdatedAt(PageObjectRow row, int now) {
  return _copyRow(row, updatedAt: now);
}
