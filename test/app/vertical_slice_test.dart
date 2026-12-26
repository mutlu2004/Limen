import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/app/app.dart';
import 'package:x_notebook/app/providers.dart';
import 'package:x_notebook/core/ink/ink_codec.dart';
import 'package:x_notebook/data/database/app_database.dart';
import 'package:x_notebook/data/models/library_models.dart';
import 'package:x_notebook/data/repositories/document_repository.dart';
import 'package:x_notebook/features/editor/ink_painter.dart';

import '../support/test_database.dart';
import '../support/test_fonts.dart';

final int fixedNowMs = DateTime(2026, 12, 23, 22, 41).millisecondsSinceEpoch;

Future<void> pumpXApp(WidgetTester tester, AppDatabase db, {Size? size}) async {
  await loadTestFonts();
  if (size != null) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }
  await tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => fixedNowMs),
      ],
      child: const XNotebookApp(resumeOnLaunch: false),
    ),
  );
  await pumpUi(tester);
}

Future<void> disposeXApp(WidgetTester tester, AppDatabase db) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await db.close();
  await tester.pump(const Duration(milliseconds: 10));
}

Future<void> pumpUntil(
  WidgetTester tester,
  Future<bool> Function() condition, {
  int maxFrames = 100,
  String reason = 'koşul sağlanmadı',
}) async {
  for (int i = 0; i < maxFrames; i++) {
    if (await condition()) {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      return;
    }
    await tester.pump(const Duration(milliseconds: 25));
  }
  fail('Zaman aşımı: $reason');
}

