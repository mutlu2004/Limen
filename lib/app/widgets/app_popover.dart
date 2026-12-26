import 'package:x_notebook/core/ui_text.dart';

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../design_system/app_tokens.dart';
import 'anchored_popover_layout.dart';

/// Popover'un bağlantı noktasına göre konumu ve açılış yönü.
/// - [legacy]: eski sağa yaslı, aşağıya doğru hafif öteleme + solma.
/// - [belowAnchor]: ikonun altına ortalanır; üst ortadan 0.94 -> 1.0 ölçeklenir.
/// - [leftOfAnchor]: ikonun soluna ortalanır; sağ ortadan 0.94 -> 1.0 ölçeklenir.
enum AppPopoverDirection { legacy, belowAnchor, leftOfAnchor }

/// Bağlantı noktasına (düğmeye) yaslanan, dışarı dokunma ve Escape ile
/// kapanan hafif popover. İçerik `AppPopoverSurface` kullanır.
Future<void> showAppPopover(
  BuildContext context, {
  required BuildContext anchorContext,
  required Widget Function(BuildContext popContext, VoidCallback dismiss)
  builder,
  double width = 320,
  bool alignEnd = true,
  String barrierLabel = 'Menüyü kapat',
  AppPopoverDirection direction = AppPopoverDirection.legacy,
  bool showArrow = false,
}) {
  final NavigatorState navigator = Navigator.of(context, rootNavigator: true);
  final RenderBox? anchorBox = anchorContext.findRenderObject() as RenderBox?;
  final RenderObject? overlayObject = navigator.overlay?.context
      .findRenderObject();
  if (anchorBox == null || overlayObject is! RenderBox) {
    return Future<void>.value();
  }
  final Offset anchorTopLeft = anchorBox.localToGlobal(
    Offset.zero,
    ancestor: overlayObject,
  );
  // SafeArea içindeki tetikleyici tüketilmiş kenar boşluklarını görür.
  // Menü ise kök katmanın koordinatlarında çizilir.
  final media = MediaQuery.of(navigator.overlay!.context);
  final EdgeInsets insets = EdgeInsets.fromLTRB(
    media.padding.left,
    media.padding.top,
    media.padding.right,
    math.max(media.padding.bottom, media.viewInsets.bottom),
  );
  final Rect bounds = insets.deflateRect(Offset.zero & overlayObject.size);
  final Rect anchorRect = (anchorTopLeft & anchorBox.size).shift(
    -bounds.topLeft,
  );
  final double screenW = bounds.width;
  final double screenH = bounds.height;
  final double effectiveWidth = math.min(
    math.max(200.0, width),
    math.max(0.0, screenW - AppSpacing.xs * 2),
  );
  final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
  final Duration motionDuration = reduceMotion
      ? Duration.zero
      : AppMotion.popover;

  final Completer<void> completer = Completer<void>();
  late final OverlayEntry entry;
  bool closed = false;
  final FocusNode focusNode = FocusNode(debugLabel: 'app-popover');
  final FocusNode? previousFocus = FocusManager.instance.primaryFocus;
  final GlobalKey<PopoverAnimatorState> animatorKey =
      GlobalKey<PopoverAnimatorState>();

  void finishClose() {
    if (entry.mounted) entry.remove();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (FocusManager.instance.primaryFocus == focusNode &&
          previousFocus != null &&
          previousFocus.context != null &&
          previousFocus.canRequestFocus) {
        previousFocus.requestFocus();
      }
      focusNode.dispose();
    });
  }

  void dismiss() {
    if (closed) return;
    closed = true;
    if (!completer.isCompleted) completer.complete();
    final PopoverAnimatorState? animator = animatorKey.currentState;
    if (direction == AppPopoverDirection.legacy || animator == null) {
      finishClose();
      return;
    }
    animator.close().whenComplete(finishClose);
  }

  KeyEventResult handleKey(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape) {
      dismiss();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Widget buildContent(BuildContext popContext) {
    return Focus(
      focusNode: focusNode,
      autofocus: true,
      onKeyEvent: handleKey,
      child: SingleChildScrollView(child: builder(popContext, dismiss)),
    );
  }

  if (direction == AppPopoverDirection.legacy) {
    final double left =
        (alignEnd
                ? anchorRect.left + anchorRect.width - effectiveWidth
                : anchorRect.left)
            .clamp(
              AppSpacing.xs,
              math.max(AppSpacing.xs, screenW - effectiveWidth - AppSpacing.xs),
            );
    final double top = math.min(
      anchorRect.bottom + AppSpacing.xs,
      math.max(AppSpacing.xs, screenH - 160),
    );
    final double maxHeight = math.max(0, screenH - top - AppSpacing.md);
    entry = OverlayEntry(
      builder: (BuildContext overlayContext) {
        final Widget content = Focus(
          focusNode: focusNode,
          autofocus: true,
          onKeyEvent: handleKey,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: 1),
            duration: motionDuration,
            curve: AppMotion.ease,
            builder: (BuildContext context, double t, Widget? child) {
              return Opacity(
                opacity: t,
                child: Transform.translate(
                  offset: Offset(0, (1 - t) * -4),
                  child: child,
                ),
              );
            },
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxHeight),
              child: SingleChildScrollView(
                child: builder(overlayContext, dismiss),
              ),
            ),
          ),
        );
        return Stack(
          children: <Widget>[
            Positioned.fill(
              child: ModalBarrier(
                color: Colors.transparent,
                dismissible: true,
                onDismiss: dismiss,
                semanticsLabel: uiText(barrierLabel),
              ),
            ),
            Positioned(
              left: left + bounds.left,
              top: top + bounds.top,
              width: effectiveWidth,
              child: Material(color: Colors.transparent, child: content),
            ),
          ],
        );
      },
    );
  } else {
    final bool below = direction == AppPopoverDirection.belowAnchor;
    const double gap = 8;
    final Size arrowSize = below ? const Size(16, 8) : const Size(8, 16);
    entry = OverlayEntry(
      builder: (BuildContext overlayContext) {
        final AppPalette p = overlayContext.palette;
        final Widget content = Material(
          color: Colors.transparent,
          child: buildContent(overlayContext),
        );
        return Stack(
          children: <Widget>[
            Positioned.fill(
              child: ModalBarrier(
                color: Colors.transparent,
                dismissible: true,
                onDismiss: dismiss,
                semanticsLabel: uiText(barrierLabel),
              ),
            ),
            Positioned.fromRect(
              rect: bounds,
              child: PopoverAnimator(
                key: animatorKey,
                duration: motionDuration,
                curve: AppMotion.easeOutCubic,
                builder: (BuildContext context, Animation<double> curved) {
                  return AnchoredPopoverLayout(
                    below: below,
                    anchorRect: anchorRect,
                    screenH: screenH,
                    maxWidth: effectiveWidth,
                    gap: gap,
                    arrowSize: arrowSize,
                    showArrow: showArrow,
                    animation: curved,
                    arrowColor: p.surfaceRaised,
                    arrowBorderColor: p.border,
                    content: content,
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
  navigator.overlay!.insert(entry);
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!closed) focusNode.requestFocus();
  });
  return completer.future;
}
