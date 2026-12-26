import 'dart:typed_data';
import 'dart:ui' show Canvas, Color, PictureRecorder;

import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/core/units/paper_units.dart';
import 'package:x_notebook/core/ink/ink_codec.dart';
import 'package:x_notebook/core/ink/pen_engine.dart';
import 'package:x_notebook/data/models/stroke_style.dart';
import 'package:x_notebook/features/editor/editor_state.dart';
import 'package:x_notebook/features/editor/ink_palette.dart';

void main() {
  group('PenType ve basınç modeli', () {
    double width(
      PenType type, {
      double pressure = 1.0,
      double sensitivity = 1.0,
    }) {
      return penWidthAt(
        type: type,
        baseWidth: 10,
        pressure: pressure,
        sensitivity: sensitivity,
        t: 0.5,
      );
    }

    test('Dolma kalem 0,3 ve 1,0 mm oranını korur', () {
      double stroke(double mm) => penWidthAt(
        type: PenType.fountain,
        baseWidth: mmToPageUnits(mm),
        pressure: 0.7,
        sensitivity: 1,
        t: 0.5,
      );
      expect(stroke(1) / stroke(0.3), closeTo(10 / 3, 0.001));
    });

    test('üç uç türü aynı basınçta farklı kalınlık üretir', () {
      final double ballpoint = width(PenType.ballpoint);
      final double fountain = width(PenType.fountain);
      final double brush = width(PenType.brush);
      expect(ballpoint, lessThan(fountain));
      expect(fountain, lessThan(brush));
      expect(brush, greaterThan(15));
      expect(ballpoint, lessThan(13));
    });

    test('basınç duyarlılığı %0 iken basınç kalınlığı değiştirmez', () {
      for (final PenType type in PenType.values) {
        expect(
          width(type, pressure: 0.1, sensitivity: 0),
          closeTo(width(type, pressure: 0.9, sensitivity: 0), 0.0001),
        );
      }
    });

    test('duyarlılık arttıkça basınç etkisi artar', () {
      final double low = width(PenType.brush, pressure: 0.2, sensitivity: 0.2);
      final double high = width(PenType.brush, pressure: 0.2, sensitivity: 0.9);
      expect(high, lessThan(low));
      final double lowTop = width(
        PenType.brush,
        pressure: 0.9,
        sensitivity: 0.2,
      );
      final double highTop = width(
        PenType.brush,
        pressure: 0.9,
        sensitivity: 0.9,
      );
      expect(highTop, greaterThan(lowTop));
    });

    test('uçlar incelir: başlangıç ve bitiş ortadan incedir', () {
      for (final PenType type in PenType.values) {
        double at(double t) => penWidthAt(
          type: type,
          baseWidth: 10,
          pressure: 0.5,
          sensitivity: 0.5,
          t: t,
        );
        expect(at(0), lessThan(at(0.5)), reason: '${type.name} başlangıç');
        expect(at(1), lessThan(at(0.5)), reason: '${type.name} bitiş');
      }
      final double brushTip = penWidthAt(
        type: PenType.brush,
        baseWidth: 10,
        pressure: 0.5,
        sensitivity: 0.5,
        t: 0,
      );
      final double ballpointTip = penWidthAt(
        type: PenType.ballpoint,
        baseWidth: 10,
        pressure: 0.5,
        sensitivity: 0.5,
        t: 0,
      );
      expect(brushTip, lessThan(ballpointTip));
    });

    test('PenType anahtarı ve etiketi gidiş-dönüş yapar', () {
      expect(PenType.fromKey('fountain'), PenType.fountain);
      expect(PenType.fromKey('ballpoint').label, 'Tükenmez Kalem');
      expect(PenType.fromKey('brush').label, 'Fırça Uçlu Kalem');
      expect(PenType.fromKey('bilinmeyen'), PenType.brush);
      expect(PenType.fountain.label, 'Dolma Kalem');
    });
  });

  group('Çizgi stabilizasyonu', () {
    test('stabilizasyon %0 ham noktayı döndürür', () {
      const Offset previous = Offset(10, 10);
      const Offset raw = Offset(30, 40);
      expect(
        stabilizeInkPoint(previous: previous, raw: raw, stabilization: 0),
        raw,
      );
    });

    test('stabilizasyon arttıkça nokta önceki konuma daha yakın kalır', () {
      const Offset previous = Offset(0, 0);
      const Offset raw = Offset(100, 0);
      final Offset half = stabilizeInkPoint(
        previous: previous,
        raw: raw,
        stabilization: 0.5,
      );
      final Offset full = stabilizeInkPoint(
        previous: previous,
        raw: raw,
        stabilization: 1.0,
      );
      expect(half.dx, closeTo(57.5, 0.001));
      expect(full.dx, closeTo(15.0, 0.001));
      expect(full.dx, lessThan(half.dx));
    });

    test('tekrarlı yumuşatma hedefe yaklaşır ama anında sıçramaz', () {
      Offset current = Offset.zero;
      const Offset target = Offset(40, 0);
      for (int i = 0; i < 40; i++) {
        current = stabilizeInkPoint(
          previous: current,
          raw: target,
          stabilization: 0.8,
        );
      }
      expect(current.dx, closeTo(40, 0.2));
      final Offset first = stabilizeInkPoint(
        previous: Offset.zero,
        raw: target,
        stabilization: 0.8,
      );
      expect(first.dx, lessThan(40));
    });
  });

  group('Basınçlı çizim motoru', () {
    test('paintPressureStroke tek nokta ve boş listede güvenli çalışır', () {
      final PictureRecorder recorder = PictureRecorder();
      final Canvas canvas = Canvas(recorder);
      paintPressureStroke(
        canvas,
        const <double>[],
        type: PenType.brush,
        baseWidth: 8,
        sensitivity: 1,
        color: const Color(0xFF000000),
      );
      paintPressureStroke(
        canvas,
        <double>[12, 24, 0.8, 0],
        type: PenType.fountain,
        baseWidth: 8,
        sensitivity: 1,
        color: const Color(0xFF000000),
      );
      expect(recorder.endRecording(), isNotNull);
    });

    test('StrokeStyle yeni kalem alanlarını JSON ile korur', () {
      const StrokeStyle style = StrokeStyle(
        tool: 'pen',
        color: 0xFF1B1B1B,
        width: 4,
        penType: 'fountain',
        pressureSensitivity: 0.75,
        stabilization: 0.25,
      );
      final Map<String, dynamic> json = style.toJson();
      expect(json['pen_type'], 'fountain');
      expect(json['pressure_sensitivity'], 0.75);
      expect(json['stabilization'], 0.25);
      final StrokeStyle decoded = StrokeStyle.fromJson(json);
      expect(decoded.penType, 'fountain');
      expect(decoded.pressureSensitivity, 0.75);
      expect(decoded.stabilization, 0.25);
      // Eski kayıtlar (alanlar yok) null kalır.
      final StrokeStyle legacy = StrokeStyle.fromJson(<String, dynamic>{
        'tool': 'pen',
        'color': 0xFF1B1B1B,
        'width': 4.0,
      });
      expect(legacy.penType, isNull);
      expect(legacy.pressureSensitivity, isNull);
      expect(legacy.stabilization, isNull);
      expect(legacy.toJson().containsKey('pen_type'), isFalse);
    });

    test('ink codec dörtlüleri basıncı korur', () {
      final Float32List ink = encodeInkPoints(const <InkPoint>[
        InkPoint(x: 1, y: 2, pressure: 0.25, tMs: 0),
        InkPoint(x: 3, y: 4, pressure: 0.9, tMs: 16),
      ]);
      final List<InkPoint> decoded = decodeInkPoints(
        inkFromBytes(inkToBytes(ink)),
      );
      expect(decoded.length, 2);
      expect(decoded.last.pressure, closeTo(0.9, 0.0001));
    });
  });

  group('Silgi yarıçapı', () {
    test('mod ve boyut çarpanına göre yarıçap ölçeklenir', () {
      expect(
        effectiveEraserRadius(EraserMode.precision),
        InkPalette.eraserRadius,
      );
      expect(
        effectiveEraserRadius(EraserMode.standard),
        closeTo(InkPalette.eraserRadius * 2.2, 0.001),
      );
      expect(
        effectiveEraserRadius(EraserMode.standard, scale: 1.6),
        closeTo(InkPalette.eraserRadius * 2.2 * 1.6, 0.001),
      );
      expect(
        effectiveEraserRadius(EraserMode.dab, scale: 0.6),
        lessThan(effectiveEraserRadius(EraserMode.precision)),
      );
    });

    test('varsayılan kalem durumu referans değerlerini taşır', () {
      const EditorState state = EditorState();
      expect(state.penType, PenType.brush);
      expect(state.pressureSensitivity, 0.5);
      expect(state.penStabilization, 0.0);
      expect(state.eraserScale, 1.0);
      expect(state.eraserAutoDeselect, isFalse);
      expect(state.tapeWidth, InkPalette.tapeDefaultWidth);
      expect(InkPalette.eraserScales.length, 3);
      expect(state.copyWith(pressureSensitivity: 0.9).pressureSensitivity, 0.9);
    });
  });
}
