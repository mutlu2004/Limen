import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import 'app_glyph_painter.dart';

export 'app_glyph_painter.dart';

/// Uygulamanın tek ikon kataloğu.
///
/// Tüm editör ve kitaplık ikonları burada toplanır. Varsayılan ağırlık
/// `PhosphorIconsLight` (ince çizgi, yuvarlak uç); dolu durumlar için yalnızca
/// birkaç `PhosphorIconsFill` varyantı kullanılır.
abstract final class AppIcons {
  static final Map<IconData, String> baharAssets = {
    arrowLeft: 'arrowLeft',
    book: 'book',
    bookmark: 'bookmark',
    check: 'check',
    checkCircle: 'checkCircle',
    chevronDown: 'chevronDown',
    dashboard: 'dashboard',
    delete: 'delete',
    eraser: 'eraser',
    errorOutline: 'errorOutline',
    fileMove: 'fileMove',
    folder: 'folder',
    folderPlus: 'folderPlus',
    highlighter: 'highlighter',
    home: 'home',
    image: 'image',
    laser: 'laser',
    lasso: 'lasso',
    menu: 'menu',
    more: 'more',
    pen: 'pen',
    pencil: 'pencil',
    redo: 'redo',
    restore: 'restore',
    ruler: 'ruler',
    search: 'search',
    settings: 'settings',
    shapes: 'shapes',
    share: 'share',
    sidebar: 'sidebar',
    star: 'star',
    starFilled: 'starFilled',
    stickyNote: 'stickyNote',
    tape: 'tape',
    text: 'text',
    undo: 'undo',
    dabEraser: 'strokeEraser',
    penNib: 'fountainPen',
    paintBrush: 'brushPen',
    stickers: 'sticker',
    microphone: 'mic',
    pageAdd: 'newPage',
    plus: 'newTab',
    close: 'closeTab',
    gridView: 'dashboard',
    pencilSimple: 'pencil',
  };

  static const String glyphFontFamily = 'AppGlyphs';
  static const int _tapeCode = 0xe001;
  static const int _lassoCode = 0xe002;
  static const int _dabEraserCode = 0xe003;
  static const int _portraitCode = 0xe004;

  // ---------------------------------------------------------------------------
  // Özel kırtasiye ikonları (CustomPainter — app_glyph_painter.dart)
  // ---------------------------------------------------------------------------
  static const IconData tape = IconData(_tapeCode, fontFamily: glyphFontFamily);
  static const IconData lasso = IconData(
    _lassoCode,
    fontFamily: glyphFontFamily,
  );
  static const IconData dabEraser = IconData(
    _dabEraserCode,
    fontFamily: glyphFontFamily,
  );
  static const IconData portrait = IconData(
    _portraitCode,
    fontFamily: glyphFontFamily,
  );

