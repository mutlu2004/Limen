import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../data/database/app_database.dart';
import '../../data/models/object_content.dart';
import '../../design_system/app_tokens.dart';
import 'object_painters.dart';
import '../../design_system/app_icons.dart';

/// Tuval üzerinde metin kutusu / yapışkan not düzenleme alanı (yerinde
/// TextField). Odak kaybında veya "Bitti" düğmesiyle kaydeder.
class TextEditOverlay extends StatefulWidget {
  const TextEditOverlay({
    super.key,
    required this.row,
    required this.initialText,
    required this.scale,
    required this.onChanged,
    required this.onCommit,
  });

  final PageObjectRow row;
  final String initialText;

  /// Sayfa mantıksal biriminden tuval pikseline oran.
  final double scale;
  final ValueChanged<String> onChanged;
  final VoidCallback onCommit;

  @override
  State<TextEditOverlay> createState() => _TextEditOverlayState();
}

class _TextEditOverlayState extends State<TextEditOverlay> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
    _focusNode = FocusNode(debugLabel: 'text-edit-overlay');
    _focusNode.addListener(_onFocusChanged);
  }

  void _onFocusChanged() {
    if (!_focusNode.hasFocus) _finish();
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    widget.onCommit();
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChanged);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool sticky = widget.row.kind == 'sticky';
    final double scale = widget.scale;
    if (sticky) {
      return Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.all(8 * scale),
              child: TextField(
                key: const ValueKey<String>('text-edit-field'),
                controller: _controller,
                focusNode: _focusNode,
                autofocus: true,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                cursorColor: const Color(0xFF2B2A26),
                style: kStickyNoteTextStyle.copyWith(fontSize: 15 * scale),
                decoration: InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  hintText: uiText('Not yaz…'),
                  hintStyle: TextStyle(color: Color(0x882B2A26)),
                ),
                onChanged: widget.onChanged,
              ),
            ),
          ),
          Positioned(
            right: 6 * scale,
            bottom: 6 * scale,
            child: _DoneButton(
              color: Colors.white.withValues(alpha: 0.92),
              ink: const Color(0xFF2B2A26),
              onTap: _finish,
            ),
          ),
        ],
      );
    }

    final TextBoxContent content = TextBoxContent.fromProps(widget.row.props);
    final int? highlight = content.highlightColor;
    final TextStyle style = textBoxTextStyle(content)
        .copyWith(fontSize: content.fontSize * scale);
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: highlight == null
                  ? p.accent.withValues(alpha: 0.04)
                  : Color(highlight).withValues(alpha: 0.38),
              borderRadius: BorderRadius.circular(3 * scale),
              border: Border.all(color: p.accent, width: 1.5),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 2 * scale,
                vertical: 1 * scale,
              ),
              child: TextField(
                key: const ValueKey<String>('text-edit-field'),
                controller: _controller,
                focusNode: _focusNode,
                autofocus: true,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                // İmleci klavyenin üzerindeki tek satırlık paletten uzak tut.
                scrollPadding: const EdgeInsets.fromLTRB(20, 20, 20, 80),
                textAlign: textAlignFromKey(content.align),
                cursorColor: p.accent,
                style: style,
                decoration: InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  hintText: uiText('Metin yaz…'),
                ),
                onChanged: widget.onChanged,
              ),
            ),
          ),
        ),
        Positioned(
          right: 2,
          top: 2,
          child: _DoneButton(color: p.accent, ink: p.onAccent, onTap: _finish),
        ),
      ],
    );
  }
}

class _DoneButton extends StatelessWidget {
  const _DoneButton({
    required this.color,
    required this.ink,
    required this.onTap,
  });

  final Color color;
  final Color ink;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: uiText('Metni kaydet'),
      child: Tooltip(
        message: uiText('Bitti'),
        child: Material(
          color: color,
          shape: const CircleBorder(),
          elevation: 1,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: const ValueKey<String>('text-edit-done'),
            onTap: onTap,
            child: SizedBox(
              width: 28,
              height: 28,
              child: AppIcon(AppIcons.check, size: 18, color: ink),
            ),
          ),
        ),
      ),
    );
  }
}
