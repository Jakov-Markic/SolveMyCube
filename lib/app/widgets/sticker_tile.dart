import 'package:flutter/material.dart';

import '../theme/cube_colors.dart';

/// One flat sticker: radius 10 % of its size; an empty sticker is a dashed
/// outline. [highlighted] draws the error/selection ring.
class StickerTile extends StatelessWidget {
  const StickerTile({
    super.key,
    required this.color,
    this.size = 48,
    this.highlighted = false,
    this.onTap,
    this.semanticLabel,
  });

  final Color? color;
  final double size;
  final bool highlighted;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ring = CubeColors.of(context).highlight;
    final radius = BorderRadius.circular(size * 0.1);
    return Semantics(
      button: onTap != null,
      label: semanticLabel,
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox.square(
          dimension: size,
          child: color == null
              ? CustomPaint(painter: _DashedBorder(scheme.onSurfaceVariant, size * 0.1))
              : DecoratedBox(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: radius,
                    border: highlighted
                        ? Border.all(color: ring, width: 3)
                        : Border.all(color: scheme.outlineVariant, width: 0.5),
                  ),
                ),
        ),
      ),
    );
  }
}

class _DashedBorder extends CustomPainter {
  const _DashedBorder(this.color, this.radius);

  final Color color;
  final double radius;

  static const double _dash = 6;
  static const double _gap = 4;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)).deflate(0.75);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final metric in (Path()..addRRect(rect)).computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += _dash + _gap) {
        canvas.drawPath(metric.extractPath(d, d + _dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder old) => old.color != color;
}