void main() {
  testWidgets(
    'dikey dilim: aç → defter oluştur → kalemle yaz → sil → geri al → kapat → geri aç',
    (WidgetTester tester) async {
      final AppDatabase db = createMemoryDatabase();
      addTearDown(() async {
        try {
          await db.close();
        } catch (_) {}
      });
      await pumpXApp(tester, db, size: const Size(1440, 900));

      expect(find.text('Belgeler'), findsWidgets);
      expect(find.text('İlk defterin hazır'), findsOneWidget);

      // S07: Escape menüyü kapatır.
      await tester.tap(find.text('Yeni not'));
      await pumpUi(tester);
      expect(find.text('Yeni ne oluşturulsun?'), findsOneWidget);
      expect(find.text('Not Defteri'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await pumpUi(tester);
      expect(find.text('Yeni ne oluşturulsun?'), findsNothing);
      expect(tester.takeException(), isNull);

      // S07 → S08
      await tester.tap(find.text('Yeni not'));
      await pumpUi(tester);
      await tester.tap(find.text('Not Defteri'));
      await pumpUi(tester, frames: 12);
      expect(find.text('Yeni not defteri'), findsOneWidget);
      expect(find.text('Kareli kağıt'), findsWidgets);

      final Finder titleField = find.descendant(
        of: find.byKey(const ValueKey<String>('notebook-title-field')),
        matching: find.byType(TextField),
      );
      expect(titleField, findsOneWidget);
      await tester.enterText(titleField, 'Fizik Notları');
      await pumpUi(tester);
      await tester.tap(find.text('Oluştur'));
      await pumpUi(tester, frames: 12);
      await pumpUntil(
        tester,
        () async => find
            .byKey(const ValueKey<String>('ink-canvas'))
            .evaluate()
            .isNotEmpty,
        reason: 'editör açılmadı',
      );

      expect(find.text('Fizik Notları'), findsWidgets);
      await pumpUntil(
        tester,
        () async => (await db.select(db.pages).get()).length == 1,
        reason: 'sayfa oluşmadı',
      );
      final List<DocumentRow> createdDocs = await db.select(db.documents).get();
      expect(createdDocs.length, 1);
      expect(createdDocs.single.title, 'Fizik Notları');
      final PageRow page = (await db.select(db.pages).get()).single;

      // Kalemle çizgi çiz (stylus).
      final Finder canvasFinder = find.byKey(
        const ValueKey<String>('ink-canvas'),
      );
      final Rect canvasRect = tester.getRect(canvasFinder);
      final Offset start = Offset(
        canvasRect.left + canvasRect.width * 0.25,
        canvasRect.top + 120,
      );
      final Offset end = Offset(
        canvasRect.left + canvasRect.width * 0.75,
        canvasRect.top + 180,
      );
      final TestGesture pen = await tester.startGesture(
        start,
        kind: PointerDeviceKind.stylus,
      );
      for (int i = 1; i <= 8; i++) {
        await pen.moveTo(Offset.lerp(start, end, i / 8)!);
        await tester.pump(const Duration(milliseconds: 16));
      }
      await pen.up();
      await pumpUi(tester);
      await pumpUntil(
        tester,
        () async => (await db.select(db.pageObjects).get()).length == 1,
        reason: 'çizgi kaydedilmedi',
      );
      final PageObjectRow saved =
          (await db.select(db.pageObjects).get()).single;
      expect(saved.kind, 'stroke');
      expect(saved.pageId, page.id);
      expect(saved.ink, isNotNull);
      expect(decodeInkPoints(inkFromBytes(saved.ink!)).length, greaterThan(2));
      expect(tester.takeException(), isNull);

      // Geri al → veritabanı boş; ileri al → geri gelir.
      await tester.tap(find.byTooltip('Geri al'));
      await pumpUntil(
        tester,
        () async => (await db.select(db.pageObjects).get()).isEmpty,
        reason: 'geri alınmadı',
      );
      await tester.tap(find.byTooltip('İleri al'));
      await pumpUntil(
        tester,
        () async => (await db.select(db.pageObjects).get()).length == 1,
        reason: 'ileri alınmadı',
      );

      // Silgi (tüm çizgi) ve geri al.
      await tester.longPress(find.byTooltip('Silgi'));
      await pumpUi(tester);
      expect(find.text('Tüm çizgi'), findsOneWidget);
      await tester.tap(find.text('Tüm çizgi'));
      await pumpUi(tester);
      final TestGesture eraser = await tester.startGesture(
        Offset(canvasRect.center.dx, canvasRect.top + 90),
        kind: PointerDeviceKind.stylus,
      );
      for (int i = 1; i <= 6; i++) {
        await eraser.moveTo(
          Offset(canvasRect.center.dx, canvasRect.top + 90 + i * 25),
        );
        await tester.pump(const Duration(milliseconds: 16));
      }
      await eraser.up();
      await pumpUi(tester);
      await pumpUntil(
        tester,
        () async => (await db.select(db.pageObjects).get()).isEmpty,
        reason: 'silgi çizgiyi silmedi',
      );
      await tester.tap(find.byTooltip('Geri al'));
      await pumpUntil(
        tester,
        () async => (await db.select(db.pageObjects).get()).length == 1,
        reason: 'silme geri alınmadı',
      );
      await tester.tap(find.byTooltip('Kalem'));
      await pumpUi(tester);

      // Kitaplığa dön: kart görünür.
      await tester.tap(find.byTooltip('Kitaplığa dön'));
      await pumpUi(tester, frames: 12);
      expect(find.text('Belgeler'), findsWidgets);
      expect(
        find.byKey(ValueKey<String>('doc-card-${createdDocs.single.id}')),
        findsOneWidget,
      );
      expect(find.text('23 Ara 2026 / ÖS 10:41'), findsOneWidget);

      // Uygulamayı yeniden başlat (aynı veritabanı): defter ve çizgi yerinde.
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await pumpXApp(tester, db);
      expect(find.text('Belgeler'), findsWidgets);
      final Finder card = find.byKey(
        ValueKey<String>('doc-card-${createdDocs.single.id}'),
      );
      expect(card, findsOneWidget);
      await tester.tap(card);
      await pumpUntil(
        tester,
        () async => find
            .byKey(const ValueKey<String>('ink-canvas'))
            .evaluate()
            .isNotEmpty,
        reason: 'yeniden açılan editör gelmedi',
      );
      await pumpUntil(tester, () async {
        final Finder layer = find.byKey(
          const ValueKey<String>('committed-ink-layer'),
        );
        if (layer.evaluate().isEmpty) return false;
        final CustomPaint paint = tester.widget<CustomPaint>(layer);
        final CommittedInkPainter? painter =
            paint.painter as CommittedInkPainter?;
        return painter != null && painter.objects.length == 1;
      }, reason: 'kaydedilmiş çizgi çizilmedi');
      final CustomPaint committedPaint = tester.widget<CustomPaint>(
        find.byKey(const ValueKey<String>('committed-ink-layer')),
      );
      final CommittedInkPainter painter =
          committedPaint.painter! as CommittedInkPainter;
      expect(painter.objects.length, 1);
      expect(painter.objects.single.id, saved.id);
      expect(tester.takeException(), isNull);
      await disposeXApp(tester, db);
    },
  );

  testWidgets('390 px dar düzen: kitaplık, şablon seçici ve editör taşmaz', (
    WidgetTester tester,
  ) async {
    final AppDatabase db = createMemoryDatabase();
    addTearDown(() async {
      try {
        await db.close();
      } catch (_) {}
    });
    await DocumentRepository(db, clock: () => fixedNowMs).createNotebook(
      const CreateNotebookInput(
        title: 'Çok Uzun Bir Not Defteri Başlığı Deneme Amaçlı Yazıldı 12345',
      ),
    );
    await pumpXApp(tester, db, size: const Size(390, 844));
    expect(find.text('Belgeler'), findsWidgets);
    expect(tester.takeException(), isNull);

    // Yeni menü + şablon seçici dar düzende açılır.
    await tester.tap(find.text('Yeni'));
    await pumpUi(tester);
    expect(find.text('Yeni ne oluşturulsun?'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Not Defteri'));
    await pumpUi(tester, frames: 12);
    expect(find.text('Yeni not defteri'), findsOneWidget);
    expect(find.text('Oluştur'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('İptal'));
    await pumpUi(tester, frames: 12);
    expect(find.text('Belgeler'), findsWidgets);

    // Uzun başlıklı kart ve editör.
    final DocumentRow doc = (await db.select(db.documents).get()).single;
    final Finder card = find.byKey(ValueKey<String>('doc-card-${doc.id}'));
    expect(card, findsOneWidget);
    await tester.tap(card);
    await pumpUntil(
      tester,
      () async => find
          .byKey(const ValueKey<String>('ink-canvas'))
          .evaluate()
          .isNotEmpty,
      reason: 'dar düzende editör açılmadı',
    );
    await pumpUi(tester, frames: 8);
    expect(find.byKey(const ValueKey<String>('ink-canvas')), findsOneWidget);
    expect(
      find.text('Kalem'),
      findsNothing,
    ); // yalnız tooltip; görünür metin değil
    expect(tester.takeException(), isNull);

    // Dar ekranda çizgi çizilebilir.
    final Rect canvasRect = tester.getRect(
      find.byKey(const ValueKey<String>('ink-canvas')),
    );
    final TestGesture pen = await tester.startGesture(
      Offset(canvasRect.left + 40, canvasRect.top + 60),
      kind: PointerDeviceKind.stylus,
    );
    await pen.moveTo(Offset(canvasRect.left + 140, canvasRect.top + 120));
    await tester.pump(const Duration(milliseconds: 16));
    await pen.up();
    await pumpUi(tester);
    await pumpUntil(
      tester,
      () async => (await db.select(db.pageObjects).get()).length == 1,
      reason: 'dar düzende çizgi kaydedilmedi',
    );
    expect(tester.takeException(), isNull);
    await disposeXApp(tester, db);
  });
}
