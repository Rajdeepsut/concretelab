import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

class ConcreteMark extends StatelessWidget {
  const ConcreteMark({
    super.key,
    this.size = 36,
    this.dark = true,
  });

  final double size;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: dark ? AppColors.ink : scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(size * 0.28),
        border: dark
            ? null
            : Border.all(color: scheme.outlineVariant.withValues(alpha: 0.7)),
      ),
      child: CustomPaint(
        painter: _MarkPainter(
          top: AppColors.lime,
          left: AppColors.mint,
          right: AppColors.orange,
          dots: dark ? AppColors.ink : scheme.surface,
        ),
      ),
    );
  }
}

class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 20, this.showTagline = false});

  final double size;
  final bool showTagline;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        RichText(
          text: TextSpan(
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontSize: size,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.7,
                  color: scheme.onSurface,
                ),
            children: [
              const TextSpan(text: 'Concrete'),
              TextSpan(
                text: 'Lab',
                style: TextStyle(color: scheme.primary),
              ),
            ],
          ),
        ),
        if (showTagline)
          Text(
            'MIX DESIGN · OFFLINE',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontSize: 9,
                  letterSpacing: 1.4,
                  color: scheme.onSurfaceVariant,
                ),
          ),
      ],
    );
  }
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter({
    required this.top,
    required this.left,
    required this.right,
    required this.dots,
  });

  final Color top;
  final Color left;
  final Color right;
  final Color dots;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final w = s * 0.72;
    final h = s * 0.78;
    final cx = s / 2;
    final topY = s * 0.16;
    final midY = topY + h * 0.26;
    final bottomY = topY + h * 0.62;

    final topPath = Path()
      ..moveTo(cx, topY)
      ..lineTo(cx + w / 2, midY)
      ..lineTo(cx, midY + h * 0.26)
      ..lineTo(cx - w / 2, midY)
      ..close();

    final leftPath = Path()
      ..moveTo(cx - w / 2, midY)
      ..lineTo(cx, midY + h * 0.26)
      ..lineTo(cx, bottomY + h * 0.12)
      ..lineTo(cx - w / 2, bottomY - h * 0.05)
      ..close();

    final rightPath = Path()
      ..moveTo(cx + w / 2, midY)
      ..lineTo(cx, midY + h * 0.26)
      ..lineTo(cx, bottomY + h * 0.12)
      ..lineTo(cx + w / 2, bottomY - h * 0.05)
      ..close();

    canvas.drawPath(topPath, Paint()..color = top);
    canvas.drawPath(leftPath, Paint()..color = left);
    canvas.drawPath(rightPath, Paint()..color = right);

    final dotPaint = Paint()..color = dots.withValues(alpha: 0.55);
    final dotsList = [
      Offset(cx - w * 0.18, midY + h * 0.04),
      Offset(cx + w * 0.14, midY + h * 0.10),
      Offset(cx - w * 0.22, bottomY - h * 0.03),
      Offset(cx + w * 0.18, bottomY - h * 0.08),
      Offset(cx - w * 0.05, bottomY + h * 0.05),
    ];
    for (var i = 0; i < dotsList.length; i++) {
      canvas.drawCircle(dotsList[i], s * (i.isEven ? 0.021 : 0.014), dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _MarkPainter oldDelegate) =>
      oldDelegate.top != top ||
      oldDelegate.left != left ||
      oldDelegate.right != right ||
      oldDelegate.dots != dots;
}