  // ---------------------------------------------------------------------------
  // Yazı / çizim araçları
  // ---------------------------------------------------------------------------
  static const IconData penNib = PhosphorIconsLight.penNib;
  static const IconData pen = PhosphorIconsLight.pen;
  static const IconData edit = penNib;
  static const IconData pencil = PhosphorIconsLight.pencil;
  static const IconData pencilSimple = PhosphorIconsLight.pencilSimple;
  static const IconData paintBrush = PhosphorIconsLight.paintBrush;
  static const IconData highlighter = PhosphorIconsLight.highlighter;
  static const IconData eraser = PhosphorIconsLight.eraser;
  static const IconData draw = paintBrush;
  static const IconData ruler = PhosphorIconsLight.ruler;
  static const IconData shapes = PhosphorIconsLight.shapes;
  static const IconData text = PhosphorIconsLight.textT;
  static const IconData textFields = PhosphorIconsLight.textAa;
  static const IconData magazine = PhosphorIconsLight.article;
  static const IconData stickers = PhosphorIconsLight.sticker;
  static const IconData stickyNote = PhosphorIconsLight.noteBlank;
  static const IconData notes = PhosphorIconsLight.note;
  static const IconData image = PhosphorIconsLight.image;
  static const IconData images = PhosphorIconsLight.images;
  static const IconData imageBroken = PhosphorIconsLight.imageBroken;
  static const IconData camera = PhosphorIconsLight.camera;
  static const IconData laser = PhosphorIconsLight.magicWand;
  static const IconData magicWand = PhosphorIconsLight.magicWand;
  static const IconData sparkle = PhosphorIconsLight.sparkle;
  static const IconData waveform = PhosphorIconsLight.waveform;
  static const IconData scribble = PhosphorIconsLight.scribbleLoop;
  static const IconData curve = PhosphorIconsLight.bezierCurve;
  static const IconData microphone = PhosphorIconsLight.microphone;
  static const IconData record = PhosphorIconsLight.record;
  static const IconData line = PhosphorIconsLight.minus;
  static const IconData lineSegment = PhosphorIconsLight.lineSegment;
  static const IconData waveSine = PhosphorIconsLight.waveSine;
  static const IconData connector = PhosphorIconsLight.arrowElbowRight;
  static const IconData triangle = PhosphorIconsLight.triangle;
  static const IconData diamond = PhosphorIconsLight.diamond;
  static const IconData hexagon = PhosphorIconsLight.hexagon;
  static const IconData circle = PhosphorIconsLight.circle;
  static const IconData square = PhosphorIconsLight.square;
  static const IconData crop = PhosphorIconsLight.crop;
  static const IconData landscape = PhosphorIconsLight.rectangle;
  static const IconData pdf = PhosphorIconsLight.filePdf;

  // ---------------------------------------------------------------------------
  // Üst çubuk / gezinme
  // ---------------------------------------------------------------------------
  static const IconData home = PhosphorIconsLight.house;
  static const IconData sidebar = PhosphorIconsLight.sidebarSimple;
  static const IconData viewSidebar = PhosphorIconsLight.sidebar;
  static const IconData search = PhosphorIconsLight.magnifyingGlass;
  static const IconData searchOff = PhosphorIconsLight.magnifyingGlassMinus;
  static const IconData zoomIn = PhosphorIconsLight.magnifyingGlassPlus;
  static const IconData zoomOut = PhosphorIconsLight.magnifyingGlassMinus;
  static const IconData undo = PhosphorIconsLight.arrowBendUpLeft;
  static const IconData redo = PhosphorIconsLight.arrowBendUpRight;
  static const IconData rotateLeft = PhosphorIconsLight.arrowCounterClockwise;
  static const IconData rotateRight = PhosphorIconsLight.arrowClockwise;
  static const IconData restore = PhosphorIconsLight.arrowCounterClockwise;
  static const IconData pageAdd = PhosphorIconsLight.filePlus;
  static const IconData share = PhosphorIconsLight.export;
  static const IconData more = PhosphorIconsLight.dotsThree;
  static const IconData menu = PhosphorIconsLight.list;
  static const IconData menuOpen = PhosphorIconsLight.sidebar;
  static const IconData close = PhosphorIconsLight.x;
  static const IconData plus = PhosphorIconsLight.plus;
  static const IconData minus = PhosphorIconsLight.minus;
  static const IconData check = PhosphorIconsLight.check;
  static const IconData arrowLeft = PhosphorIconsLight.arrowLeft;
  static const IconData arrowRight = PhosphorIconsLight.arrowRight;
  static const IconData arrowUp = PhosphorIconsLight.arrowUp;
  static const IconData arrowDown = PhosphorIconsLight.arrowDown;
  static const IconData caretDown = PhosphorIconsLight.caretDown;
  static const IconData caretRight = PhosphorIconsLight.caretRight;
  static const IconData expandMore = PhosphorIconsLight.caretDown;
  static const IconData chevronDown = PhosphorIconsLight.caretDown;
  static const IconData chevronUp = PhosphorIconsLight.caretUp;
  static const IconData chevronRight = PhosphorIconsLight.caretRight;

