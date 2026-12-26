import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' show Offset, Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/core/ids/id_generator.dart';
import 'package:x_notebook/core/ink/ink_codec.dart';
import 'package:x_notebook/core/ink/ink_eraser.dart';
import 'package:x_notebook/core/text/turkish.dart';
import 'package:x_notebook/core/time/turkish_date_format.dart';
import 'package:x_notebook/data/database/schema_splitter.dart';
import 'package:x_notebook/data/models/stroke_style.dart';

void main() {
  group('UUIDv7', () {
    test('RFC 9562 biçimi, sürüm ve varyant bitleri doğru', () {
      final String id = uuidV7(
        now: DateTime.utc(2026, 12, 23, 10, 41),
        random: Random(7),
      );
      expect(
        RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ).hasMatch(id),
        isTrue,
      );
    });

    test('zaman sıralıdır (ilk 48 bit)', () {
      final Random random = Random(3);
      final String early = uuidV7(
        now: DateTime.utc(2026, 1, 1),
        random: random,
      );
      final String late = uuidV7(now: DateTime.utc(2026, 1, 2), random: random);
      expect(early.compareTo(late), lessThan(0));
      expect(early.substring(0, 8), isNot(late.substring(0, 8)));
    });
  });

  group('Türkçe metin ve tarih', () {
    test('foldTurkish/upperTurkish İ,I,ı,i eşlemesini doğru yapar', () {
      expect(foldTurkish('İSTANBUL IŞIK'), 'istanbul ışık');
      expect(upperTurkish('istanbul ışık'), 'İSTANBUL IŞIK');
      expect(foldTurkish('Kareli Kağıt'), 'kareli kağıt');
    });

    test('formatTurkishTimestamp ÖÖ/ÖS ve 12 saat biçimi', () {
      final int evening = DateTime(2026, 12, 23, 22, 41).millisecondsSinceEpoch;
      expect(formatTurkishTimestamp(evening), '23 Ara 2026 / ÖS 10:41');
      final int morning = DateTime(2026, 12, 23, 9, 5).millisecondsSinceEpoch;
      expect(formatTurkishTimestamp(morning), '23 Ara 2026 / ÖÖ 9:05');
      final int noon = DateTime(2026, 12, 23, 12, 0).millisecondsSinceEpoch;
      expect(formatTurkishTimestamp(noon), '23 Ara 2026 / ÖS 12:00');
    });
  });

  group('Mürekkep kodek', () {
    test('noktaları little-endian float32 dörtlülerine yazar ve geri okur', () {
      final Float32List ink = encodeInkPoints(const <InkPoint>[
        InkPoint(x: 1.0, y: 2.0, pressure: 0.5, tMs: 10),
        InkPoint(x: 3.0, y: 4.5, pressure: 0.75, tMs: 25),
      ]);
      expect(ink.length, 8);
      final Uint8List bytes = inkToBytes(ink);
      expect(bytes.length, 32);
      // 1.0f little-endian: 00 00 80 3F
      expect(bytes.sublist(0, 4), <int>[0x00, 0x00, 0x80, 0x3F]);
      final Float32List decoded = inkFromBytes(bytes);
      expect(decoded.length, 8);
      final List<InkPoint> points = decodeInkPoints(decoded);
      expect(points.length, 2);
      expect(points[0].x, closeTo(1.0, 1e-6));
      expect(points[0].y, closeTo(2.0, 1e-6));
      expect(points[0].pressure, closeTo(0.5, 1e-6));
      expect(points[0].tMs, closeTo(10, 1e-3));
      expect(points[1].x, closeTo(3.0, 1e-6));
      expect(points[1].y, closeTo(4.5, 1e-6));
    });

    test('inkBounds sınır kutusunu hesaplar', () {
      final Float32List ink = encodeInkPoints(const <InkPoint>[
        InkPoint(x: 10, y: 20, pressure: 1, tMs: 0),
        InkPoint(x: 4, y: 50, pressure: 1, tMs: 1),
        InkPoint(x: 30, y: 5, pressure: 1, tMs: 2),
      ]);
      final rect = inkBounds(ink);
      expect(rect.left, 4);
      expect(rect.top, 5);
      expect(rect.right, 30);
      expect(rect.bottom, 50);
      expect(inkBounds(Float32List(0)), Rect.zero);
    });
  });

  group('Silgi geometrisi', () {
    Float32List horizontalInk() {
      return encodeInkPoints(
        List<InkPoint>.generate(
          41,
          (int i) =>
              InkPoint(x: i * 2.5, y: 50, pressure: 1, tMs: i.toDouble()),
        ),
      );
    }

    test('pointNearPath ve inkNearPath yakınlığı doğru ölçer', () {
      expect(
        pointNearPath(const Offset(50, 55), const <Offset>[Offset(50, 50)], 6),
        isTrue,
      );
      expect(
        pointNearPath(const Offset(50, 57), const <Offset>[Offset(50, 50)], 6),
        isFalse,
      );
      final Float32List ink = horizontalInk();
      expect(
        inkNearPath(ink, const <Offset>[Offset(50, 10), Offset(50, 100)], 5),
        isTrue,
      );
      expect(
        inkNearPath(ink, const <Offset>[Offset(50, 90), Offset(50, 100)], 5),
        isFalse,
      );
    });

    test('splitInkByEraser ortadan bölünce iki parça döndürür', () {
      final Float32List ink = horizontalInk();
      final List<Float32List>? pieces = splitInkByEraser(ink, const <Offset>[
        Offset(50, 40),
        Offset(50, 60),
      ], 5);
      expect(pieces, isNotNull);
      expect(pieces!.length, 2);
      for (final Float32List piece in pieces) {
        for (final InkPoint point in decodeInkPoints(piece)) {
          final double distance = (point.x - 50).abs();
          expect(distance, greaterThanOrEqualTo(4.5));
        }
      }
      expect(
        splitInkByEraser(ink, const <Offset>[
          Offset(50, 90),
          Offset(50, 100),
        ], 5),
        isNull,
      );
    });
  });

  group('StrokeStyle JSON', () {
    test('gidiş-dönüş alanları korur', () {
      const StrokeStyle style = StrokeStyle(
        tool: 'pen',
        color: 0xFF1F3A68,
        width: 7,
        opacity: 0.9,
        pattern: 'solid',
        preset: 'dolma',
      );
      final StrokeStyle decoded = StrokeStyle.fromJson(style.toJson());
      expect(decoded.tool, 'pen');
      expect(decoded.color, 0xFF1F3A68);
      expect(decoded.width, 7);
      expect(decoded.opacity, 0.9);
      expect(decoded.pattern, 'solid');
      expect(decoded.preset, 'dolma');
    });
  });

  group('schema.sql ayrıştırma', () {
    test('tetikleyici gövdesi tek ifade kalır, tüm tablolar bulunur', () {
      final String schema = File('replica/schema.sql').readAsStringSync();
      final List<String> statements = splitSqlStatements(schema);
      final String joined = statements.join('\n');
      expect(
        statements
            .where((String s) => s.toUpperCase().contains('CREATE TABLE'))
            .length,
        10,
      );
      expect(
        statements
            .where(
              (String s) => s.toUpperCase().contains('CREATE VIRTUAL TABLE'),
            )
            .length,
        1,
      );
      expect(
        statements
            .where((String s) => s.toUpperCase().contains('CREATE VIEW'))
            .length,
        2,
      );
      expect(
        statements
            .where((String s) => s.toUpperCase().contains('CREATE TRIGGER'))
            .length,
        1,
      );
      expect(
        joined,
        contains('DELETE FROM page_search WHERE page_id = OLD.id;'),
      );
      for (final String table in <String>[
        'templates',
        'media_files',
        'folders',
        'documents',
        'pages',
        'page_objects',
        'outline_entries',
        'recordings',
        'open_tabs',
        'app_settings',
      ]) {
        expect(joined, contains('CREATE TABLE $table'));
      }
      expect(joined, contains('CREATE VIRTUAL TABLE page_search'));
    });
  });
}
