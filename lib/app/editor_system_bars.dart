import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

final hideEditorBarsProvider =
    StateNotifierProvider<EditorBarsPreference, bool>(
      (ref) => EditorBarsPreference.memory(),
    );

class EditorBarsPreference extends StateNotifier<bool> {
  EditorBarsPreference.memory() : _file = null, super(false);
  EditorBarsPreference._(this._file, super.state);
  final File? _file;

  static Future<EditorBarsPreference> open(Directory directory) async {
    final file = File(p.join(directory.path, 'hide-editor-bars'));
    return EditorBarsPreference._(file, await file.exists());
  }

  Future<void> toggle() async {
    final next = !state;
    final file = _file;
    if (file != null) {
      if (next) {
        await file.create();
      } else if (await file.exists()) {
        await file.delete();
      }
    }
    if (mounted) state = next;
  }
}

/// Android klavye kapandıktan hemen sonra gizleme isteğini yok sayabilir.
class EditorSystemBars extends ConsumerStatefulWidget {
  const EditorSystemBars({super.key, required this.child});
  final Widget child;
  @override
  ConsumerState<EditorSystemBars> createState() => _EditorSystemBarsState();
}

class _EditorSystemBarsState extends ConsumerState<EditorSystemBars> {
  Timer? _retry;
  bool _hidden = false;
  bool _keyboard = false;

  void _sync(bool hide, bool keyboard) {
    if (hide == _hidden && keyboard == _keyboard) return;
    _retry?.cancel();
    final closed = _keyboard && !keyboard;
    _keyboard = keyboard;
    if (hide != _hidden) {
      _hidden = hide;
      unawaited(
        SystemChrome.setEnabledSystemUIMode(
          hide ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
        ),
      );
    }
    if (hide && closed) {
      _retry = Timer(const Duration(milliseconds: 1100), () {
        unawaited(
          SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (Theme.of(context).platform == TargetPlatform.android) {
      final hide =
          ref.watch(hideEditorBarsProvider) &&
          (ModalRoute.isCurrentOf(context) ?? true);
      final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _sync(hide, keyboard);
      });
    }
    return widget.child;
  }

  @override
  void dispose() {
    _sync(false, false);
    super.dispose();
  }
}
