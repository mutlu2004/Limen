import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../../core/ink/pen_engine.dart';
import '../../../design_system/app_tokens.dart';
import '../editor_state.dart';
import '../ink_palette.dart';
import 'radial_panel_shell.dart';
import 'radial_wheel_binding.dart';
import 'radial_wheel_models.dart';

Size radialPresetsPanelSize(int count) => Size(306, 108 + count * 54);

class RadialPresetsPanel extends StatelessWidget {
  const RadialPresetsPanel({
    super.key,
    required this.presets,
    required this.onApply,
    required this.onSaveCurrent,
    required this.onChange,
  });
  final List<QuickPenPreset> presets;
  final ValueChanged<QuickPenPreset> onApply;
  final VoidCallback onSaveCurrent;
  final ValueChanged<List<QuickPenPreset>> onChange;

  Future<void> _edit(BuildContext context, int index) async {
    final old = presets[index];
    final result = await showDialog<QuickPenPreset>(
      context: context,
      builder: (_) => _PenDialog(pen: old),
    );
    if (result != null && context.mounted) {
      onChange([...presets]..[index] = result);
    }
  }

  Future<void> _remove(BuildContext context, int index) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(
          (isEnglish
              ? 'Remove “${presets[index].name}” from favorites?'
              : '“${presets[index].name}” favorilerden kaldırılsın mı?'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text(uiText('Vazgeç')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(uiText('Kaldır')),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) onChange([...presets]..removeAt(index));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return RadialPanelShell(
      key: const ValueKey('quick-wheel-presets-panel'),
      width: 306,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          radialPanelHeader(
            context,
            uiText('Kalemlerim'),
            trailing: '${presets.length} / $kMaxQuickPenPresets',
          ),
          const SizedBox(height: 6),
          for (final (i, pen) in presets.indexed)
            SizedBox(
              height: 54,
              child: Material(
                color: Colors.transparent,
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        key: ValueKey('quick-preset-${pen.id}'),
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => onApply(pen),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 36,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: const Color(0xfffaf7ef),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Transform.rotate(
                                angle: -0.24,
                                child: Container(
                                  width: 30,
                                  height: pen.width.clamp(1.6, 18.0),
                                  decoration: BoxDecoration(
                                    color: Color(pen.color),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    pen.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                      color: p.text,
                                    ),
                                  ),
                                  Text(
                                    radialPresetSubtitle(pen),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: p.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      key: ValueKey('edit-pen-$i'),
                      tooltip: uiText('Düzenle'),
                      icon: Icon(Icons.tune_rounded, size: 19, color: p.text),
                      onPressed: () => _edit(context, i),
                    ),
                    PopupMenuButton<String>(
                      tooltip: uiText('Sırala veya kaldır'),
                      icon: Icon(
                        Icons.more_vert_rounded,
                        size: 18,
                        color: p.textMuted,
                      ),
                      itemBuilder: (_) => [
                        if (i > 0)
                          PopupMenuItem(
                            value: 'up',
                            child: Text(uiText('Yukarı taşı')),
                          ),
                        if (i < presets.length - 1)
                          PopupMenuItem(
                            value: 'down',
                            child: Text(uiText('Aşağı taşı')),
                          ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text(uiText('Favorilerden kaldır')),
                        ),
                      ],
                      onSelected: (value) {
                        if (value == 'delete') {
                          _remove(context, i);
                          return;
                        }
                        final next = [...presets]..removeAt(i);
                        next.insert(i + (value == 'up' ? -1 : 1), pen);
                        onChange(next);
                      },
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 6),
          if (presets.length < kMaxQuickPenPresets)
            FilledButton.icon(
              key: const ValueKey('quick-preset-save'),
              onPressed: onSaveCurrent,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(uiText('Mevcut kalemi kaydet')),
            )
          else
            Text(
              uiText('Yeni kalem için bir favoriyi kaldır.'),
              style: TextStyle(color: p.textMuted, fontSize: 12),
            ),
        ],
      ),
    );
  }
}

class _PenDialog extends StatefulWidget {
  const _PenDialog({required this.pen});
  final QuickPenPreset pen;
  @override
  State<_PenDialog> createState() => _PenDialogState();
}

class _PenDialogState extends State<_PenDialog> {
  late String name = widget.pen.name;
  late int color = widget.pen.color;
  late double width = widget.pen.width;
  late EditorTool tool = widget.pen.tool;
  late PenType type = widget.pen.penType;
  @override
  Widget build(BuildContext context) {
    final marker = tool == EditorTool.highlighter;
    final colors = {
      widget.pen.color,
      for (final c in InkPalette.colors) c.argb,
      0xff8159ba,
      0xff008b90,
      0xffdd557c,
    };
    return AlertDialog(
      title: Text(uiText('Favoriyi düzenle')),
      scrollable: true,
      content: SizedBox(
        width: 350,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              initialValue: name,
              maxLength: 24,
              decoration: InputDecoration(labelText: uiText('Kalem adı')),
              onChanged: (v) => setState(() => name = v.trim()),
            ),
            Wrap(
              spacing: 6,
              children: [
                for (final t in PenType.values)
                  ChoiceChip(
                    label: Text(t.label),
                    selected: tool == EditorTool.pen && type == t,
                    onSelected: (_) => setState(() {
                      if (marker) width = 4;
                      tool = EditorTool.pen;
                      type = t;
                    }),
                  ),
                for (final t in [EditorTool.pencil, EditorTool.highlighter])
                  ChoiceChip(
                    label: Text(
                      t == EditorTool.pencil
                          ? uiText('Kurşun')
                          : uiText('Vurgulayıcı'),
                    ),
                    selected: tool == t,
                    onSelected: (_) => setState(() {
                      if (t != tool) {
                        width = t == EditorTool.highlighter ? 18 : 4;
                      }
                      tool = t;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 4,
              runSpacing: 6,
              children: [
                for (final c in colors)
                  InkResponse(
                    onTap: () => setState(() => color = c),
                    child: CircleAvatar(
                      radius: 16,
                      backgroundColor: Color(c),
                      child: c == color
                          ? Icon(
                              Icons.check_rounded,
                              size: 19,
                              color: Color(c).computeLuminance() > .4
                                  ? Colors.black
                                  : Colors.white,
                            )
                          : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              (isEnglish
                  ? 'Width  ${width.toStringAsFixed(1)} pt'
                  : 'Kalınlık  ${width.toStringAsFixed(1)} pt'),
            ),
            Slider(
              value: width.clamp(0.5, marker ? 36.0 : 10.0),
              min: 0.5,
              max: marker ? 36 : 10,
              onChanged: (v) => setState(() => width = v),
            ),
            Container(
              height: 42,
              color: const Color(0xfffaf7ef),
              alignment: Alignment.center,
              child: Container(
                height: width,
                width: 220,
                decoration: BoxDecoration(
                  color: Color(color),
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(uiText('Vazgeç')),
        ),
        FilledButton(
          onPressed: name.isEmpty
              ? null
              : () => Navigator.pop(
                  context,
                  QuickPenPreset(
                    id: widget.pen.id,
                    name: name,
                    tool: tool,
                    penType: type,
                    color: color,
                    width: width,
                  ),
                ),
          child: Text(uiText('Kaydet')),
        ),
      ],
    );
  }
}
