import 'package:flutter/material.dart';

import 'app_tokens.dart';
import 'primitives.dart';
import '../design_system/app_icons.dart';

/// Tasarım sistemi vitrini — ekranlardan önce tek izole sayfa.
///
/// `flutter run -t lib/design_system/preview_main.dart` ile açılır.
/// Buradaki amaç bir ekranı kopyalamak değil; token ve primitiflerin açık/koyu
/// temada, dar/geniş düzende ve etkileşimli durumlarda doğru çalıştığını görmek.
class DesignSystemPage extends StatefulWidget {
  const DesignSystemPage({
    super.key,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  State<DesignSystemPage> createState() => _DesignSystemPageState();
}

class _DesignSystemPageState extends State<DesignSystemPage> {
  final TextEditingController _searchController = TextEditingController();

  bool _favorite = true;
  bool _cardSelected = false;
  bool _resume = true;
  bool _align = false;
  String _insertPosition = 'after';
  bool _portrait = true;
  int _activeTool = 1;
  int _railIndex = 0;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _notify(String message) {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message, style: AppTypography.sm.copyWith(color: context.palette.surfaceRaised)),
          backgroundColor: context.palette.text,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.md)),
          margin: const EdgeInsets.all(AppSpacing.lg),
        ),
      );
  }

  Future<void> _openModal() {
    bool portrait = true;
    bool resume = true;
    return showAppModal<void>(
      context,
      builder: (BuildContext ctx) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setModalState) {
            final AppPalette p = ctx.palette;
            return AppModalSurface(
              title: 'Yeni not defteri',
              subtitle: 'Kapak, kâğıt ve yön seçimini sonradan değiştirebilirsin.',
              onClose: () => Navigator.of(ctx).pop(),
              actions: <Widget>[
                AppButton(
                  label: 'Vazgeç',
                  variant: AppButtonVariant.secondary,
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
                AppButton(
                  label: 'Oluştur',
                  icon: AppIcons.check,
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _notify('Defter oluşturma akışına hazır.');
                  },
                ),
              ],
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Önizleme',
                    style: AppTypography.sm.copyWith(color: p.textMuted, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const AppCoverPreview(),
                      const SizedBox(width: AppSpacing.xl),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text('Sayfa düzeni', style: AppTypography.body.copyWith(color: p.text, fontWeight: FontWeight.w600)),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'Kareli kâğıt, sıcak krem tonu ve ince çizgilerle yazmaya hazır gelir.',
                              style: AppTypography.sm.copyWith(fontWeight: FontWeight.w400, color: p.textMuted),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            AppToggleRow(
                              title: 'Kaldığım yerden aç',
                              description: 'Uygulama açılırken son çalışılan sayfaya dön.',
                              value: resume,
                              onChanged: (bool v) => setModalState(() => resume = v),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppSegmentedControl<bool>(
                    semanticLabel: 'Sayfa yönü',
                    segments: const <AppSegment<bool>>[
                      AppSegment<bool>(value: true, label: 'Dikey', icon: AppIcons.portrait),
                      AppSegment<bool>(value: false, label: 'Yatay', icon: AppIcons.landscape),
                    ],
                    selected: portrait,
                    onChanged: (bool v) => setModalState(() => portrait = v),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openDrawer() {
    return showAppSideDrawer<void>(
      context,
      builder: (BuildContext ctx) {
        return SizedBox(
          height: MediaQuery.sizeOf(ctx).height,
          child: AppSideDrawer(
            title: 'Çalışma alanı',
            onClose: () => Navigator.of(ctx).pop(),
            footer: AppButton(
              label: 'Paneli kapat',
              variant: AppButtonVariant.secondary,
              fullWidth: true,
              onPressed: () => Navigator.of(ctx).pop(),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: ctx.palette.accentSoft,
                      child: Text(
                        'X',
                        style: AppTypography.lg.copyWith(color: ctx.palette.accent),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('Yerel profil', style: AppTypography.body.copyWith(color: ctx.palette.text, fontWeight: FontWeight.w600)),
                          Text('Yalnızca bu cihaz', style: AppTypography.sm.copyWith(fontWeight: FontWeight.w400, color: ctx.palette.textMuted)),
                        ],
                      ),
                    ),
                    const AppBadge(label: 'Çevrimdışı', tone: AppBadgeTone.success),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Divider(height: 1, color: ctx.palette.border),
                const SizedBox(height: AppSpacing.sm),
                const AppMenuSectionLabel('Görünüm'),
                AppMenuRow(
                  icon: AppIcons.palette,
                  label: 'Tema',
                  subtitle: 'Açık, koyu veya cihaz ayarı',
                  trailingText: widget.themeMode == ThemeMode.dark ? 'Koyu' : (widget.themeMode == ThemeMode.light ? 'Açık' : 'Sistem'),
                  showChevron: true,
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _notify('Tema seçimi üstteki denetimden değiştirilebilir.');
                  },
                ),
                AppMenuRow(
                  icon: AppIcons.description,
                  label: 'Varsayılan sayfa düzeni',
                  subtitle: 'Yeni defterlerde kullanılacak şablon',
                  showChevron: true,
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _notify('Şablon seçici ekranı sonraki adımda bağlanır.');
                  },
                ),
                const SizedBox(height: AppSpacing.xs),
                const AppToggleRow(
                  title: 'Kaldığım yerden aç',
                  description: 'Son çalışılan sayfayla devam et.',
                  value: true,
                  onChanged: null,
                ),
                const SizedBox(height: AppSpacing.lg),
                const AppMenuSectionLabel('Veri'),
                AppMenuRow(
                  icon: AppIcons.delete,
                  label: 'Çöp kutusu',
                  subtitle: 'Silinen öğeleri geri al veya kalıcı olarak kaldır',
                  tone: AppIconTone.danger,
                  showChevron: true,
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _notify('Çöp kutusu kitaplık rayından açılır.');
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1320),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.xl, AppSpacing.xl, AppSpacing.giant),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _Header(
                    themeMode: widget.themeMode,
                    onThemeModeChanged: widget.onThemeModeChanged,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  LayoutBuilder(
                    builder: (BuildContext context, BoxConstraints constraints) {
                      final double available = constraints.maxWidth;
                      final bool wide = available >= 1040;
                      const double gap = AppSpacing.xl;
                      final double column = wide ? (available - gap) / 2 : available;

                      return Wrap(
                        spacing: gap,
                        runSpacing: gap,
                        children: <Widget>[
                          SizedBox(
                            width: available,
                            child: _Section(
                              title: 'Renk rolleri',
                              note: 'Ölçülen nötrler ve işlevsel vurgu; açık ve koyu tema aynı adları paylaşır.',
                              child: _SwatchGrid(palette: p),
                            ),
                          ),
                          SizedBox(
                            width: column,
                            child: const _Section(
                              title: 'Tipografi',
                              note: 'Inter · 12 / 14 / 16 / 20 / 28 / 40 · satır yüksekliği px cinsinden.',
                              child: _TypeSpecimen(),
                            ),
                          ),
                          SizedBox(
                            width: column,
                            child: _Section(
                              title: 'Düğmeler ve ikon düğmeleri',
                              note: 'Pill form, 48 px dokunma hedefi, görünür odak halkası; yükleme etiketi korunur.',
                              child: _ButtonsShowcase(
                                activeTool: _activeTool,
                                onTool: (int index) => setState(() => _activeTool = index),
                              ),
                            ),
                          ),
                          SizedBox(
                            width: available,
                            child: _Section(
                              title: 'Form ve seçim',
                              note: 'Arama, segment, anahtar ve rozetler tek ortak ölçekten beslenir.',
                              child: _FormShowcase(
                                controller: _searchController,
                                insertPosition: _insertPosition,
                                onInsertChanged: (String v) => setState(() => _insertPosition = v),
                                portrait: _portrait,
                                onPortraitChanged: (bool v) => setState(() => _portrait = v),
                                resume: _resume,
                                onResumeChanged: (bool v) => setState(() => _resume = v),
                                align: _align,
                                onAlignChanged: (bool v) => setState(() => _align = v),
                              ),
                            ),
                          ),
                          SizedBox(
                            width: column,
                            child: _Section(
                              title: 'Menüler ve katmanlar',
                              note: 'Popover 24 px köşe, 1 px kenar ve yumuşak gölge kullanır. Escape / dışarı dokunma kapatır.',
                              child: _MenusShowcase(
                                onOpenModal: _openModal,
                                onOpenDrawer: _openDrawer,
                                onAction: _notify,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: column,
                            child: _Section(
                              title: 'Boş durum ve geri bildirim',
                              note: 'İkon, başlık ve tek cümlelik yönlendirme; süs değil çıkış yolu sunar.',
                              child: _EmptyShowcase(
                                palette: p,
                                onAction: () => _notify('Kitaplık görünümüne dönüldü.'),
                              ),
                            ),
                          ),
                          SizedBox(
                            width: available,
                            child: _Section(
                              title: 'Kitaplık parçaları',
                              note: '240 px ray, 124 px belge sütunu, 112×148 kapak; seçili kart mavi yüzey ve çerçeve alır.',
                              child: _LibraryShowcase(
                                railIndex: _railIndex,
                                favorite: _favorite,
                                selected: _cardSelected,
                                onRail: (int index) => setState(() => _railIndex = index),
                                onFavorite: () => setState(() => _favorite = !_favorite),
                                onSelected: () => setState(() => _cardSelected = !_cardSelected),
                                onAction: _notify,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: available,
                            child: _Section(
                              title: 'Editör kromu ve tuval',
                              note: '48 px sekme + 48 px araç çubuğu; aktif araç açık yüzeyle işaretlenir, tuval kâğıdı korunur.',
                              child: _EditorShowcase(
                                activeTool: _activeTool,
                                onTool: (int index) => setState(() => _activeTool = index),
                                onAction: _notify,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Header + section frame
// ---------------------------------------------------------------------------

class _Header extends StatelessWidget {
  const _Header({required this.themeMode, required this.onThemeModeChanged});

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Widget titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ExcludeSemantics(
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(AppRadii.md)),
                child: AppIcon(AppIcons.draw, color: p.onAccent, size: 26),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'X Tasarım Sistemi',
                    style: AppTypography.display.copyWith(color: p.text),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    'Goodnotes çekirdek döngüsünden ölçülen roller, tipografi ve bileşenler. Tamamen çevrimdışı Flutter tablet deneyimi için özgün varlıklar.',
                    style: AppTypography.sm.copyWith(fontWeight: FontWeight.w400, color: p.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: const <Widget>[
            AppBadge(label: 'WCAG 2.2 AA', tone: AppBadgeTone.success, icon: AppIcons.verified),
            AppBadge(label: 'Açık + koyu tema', tone: AppBadgeTone.accent),
            AppBadge(label: 'Inter · OFL'),
            AppBadge(label: '48 px dokunma hedefi'),
          ],
        ),
      ],
    );

    final Widget themeSwitch = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'TEMA',
          style: AppTypography.xs.copyWith(color: p.textMuted, fontWeight: FontWeight.w600, letterSpacing: 0.6),
        ),
        const SizedBox(height: AppSpacing.xs),
        AppSegmentedControl<ThemeMode>(
          semanticLabel: 'Tema seçimi',
          expanded: false,
          segments: const <AppSegment<ThemeMode>>[
            AppSegment<ThemeMode>(value: ThemeMode.light, label: 'Açık', icon: AppIcons.themeLight),
            AppSegment<ThemeMode>(value: ThemeMode.dark, label: 'Koyu', icon: AppIcons.themeDark),
            AppSegment<ThemeMode>(value: ThemeMode.system, label: 'Sistem', icon: AppIcons.themeSystem),
          ],
          selected: themeMode,
          onChanged: onThemeModeChanged,
        ),
      ],
    );

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (constraints.maxWidth >= 900) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(child: titleBlock),
              const SizedBox(width: AppSpacing.xl),
              themeSwitch,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            titleBlock,
            const SizedBox(height: AppSpacing.lg),
            themeSwitch,
          ],
        );
      },
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.note, required this.child});

  final String title;
  final String note;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: p.surfaceRaised,
        borderRadius: BorderRadius.circular(AppRadii.xl),
        border: Border.all(color: p.border),
        boxShadow: context.isDark ? AppShadows.darkCard : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(title, style: AppTypography.lg.copyWith(color: p.text)),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(note, style: AppTypography.sm.copyWith(fontWeight: FontWeight.w400, color: p.textMuted)),
          const SizedBox(height: AppSpacing.lg),
          child,
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Colors
// ---------------------------------------------------------------------------

class _SwatchGrid extends StatelessWidget {
  const _SwatchGrid({required this.palette});
  final AppPalette palette;

  String _hex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

  @override
  Widget build(BuildContext context) {
    final List<(String, Color, String)> swatches = <(String, Color, String)>[
      ('bg', palette.bg, 'sayfa zemini'),
      ('surface', palette.surface, 'ray / çıplak yüzey'),
      ('surface-raised', palette.surfaceRaised, 'kart / popover'),
      ('border', palette.border, 'ayırıcı'),
      ('border-input', palette.borderInput, 'girdi kenarı'),
      ('text', palette.text, 'ana metin'),
      ('text-muted', palette.textMuted, 'yardımcı metin'),
      ('accent', palette.accent, 'birincil eylem'),
      ('accent-soft', palette.accentSoft, 'seçili / yumuşak'),
      ('danger', palette.danger, 'yıkıcı eylem'),
      ('success', palette.success, 'olumlu durum'),
      ('warning', palette.warning, 'uyarı'),
      ('chrome', palette.chrome, 'editör araç çubuğu'),
      ('chrome-strong', palette.chromeStrong, 'editör sekme çubuğu'),
      ('canvas', palette.canvas, 'tuval zemini'),
      ('paper', palette.paper, 'kareli kâğıt'),
      ('cover', palette.cover, 'varsayılan kapak'),
    ];

    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: swatches.map(((String, Color, String) item) {
        final (String role, Color color, String note) = item;
        final Brightness onColor = ThemeData.estimateBrightnessForColor(color);
        final Color previewFg = onColor == Brightness.dark ? Colors.white : const Color(0xFF111111);
        return Container(
          width: 156,
          padding: const EdgeInsets.all(AppSpacing.xs),
          decoration: BoxDecoration(
            color: palette.surfaceRaised,
            borderRadius: BorderRadius.circular(AppRadii.lg),
            border: Border.all(color: palette.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                height: 38,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                  border: Border.all(color: palette.border),
                ),
                alignment: Alignment.centerLeft,
                child: Text(
                  'Aa',
                  style: AppTypography.sm.copyWith(color: previewFg, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(role, style: AppTypography.xs.copyWith(color: palette.text, fontWeight: FontWeight.w600)),
              Text('${_hex(color)} · $note', style: AppTypography.xs.copyWith(color: palette.textMuted, fontWeight: FontWeight.w400)),
            ],
          ),
        );
      }).toList(growable: false),
    );
  }
}

// ---------------------------------------------------------------------------
// Typography
// ---------------------------------------------------------------------------

class _TypeSpecimen extends StatelessWidget {
  const _TypeSpecimen();

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final List<(String, String, TextStyle, String)> rows = <(String, String, TextStyle, String)>[
      ('display', '40 / 48 · 700', AppTypography.display.copyWith(color: p.text), 'Kitaplık'),
      ('xl', '28 / 36 · 700', AppTypography.xl.copyWith(color: p.text), 'Yeni not defteri'),
      ('lg', '20 / 28 · 600', AppTypography.lg.copyWith(color: p.text), 'Son kullanılan sayfalar'),
      ('base', '16 / 24 · 400', AppTypography.body.copyWith(color: p.text), 'El yazısı, yazılan metin ve PDF içeriği birlikte aranır.'),
      ('sm', '14 / 20 · 500', AppTypography.sm.copyWith(color: p.text), 'Kenar çubuğu, düğme ve kart başlıkları'),
      ('xs', '12 / 16 · 500', AppTypography.xs.copyWith(color: p.textMuted), '23 Ara 2026 · 10:41'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: rows.map(((String, String, TextStyle, String) row) {
        final (String role, String meta, TextStyle style, String sample) = row;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('$role  ·  $meta', style: AppTypography.xs.copyWith(color: p.textMuted, fontWeight: FontWeight.w500)),
              const SizedBox(height: 2),
              Text(sample, style: style),
            ],
          ),
        );
      }).toList(growable: false),
    );
  }
}

// ---------------------------------------------------------------------------
// Buttons + tool buttons
// ---------------------------------------------------------------------------

class _ButtonsShowcase extends StatelessWidget {
  const _ButtonsShowcase({required this.activeTool, required this.onTool});

  final int activeTool;
  final ValueChanged<int> onTool;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            AppButton(
              label: 'Yeni not',
              icon: AppIcons.plus,
              trailingIcon: AppIcons.expandMore,
              onPressed: () {},
            ),
            AppButton(
              label: 'Sırala',
              variant: AppButtonVariant.secondary,
              trailingIcon: AppIcons.expandMore,
              onPressed: () {},
            ),
            AppButton(label: 'Vazgeç', variant: AppButtonVariant.ghost, onPressed: () {}),
            AppButton(
              label: 'Kalıcı sil',
              variant: AppButtonVariant.danger,
              icon: AppIcons.delete,
              onPressed: () {},
            ),
            const AppButton(label: 'Devre dışı', onPressed: null),
            AppButton(label: 'Kaydediliyor', loading: true, onPressed: () {}),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Text('Boyutlar', style: AppTypography.xs.copyWith(color: p.textMuted, fontWeight: FontWeight.w600)),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            AppButton(label: 'Küçük 32', size: AppButtonSize.sm, onPressed: () {}),
            AppButton(label: 'Orta 40', onPressed: () {}),
            AppButton(label: 'Büyük 48', size: AppButtonSize.lg, onPressed: () {}),
            SizedBox(
              width: 220,
              child: AppButton(
                label: 'Tam genişlik',
                size: AppButtonSize.lg,
                variant: AppButtonVariant.secondary,
                fullWidth: true,
                onPressed: () {},
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Divider(height: 1, color: p.border),
        const SizedBox(height: AppSpacing.lg),
        Text('İkon düğmeleri ve araç düğmeleri', style: AppTypography.xs.copyWith(color: p.textMuted, fontWeight: FontWeight.w600)),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            AppIconButton(icon: AppIcons.search, tooltip: 'Ara', onPressed: () {}),
            AppIconButton(icon: AppIcons.starFilled, tooltip: 'Favorilere ekle', selected: true, onPressed: () {}),
            AppIconButton(icon: AppIcons.delete, tooltip: 'Çöpe taşı', tone: AppIconTone.danger, onPressed: () {}),
            AppIconButton(icon: AppIcons.more, tooltip: 'Devre dışı', onPressed: null),
            Container(
              padding: const EdgeInsets.all(AppSpacing.xxs),
              decoration: BoxDecoration(color: p.chrome, borderRadius: BorderRadius.circular(AppRadii.pill)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  AppIconButton(icon: AppIcons.menuOpen, tooltip: 'Sayfa paneli', tone: AppIconTone.chrome, onPressed: () {}),
                  AppToolButton(icon: AppIcons.lasso, label: 'Kement', selected: activeTool == 0, onPressed: () => onTool(0)),
                  AppToolButton(icon: AppIcons.edit, label: 'Kalem', selected: activeTool == 1, showChevron: true, onPressed: () => onTool(1), onMenu: () => onTool(1)),
                  AppToolButton(icon: AppIcons.text, label: 'Metin', selected: activeTool == 2, onPressed: () => onTool(2)),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Forms
// ---------------------------------------------------------------------------

class _FormShowcase extends StatelessWidget {
  const _FormShowcase({
    required this.controller,
    required this.insertPosition,
    required this.onInsertChanged,
    required this.portrait,
    required this.onPortraitChanged,
    required this.resume,
    required this.onResumeChanged,
    required this.align,
    required this.onAlignChanged,
  });

  final TextEditingController controller;
  final String insertPosition;
  final ValueChanged<String> onInsertChanged;
  final bool portrait;
  final ValueChanged<bool> onPortraitChanged;
  final bool resume;
  final ValueChanged<bool> onResumeChanged;
  final bool align;
  final ValueChanged<bool> onAlignChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool row = constraints.maxWidth >= 820;
            final Widget search = AppSearchField(
              controller: controller,
              hintText: 'Notlarda, PDF metninde ve el yazısında ara',
              semanticLabel: 'Belge içinde ara',
              onSubmitted: (_) {},
            );
            final Widget segmented = AppSegmentedControl<String>(
              semanticLabel: 'Sayfa ekleme konumu',
              segments: const <AppSegment<String>>[
                AppSegment<String>(value: 'before', label: 'Önce'),
                AppSegment<String>(value: 'after', label: 'Sonra'),
                AppSegment<String>(value: 'end', label: 'Son sayfa'),
              ],
              selected: insertPosition,
              onChanged: onInsertChanged,
            );
            if (row) {
              return Row(
                children: <Widget>[
                  Expanded(flex: 5, child: search),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(flex: 4, child: segmented),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                search,
                const SizedBox(height: AppSpacing.md),
                segmented,
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text('Yön', style: AppTypography.xs.copyWith(color: p.textMuted, fontWeight: FontWeight.w600)),
            AppSegmentedControl<bool>(
              semanticLabel: 'Sayfa yönü',
              expanded: false,
              segments: const <AppSegment<bool>>[
                AppSegment<bool>(value: true, label: 'Dikey', icon: AppIcons.portrait),
                AppSegment<bool>(value: false, label: 'Yatay', icon: AppIcons.landscape),
              ],
              selected: portrait,
              onChanged: onPortraitChanged,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool row = constraints.maxWidth >= 760;
            final Widget a = AppToggleRow(
              title: 'Kaldığım yerden aç',
              description: 'Uygulama açılırken son çalışılan sayfaya dön.',
              value: resume,
              onChanged: onResumeChanged,
            );
            final Widget b = AppToggleRow(
              title: 'Nesneleri hizala',
              description: 'Sürüklenen öğeler yakındaki kenarlara yumuşakça oturur.',
              value: align,
              onChanged: onAlignChanged,
            );
            if (row) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(child: a),
                  const SizedBox(width: AppSpacing.xl),
                  Expanded(child: b),
                ],
              );
            }
            return Column(children: <Widget>[a, b]);
          },
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: const <Widget>[
            AppBadge(label: 'Yeni', tone: AppBadgeTone.accent),
            AppBadge(label: 'Yerel', icon: AppIcons.offline),
            AppBadge(label: 'Hazır', tone: AppBadgeTone.success, icon: AppIcons.check),
            AppBadge(label: 'Taslak', tone: AppBadgeTone.warning),
            AppBadge(label: 'Siliniyor', tone: AppBadgeTone.danger),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Menus and overlays
// ---------------------------------------------------------------------------

class _MenusShowcase extends StatelessWidget {
  const _MenusShowcase({required this.onOpenModal, required this.onOpenDrawer, required this.onAction});

  final VoidCallback onOpenModal;
  final VoidCallback onOpenDrawer;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    final Widget createMenu = AppPopoverSurface(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const AppMenuSectionLabel('Oluştur'),
          AppMenuRow(
            icon: AppIcons.book,
            label: 'Not defteri',
            subtitle: 'Çiz, yapıştır, dışa aktar',
            onTap: () => onAction('Not defteri seçildi.'),
            showChevron: true,
          ),
          AppMenuRow(
            icon: AppIcons.folder,
            label: 'Klasör',
            onTap: () => onAction('Klasör seçildi.'),
            showChevron: true,
          ),
          AppMenuRow(
            icon: AppIcons.images,
            label: 'İçe aktar',
            badge: 'PDF',
            onTap: () => onAction('İçe aktarma seçildi.'),
          ),
          const AppMenuDivider(),
          AppMenuRow(
            icon: AppIcons.sparkle,
            label: 'Hızlı not',
            onTap: () => onAction('Hızlı not seçildi.'),
            showChevron: true,
          ),
          AppMenuRow(
            icon: AppIcons.lock,
            label: 'İleri düzey araçlar',
            subtitle: 'Bu sürümde kapalı',
            enabled: false,
          ),
        ],
      ),
    );

    final Widget objectMenu = AppPopoverSurface(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const AppMenuSectionLabel('Seçili öğe'),
          AppMenuRow(
            icon: AppIcons.rename,
            label: 'Yeniden adlandır',
            onTap: () => onAction('Yeniden adlandırma seçildi.'),
          ),
          AppMenuRow(
            icon: AppIcons.copy,
            label: 'Kopyasını oluştur',
            onTap: () => onAction('Kopya oluşturma seçildi.'),
          ),
          AppMenuRow(
            icon: AppIcons.pdf,
            label: 'PDF olarak dışa aktar',
            onTap: () => onAction('PDF dışa aktarma seçildi.'),
            showChevron: true,
          ),
          const AppMenuDivider(),
          AppMenuRow(
            icon: AppIcons.delete,
            label: 'Çöpe taşı',
            tone: AppIconTone.danger,
            onTap: () => onAction('Çöpe taşıma seçildi.'),
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool row = constraints.maxWidth >= 520;
            if (row) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(child: createMenu),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: objectMenu),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                createMenu,
                const SizedBox(height: AppSpacing.md),
                objectMenu,
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            AppButton(
              label: 'Modal aç',
              variant: AppButtonVariant.secondary,
              icon: AppIcons.openInNew,
              onPressed: onOpenModal,
            ),
            AppButton(
              label: 'Yan paneli aç',
              variant: AppButtonVariant.secondary,
              icon: AppIcons.viewSidebar,
              onPressed: onOpenDrawer,
            ),
            AppUndoRedoPill(onUndo: () {}, onRedo: () {}, canUndo: true, canRedo: false),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Gölge: pop · köşe: 24 px · odak: 2 px accent · çıkış hareketi 180 ms.',
          style: AppTypography.xs.copyWith(color: p.textMuted, fontWeight: FontWeight.w400),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Empty state
// ---------------------------------------------------------------------------

class _EmptyShowcase extends StatelessWidget {
  const _EmptyShowcase({required this.palette, required this.onAction});

  final AppPalette palette;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          constraints: const BoxConstraints(minHeight: 300),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(AppRadii.lg),
            border: Border.all(color: palette.border),
          ),
          child: AppEmptyState(
            icon: AppIcons.bookmark,
            title: 'Bu raf henüz boş',
            message: 'Yıldızladığın defterler ve işaretlediğin sayfalar burada birikir.',
            actionLabel: 'Kitaplığa dön',
            onAction: onAction,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            AppIcon(AppIcons.info, size: 18, color: palette.textMuted),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                'Ekran okuyucu sırası: başlık, açıklama, eylem. İllüstrasyon kendi varlığımızla değiştirildiğinde de metin aynı kalır.',
                style: AppTypography.xs.copyWith(color: palette.textMuted, fontWeight: FontWeight.w400),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Library pieces
// ---------------------------------------------------------------------------

class _LibraryShowcase extends StatelessWidget {
  const _LibraryShowcase({
    required this.railIndex,
    required this.favorite,
    required this.selected,
    required this.onRail,
    required this.onFavorite,
    required this.onSelected,
    required this.onAction,
  });

  final int railIndex;
  final bool favorite;
  final bool selected;
  final ValueChanged<int> onRail;
  final VoidCallback onFavorite;
  final VoidCallback onSelected;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    final Widget rail = Container(
      width: AppLayout.railWidth,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.xs, AppSpacing.xs, AppSpacing.md),
            child: Text('Limen', style: AppTypography.lg.copyWith(color: p.text)),
          ),
          AppRailItem(icon: AppIcons.description, label: 'Belgeler', selected: railIndex == 0, onTap: () => onRail(0)),
          const SizedBox(height: 2),
          AppRailItem(icon: AppIcons.star, label: 'Sık kullanılanlar', selected: railIndex == 1, onTap: () => onRail(1)),
          const SizedBox(height: 2),
          AppRailItem(icon: AppIcons.delete, label: 'Çöp', selected: railIndex == 2, onTap: () => onRail(2)),
          const SizedBox(height: AppSpacing.md),
          Divider(height: 1, color: p.border),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Tüm veriler bu cihazda kalır.',
            style: AppTypography.xs.copyWith(color: p.textMuted, fontWeight: FontWeight.w400),
          ),
        ],
      ),
    );

    final Widget cards = Wrap(
      spacing: AppSpacing.xl,
      runSpacing: AppSpacing.xl,
      children: <Widget>[
        AppDocumentCard(
          title: 'Haftalık plan',
          timestamp: '23 Ara 2026 · 10:41',
          favorite: favorite,
          onTap: onFavorite,
          onMenu: () => onAction('Belge menüsü: Haftalık plan'),
        ),
        AppDocumentCard(
          title: 'Fizik — dalgalar',
          timestamp: '22 Ara 2026 · 18:05',
          selected: selected,
          onTap: onSelected,
          onMenu: () => onAction('Belge menüsü: Fizik — dalgalar'),
          cover: AppCoverPreview(color: p.chrome),
        ),
        AppDocumentCard(
          title: 'Ders notları',
          timestamp: '21 Ara 2026 · 09:12',
          onTap: () => onAction('Ders notları açıldı.'),
          onMenu: () => onAction('Belge menüsü: Ders notları'),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (constraints.maxWidth >= 720) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              rail,
              const SizedBox(width: AppSpacing.xl),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text('Belgeler', style: AppTypography.xl.copyWith(color: p.text)),
                        AppBadge(label: '${_countFor(railIndex)} öğe', tone: AppBadgeTone.neutral),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    cards,
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Karta dokun: seç / yıldızla. “⌄” veya uzun basma: bağlam menüsü. Seçili kart accent-soft zemin ve 1 px accent kenarı alır.',
                      style: AppTypography.xs.copyWith(color: p.textMuted, fontWeight: FontWeight.w400),
                    ),
                  ],
                ),
              ),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            rail,
            const SizedBox(height: AppSpacing.xl),
            cards,
          ],
        );
      },
    );
  }

  int _countFor(int index) => switch (index) {
        0 => 3,
        1 => 1,
        _ => 0,
      };
}

// ---------------------------------------------------------------------------
// Editor chrome + canvas
// ---------------------------------------------------------------------------

class _EditorShowcase extends StatelessWidget {
  const _EditorShowcase({required this.activeTool, required this.onTool, required this.onAction});

  final int activeTool;
  final ValueChanged<int> onTool;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    const List<(IconData, String)> tools = <(IconData, String)>[
      (AppIcons.lasso, 'Kement'),
      (AppIcons.penNib, 'Kalem'),
      (AppIcons.eraser, 'Silgi'),
      (AppIcons.text, 'Metin'),
      (AppIcons.image, 'Resim'),
      (AppIcons.stickyNote, 'Yapışkan not'),
    ];
    final String activeLabel = tools[activeTool].$2;

    return Container(
      decoration: BoxDecoration(
        color: p.canvas,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: p.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            height: AppLayout.tabBarHeight,
            color: p.chromeStrong,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: Row(
              children: <Widget>[
                AppIconButton(
                  icon: AppIcons.home,
                  tooltip: 'Kitaplığa dön',
                  tone: AppIconTone.chrome,
                  onPressed: () => onAction('Kitaplığa dönüldü.'),
                ),
                const SizedBox(width: AppSpacing.xxs),
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Container(
                      height: 38,
                      constraints: const BoxConstraints(maxWidth: 360),
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                      decoration: BoxDecoration(color: p.chrome, borderRadius: BorderRadius.circular(AppRadii.md)),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              'Haftalık plan',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.sm.copyWith(color: p.chromeText, fontWeight: FontWeight.w600),
                            ),
                          ),
                          AppIcon(AppIcons.expandMore, size: 18, color: p.chromeMuted),
                          const SizedBox(width: AppSpacing.xxs),
                          AppIcon(AppIcons.close, size: 18, color: p.chromeMuted),
                        ],
                      ),
                    ),
                  ),
                ),
                AppIconButton(
                  icon: AppIcons.plus,
                  tooltip: 'Yeni sekme',
                  tone: AppIconTone.chrome,
                  onPressed: () => onAction('Yeni sekme açıldı.'),
                ),
              ],
            ),
          ),
          Container(
            height: AppLayout.toolbarHeight,
            color: p.chrome,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: <Widget>[
                  AppIconButton(
                    icon: AppIcons.menuOpen,
                    tooltip: 'Sayfa paneli',
                    tone: AppIconTone.chrome,
                    onPressed: () => onAction('Sayfa paneli açıldı.'),
                  ),
                  AppIconButton(
                    icon: AppIcons.search,
                    tooltip: 'Belge içinde ara',
                    tone: AppIconTone.chrome,
                    onPressed: () => onAction('Belge içi arama açıldı.'),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  for (int i = 0; i < tools.length; i++) ...<Widget>[
                    AppToolButton(
                      icon: tools[i].$1,
                      label: tools[i].$2,
                      selected: activeTool == i,
                      showChevron: i == 1 || i == 4,
                      onPressed: () => onTool(i),
                      onMenu: (i == 1 || i == 4) ? () => _openToolMenu(onAction, tools[i].$2) : null,
                    ),
                    const SizedBox(width: 2),
                  ],
                  const SizedBox(width: AppSpacing.xs),
                  AppIconButton(
                    icon: AppIcons.pageAdd,
                    tooltip: 'Sayfa ekle',
                    tone: AppIconTone.chrome,
                    onPressed: () => onAction('Sayfa ekleme açıldı.'),
                  ),
                  AppIconButton(
                    icon: AppIcons.share,
                    tooltip: 'Paylaş ve dışa aktar',
                    tone: AppIconTone.chrome,
                    onPressed: () => onAction('Paylaşım ve dışa aktarma açıldı.'),
                  ),
                  AppIconButton(
                    icon: AppIcons.more,
                    tooltip: 'Diğer seçenekler',
                    tone: AppIconTone.chrome,
                    onPressed: () => onAction('Sayfa seçenekleri açıldı.'),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xl, AppSpacing.lg, AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Stack(
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.only(top: 18),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadii.md),
                        child: SizedBox(
                          height: 190,
                          child: CustomPaint(
                            painter: _PaperGridPainter(lineColor: p.paperLine, paperColor: p.paper),
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 0,
                      left: 12,
                      child: AppUndoRedoPill(
                        onUndo: () => onAction('Son işlem geri alındı.'),
                        onRedo: () => onAction('İleri alınacak işlem yok.'),
                        canUndo: true,
                        canRedo: false,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    AppBadge(label: 'Aktif araç: $activeLabel', tone: AppBadgeTone.accent),
                    AppBadge(label: 'Kâğıt: kareli', tone: AppBadgeTone.neutral),
                    Text(
                      'Tuvalde mürekkep ışıktan bağımsız kalır; koyu temada kâğıt krem, chrome laciverttir.',
                      style: AppTypography.xs.copyWith(color: p.textMuted, fontWeight: FontWeight.w400),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

void _openToolMenu(ValueChanged<String> onAction, String tool) {
  onAction('$tool seçenekleri açıldı.');
}

class _PaperGridPainter extends CustomPainter {
  const _PaperGridPainter({required this.lineColor, required this.paperColor});

  final Color lineColor;
  final Color paperColor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = paperColor);
    final Paint line = Paint()
      ..color = lineColor
      ..strokeWidth = 1;
    const double step = 28;
    for (double x = step; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
    }
    for (double y = step; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
  }

  @override
  bool shouldRepaint(covariant _PaperGridPainter oldDelegate) {
    return oldDelegate.lineColor != lineColor || oldDelegate.paperColor != paperColor;
  }
}