  // ---------------------------------------------------------------------------
  // Kitaplık / belgeler
  // ---------------------------------------------------------------------------
  static const IconData book = PhosphorIconsLight.bookOpen;
  static const IconData folder = PhosphorIconsLight.folder;
  static const IconData folderOpen = PhosphorIconsLight.folderOpen;
  static const IconData folderPlus = PhosphorIconsLight.folderPlus;
  static const IconData folderOff = PhosphorIconsLight.folderDashed;
  static const IconData description = PhosphorIconsLight.fileText;
  static const IconData dashboard = PhosphorIconsLight.squaresFour;
  static const IconData star = PhosphorIconsLight.star;
  static const IconData starFilled = PhosphorIconsFill.star;
  static const IconData bookmark = PhosphorIconsLight.bookmark;
  static const IconData bookmarkFilled = PhosphorIconsFill.bookmark;
  static const IconData bookmarkRemove = PhosphorIconsLight.bookmarkSimple;
  static const IconData layers = PhosphorIconsLight.stack;
  static const IconData layersClear = PhosphorIconsLight.stackMinus;
  static const IconData delete = PhosphorIconsLight.trash;
  static const IconData deleteForever = PhosphorIconsLight.trashSimple;
  static const IconData deleteSweep = PhosphorIconsLight.trash;
  static const IconData copy = PhosphorIconsLight.copy;
  static const IconData copyAll = PhosphorIconsLight.files;
  static const IconData cut = PhosphorIconsLight.scissors;
  static const IconData paste = PhosphorIconsLight.clipboard;
  static const IconData rename = pencilSimple;
  static const IconData editNote = PhosphorIconsLight.notePencil;
  static const IconData fileMove = PhosphorIconsLight.folderOpen;
  static const IconData openInNew = PhosphorIconsLight.arrowSquareOut;
  static const IconData uploadFile = PhosphorIconsLight.fileArrowUp;
  static const IconData download = PhosphorIconsLight.downloadSimple;
  static const IconData gridOn = PhosphorIconsLight.gridNine;
  static const IconData gridView = PhosphorIconsLight.gridFour;
  static const IconData findInPage = PhosphorIconsLight.fileMagnifyingGlass;
  static const IconData listBullets = PhosphorIconsLight.listBullets;
  static const IconData playlistRemove = PhosphorIconsLight.playlist;

  // ---------------------------------------------------------------------------
  // Menüler / ayarlar / durum
  // ---------------------------------------------------------------------------
  static const IconData settings = PhosphorIconsLight.gearSix;
  static const IconData tune = PhosphorIconsLight.sliders;
  static const IconData filter = PhosphorIconsLight.funnel;
  static const IconData filterList = PhosphorIconsLight.funnelSimple;
  static const IconData palette = PhosphorIconsLight.palette;
  static const IconData lock = PhosphorIconsLight.lock;
  static const IconData pin = PhosphorIconsLight.pushPinSimple;
  static const IconData pinFilled = PhosphorIconsFill.pushPinSimple;
  static const IconData flipToBack = PhosphorIconsLight.stackSimple;
  static const IconData flipToFront = PhosphorIconsLight.stack;
  static const IconData swapHorizontal = PhosphorIconsLight.arrowsLeftRight;
  static const IconData swapVertical = PhosphorIconsLight.arrowsDownUp;
  static const IconData help = PhosphorIconsLight.question;
  static const IconData info = PhosphorIconsLight.info;
  static const IconData errorOutline = PhosphorIconsLight.warningCircle;
  static const IconData checkCircle = PhosphorIconsLight.checkCircle;
  static const IconData verified = PhosphorIconsLight.sealCheck;
  static const IconData schedule = PhosphorIconsLight.clock;
  static const IconData hourglass = PhosphorIconsLight.hourglassMedium;
  static const IconData themeLight = PhosphorIconsLight.sun;
  static const IconData themeDark = PhosphorIconsLight.moon;
  static const IconData themeSystem = PhosphorIconsLight.circleHalf;
  static const IconData translate = PhosphorIconsLight.translate;
  static const IconData construction = PhosphorIconsLight.hammer;
  static const IconData lightning = PhosphorIconsLight.lightning;
  static const IconData offline = PhosphorIconsLight.lightningSlash;
  static const IconData prohibit = PhosphorIconsLight.prohibit;
  static const IconData cloud = PhosphorIconsLight.cloud;
  static const IconData fitScreen = PhosphorIconsLight.cornersOut;
  static const IconData screenRotation = PhosphorIconsLight.deviceRotate;

