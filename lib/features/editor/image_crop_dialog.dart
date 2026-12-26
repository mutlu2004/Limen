import 'package:x_notebook/core/ui_text.dart';

import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../data/models/object_content.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/primitives.dart';

/// Resim nesnesi için kırpma modalı: önizleme + 4 kenar kaydırıcısı.
/// Uygulanınca normalize [ImageCrop] döner; vazgeçilince `null`.
Future<ImageCrop?> showImageCropDialog(
  BuildContext context, {
  required ImageCrop initialCrop,
  Uint8List? imageBytes,
  double? aspectRatio,
}) {
  return showAppModal<ImageCrop>(
    context,
    builder: (BuildContext dialogContext) {
      return _CropDialogBody(
        initialCrop: initialCrop,
        imageBytes: imageBytes,
        aspectRatio: aspectRatio,
      );
    },
  );
}

class _CropDialogBody extends StatefulWidget {
  const _CropDialogBody({
    required this.initialCrop,
    required this.imageBytes,
    required this.aspectRatio,
  });

  final ImageCrop initialCrop;
  final Uint8List? imageBytes;
  final double? aspectRatio;

  @override
  State<_CropDialogBody> createState() => _CropDialogBodyState();
}

class _CropDialogBodyState extends State<_CropDialogBody> {
  late ImageCrop _crop;

  @override
  void initState() {
    super.initState();
    _crop = widget.initialCrop.normalized();
  }

  void _update(ImageCrop next) {
    setState(() => _crop = next.normalized());
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final double aspect =
        (widget.aspectRatio != null &&
            widget.aspectRatio!.isFinite &&
            widget.aspectRatio! > 0)
        ? widget.aspectRatio!.clamp(0.6, 2.4)
        : 1.4;
    return AppModalSurface(
      title: uiText('Resmi kırp'),
      subtitle: uiText('Görselin hangi bölümünün görüneceğini seç.'),
      maxWidth: 460,
      onClose: () => Navigator.of(context).pop(),
      actions: <Widget>[
        AppButton(
          key: const ValueKey<String>('crop-cancel'),
          label: uiText('Vazgeç'),
          variant: AppButtonVariant.secondary,
          size: AppButtonSize.sm,
          onPressed: () => Navigator.of(context).pop(),
        ),
        AppButton(
          key: const ValueKey<String>('crop-apply'),
          label: uiText('Uygula'),
          size: AppButtonSize.sm,
          onPressed: () => Navigator.of(context).pop(_crop),
        ),
      ],
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 340),
                child: AspectRatio(
                  aspectRatio: aspect,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    child: Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        if (widget.imageBytes != null)
                          Image.memory(
                            widget.imageBytes!,
                            fit: BoxFit.fill,
                            gaplessPlayback: true,
                          )
                        else
                          ColoredBox(color: p.surface),
                        IgnorePointer(
                          child: CustomPaint(
                            key: const ValueKey<String>('crop-preview'),
                            painter: _CropOverlayPainter(
                              crop: _crop,
                              accent: p.accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _CropSlider(
              sliderKey: const ValueKey<String>('crop-slider-left'),
              label: uiText('Sol'),
              value: _crop.x,
              min: 0,
              max: 1 - _crop.width,
              onChanged: (double value) => _update(
                ImageCrop(
                  x: value,
                  y: _crop.y,
                  width: _crop.width,
                  height: _crop.height,
                ),
              ),
            ),
            _CropSlider(
              sliderKey: const ValueKey<String>('crop-slider-right'),
              label: uiText('Sağ'),
              value: _crop.width,
              min: 0.05,
              max: 1 - _crop.x,
              onChanged: (double value) => _update(
                ImageCrop(
                  x: _crop.x,
                  y: _crop.y,
                  width: value,
                  height: _crop.height,
                ),
              ),
            ),
            _CropSlider(
              sliderKey: const ValueKey<String>('crop-slider-top'),
              label: uiText('Üst'),
              value: _crop.y,
              min: 0,
              max: 1 - _crop.height,
              onChanged: (double value) => _update(
                ImageCrop(
                  x: _crop.x,
                  y: value,
                  width: _crop.width,
                  height: _crop.height,
                ),
              ),
            ),
            _CropSlider(
              sliderKey: const ValueKey<String>('crop-slider-bottom'),
              label: uiText('Alt'),
              value: _crop.height,
              min: 0.05,
              max: 1 - _crop.y,
              onChanged: (double value) => _update(
                ImageCrop(
                  x: _crop.x,
                  y: _crop.y,
                  width: _crop.width,
                  height: value,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CropSlider extends StatelessWidget {
  const _CropSlider({
    required this.sliderKey,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final Key sliderKey;
  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final double safeMax = max <= min + 0.001 ? min + 0.001 : max;
    final double safeValue = value.clamp(min, safeMax);
    return Row(
      children: <Widget>[
        SizedBox(
          width: 64,
          child: Text(label, style: AppTypography.sm.copyWith(color: p.text)),
        ),
        Expanded(
          child: Slider(
            key: sliderKey,
            value: safeValue,
            min: min,
            max: safeMax,
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 52,
          child: Text(
            '%${(safeValue * 100).round()}',
            textAlign: TextAlign.end,
            style: AppTypography.xs.copyWith(color: p.textMuted),
          ),
        ),
      ],
    );
  }
}

class _CropOverlayPainter extends CustomPainter {
  const _CropOverlayPainter({required this.crop, required this.accent});

  final ImageCrop crop;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect imageRect = Offset.zero & size;
    final Rect cropRect = Rect.fromLTWH(
      crop.x * size.width,
      crop.y * size.height,
      crop.width * size.width,
      crop.height * size.height,
    );
    final Path outside = Path.combine(
      PathOperation.difference,
      Path()..addRect(imageRect),
      Path()..addRect(cropRect),
    );
    canvas.drawPath(outside, Paint()..color = const Color(0x88000000));
    canvas.drawRect(
      cropRect,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawRect(
      cropRect.deflate(2),
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant _CropOverlayPainter oldDelegate) {
    return oldDelegate.crop != crop || oldDelegate.accent != accent;
  }
}