  // ---------------------------------------------------------------------------
  // Metin biçimlendirme
  // ---------------------------------------------------------------------------
  static const IconData bold = PhosphorIconsLight.textB;
  static const IconData italic = PhosphorIconsLight.textItalic;
  static const IconData underline = PhosphorIconsLight.textUnderline;
  static const IconData alignLeft = PhosphorIconsLight.textAlignLeft;
  static const IconData alignCenter = PhosphorIconsLight.textAlignCenter;
  static const IconData alignRight = PhosphorIconsLight.textAlignRight;

  /// Özel çizim gerektiren ikonlar için varlık eşlemesi.
  static AppGlyph? glyphFor(IconData? icon) {
    if (icon == null || icon.fontFamily != glyphFontFamily) return null;
    return switch (icon.codePoint) {
      _tapeCode => AppGlyph.tape,
      _lassoCode => AppGlyph.lasso,
      _dabEraserCode => AppGlyph.dabEraser,
      _ => null,
    };
  }

  /// 90° döndürülmüş dikdörtgen (dikey sayfa yönü) gerektiren özel durum.
  static bool isPortraitGlyph(IconData? icon) {
    return icon != null &&
        icon.fontFamily == glyphFontFamily &&
        icon.codePoint == _portraitCode;
  }
}

/// Katalogdaki ikonu tutarlı boyut/renkle çizen sarmalayıcı.
///
/// Phosphor ikonları `Icon` olarak, özel kırtasiye ikonları ise [AppGlyphPainter]
/// ile vektörel olarak çizilir. Böylece tüm widget'lar tek `IconData` sözleşmesi
/// üzerinden çalışmaya devam eder.
class AppIcon extends StatelessWidget {
  const AppIcon(
    this.icon, {
    super.key,
    this.size,
    this.color,
    this.semanticLabel,
    this.shadows,
  });

  final IconData? icon;
  final double? size;
  final Color? color;
  final String? semanticLabel;
  final List<Shadow>? shadows;

  @override
  Widget build(BuildContext context) {
    final double glyphSize = size ?? 24;
    final asset = AppIcons.baharAssets[icon];
    if (asset != null) {
      return Image.asset(
        'assets/bahar/$asset.png',
        width: glyphSize,
        height: glyphSize,
        filterQuality: FilterQuality.medium,
        semanticLabel: semanticLabel,
        excludeFromSemantics: semanticLabel == null,
      );
    }
    final AppGlyph? glyph = AppIcons.glyphFor(icon);
    if (glyph != null) {
      final Color resolved =
          color ?? IconTheme.of(context).color ?? const Color(0xFF1D1B1B);
      return Semantics(
        label: semanticLabel,
        child: ExcludeSemantics(
          child: SizedBox.square(
            dimension: glyphSize,
            child: CustomPaint(
              painter: AppGlyphPainter(glyph: glyph, color: resolved),
            ),
          ),
        ),
      );
    }
    if (AppIcons.isPortraitGlyph(icon)) {
      return RotatedBox(
        quarterTurns: 1,
        child: Icon(
          PhosphorIconsLight.rectangle,
          size: glyphSize,
          color: color,
          semanticLabel: semanticLabel,
          shadows: shadows,
        ),
      );
    }
    return Icon(
      icon,
      size: glyphSize,
      color: color,
      semanticLabel: semanticLabel,
      shadows: shadows,
    );
  }
}
