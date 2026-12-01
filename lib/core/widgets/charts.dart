import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../domain/models/mix_design_result.dart';
import '../format.dart';
import '../theme/app_colors.dart';

Color componentColor(MixComponentKind kind) => switch (kind) {
  MixComponentKind.cement => AppColors.cement,
  MixComponentKind.water => AppColors.water,
  MixComponentKind.fine => AppColors.fine,
  MixComponentKind.coarse => AppColors.coarse,
  MixComponentKind.admixture => AppColors.admixture,
};

IconData componentIcon(MixComponentKind kind) => switch (kind) {
  MixComponentKind.cement => Icons.inventory_2_outlined,
  MixComponentKind.water => Icons.water_drop_outlined,
  MixComponentKind.fine => Icons.grain,
  MixComponentKind.coarse => Icons.landscape_outlined,
  MixComponentKind.admixture => Icons.science_outlined,
};

/// Proportional donut for the absolute mass composition of a mix.
class MixDonut extends StatelessWidget {
  const MixDonut({
    super.key,
    required this.components,
    this.size = 190,
    this.strokeWidth = 22,
    this.centerLabel,
    this.centerValue,
    this.centerUnit,
  });

  final List<MixComponent> components;
  final double size;
  final double strokeWidth;
  final String? centerLabel;
  final String? centerValue;
  final String? centerUnit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size.square(size),
            painter: _DonutPainter(
              components: components,
              strokeWidth: strokeWidth,
              trackColor: scheme.surfaceContainerHigh,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (centerValue != null)
                Text(
                  centerValue!,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                  ),
                ),
              if (centerUnit != null)
                Text(
                  centerUnit!,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    letterSpacing: 0.6,
                  ),
                ),
              if (centerLabel != null) ...[
                const SizedBox(height: 4),
                Text(
                  centerLabel!,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({
    required this.components,
    required this.strokeWidth,
    required this.trackColor,
  });

  final List<MixComponent> components;
  final double strokeWidth;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = math.min(size.width, size.height) / 2 - strokeWidth / 2;
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = trackColor;
    canvas.drawCircle(center, radius, track);

    final total = components.fold<double>(0, (sum, c) => sum + c.mass);
    if (total <= 0) return;

    var start = -math.pi / 2;
    final gap = components.length > 1 ? 0.022 : 0.0;
    for (final component in components) {
      final sweep = component.mass / total * math.pi * 2;
      if (sweep <= 0) continue;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt
        ..color = componentColor(component.kind);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start + gap / 2,
        math.max(0, sweep - gap),
        false,
        paint,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.components != components ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.trackColor != trackColor;
}

class CompositionBar extends StatelessWidget {
  const CompositionBar({
    super.key,
    required this.components,
    this.height = 12,
    this.showLabels = false,
  });

  final List<MixComponent> components;
  final double height;
  final bool showLabels;

  @override
  Widget build(BuildContext context) {
    if (components.isEmpty) return const SizedBox.shrink();
    final total = components.fold<double>(0, (sum, c) => sum + c.mass);
    if (total <= 0) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(height),
          child: SizedBox(
            height: height,
            child: Row(
              children: [
                for (var i = 0; i < components.length; i++) ...[
                  if (i > 0) const SizedBox(width: 2),
                  Expanded(
                    flex: math.max(1, (components[i].percent * 100).round()),
                    child: Container(color: componentColor(components[i].kind)),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (showLabels) ...[
          const SizedBox(height: 10),
          CompositionLegend(components: components, dense: true),
        ],
      ],
    );
  }
}

class CompositionLegend extends StatelessWidget {
  const CompositionLegend({
    super.key,
    required this.components,
    this.dense = false,
    this.showValues = true,
  });

  final List<MixComponent> components;
  final bool dense;
  final bool showValues;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Wrap(
      spacing: dense ? 12 : 18,
      runSpacing: dense ? 6 : 10,
      children: [
        for (final component in components)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: dense ? 7 : 9,
                height: dense ? 7 : 9,
                decoration: BoxDecoration(
                  color: componentColor(component.kind),
                  borderRadius: BorderRadius.circular(2.5),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                component.label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: dense ? 10.5 : 12,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              if (showValues) ...[
                const SizedBox(width: 5),
                Text(
                  '${n(component.percent, decimals: 1)}%',
                  style: TextStyle(
                    fontFamily: 'IBMPlexMono',
                    fontSize: dense ? 9.5 : 10.5,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
              ],
            ],
          ),
      ],
    );
  }
}

/// Horizontal scale comparing the design w/c ratio with the IS 456 limit.
class WcScale extends StatelessWidget {
  const WcScale({
    super.key,
    required this.designWc,
    required this.limitWc,
    this.height = 8,
  });

  final double designWc;
  final double limitWc;
  final double height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final maxWc = math.max(0.7, math.max(designWc, limitWc) + 0.05);
    final marker = (designWc / maxWc).clamp(0.0, 1.0);
    final limit = (limitWc / maxWc).clamp(0.0, 1.0);
    final safe = designWc <= limitWc + 1e-9;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return SizedBox(
              height: 26,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 8,
                    child: Container(
                      height: height,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(height),
                        gradient: LinearGradient(
                          colors: [
                            AppColors.success.withValues(alpha: 0.75),
                            AppColors.warning.withValues(alpha: 0.7),
                            AppColors.danger.withValues(alpha: 0.7),
                          ],
                          stops: [0, limit * 0.92, 1],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: (width * limit - 1).clamp(0, width - 2),
                    top: 2,
                    child: Container(
                      width: 2,
                      height: 20,
                      color: scheme.onSurface.withValues(alpha: 0.65),
                    ),
                  ),
                  Positioned(
                    left: (width * marker - 7).clamp(0, width - 14),
                    top: 0,
                    child: Container(
                      width: 14,
                      height: 24,
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(
                          color: safe ? AppColors.success : AppColors.danger,
                          width: 2.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 2),
        Row(
          children: [
            Text(
              '0.20',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontSize: 9,
                color: scheme.onSurfaceVariant,
                letterSpacing: 0,
              ),
            ),
            const Spacer(),
            Text(
              'IS 456 limit ${n(limitWc, decimals: 2)}',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontSize: 9,
                color: scheme.onSurfaceVariant,
                letterSpacing: 0,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class StepProgress extends StatelessWidget {
  const StepProgress({
    super.key,
    required this.current,
    required this.labels,
    this.onTap,
  });

  final int current;
  final List<String> labels;
  final ValueChanged<int>? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          if (i > 0)
            Expanded(
              child: Container(
                height: 1.5,
                margin: const EdgeInsets.only(bottom: 18),
                color: i <= current
                    ? scheme.primary
                    : scheme.outlineVariant.withValues(alpha: 0.8),
              ),
            ),
          Semantics(
            selected: i == current,
            button: onTap != null,
            label: labels[i],
            child: InkWell(
              onTap: onTap == null ? null : () => onTap!(i),
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: i == current ? 30 : 26,
                      height: i == current ? 30 : 26,
                      decoration: BoxDecoration(
                        color: i <= current
                            ? scheme.primary
                            : scheme.surfaceContainerHigh,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: i <= current
                              ? scheme.primary
                              : scheme.outlineVariant,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: i < current
                          ? Icon(
                              Icons.check_rounded,
                              size: 15,
                              color: scheme.onPrimary,
                            )
                          : Text(
                              '${i + 1}',
                              style: TextStyle(
                                fontFamily: 'IBMPlexMono',
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: i == current
                                    ? scheme.onPrimary
                                    : scheme.onSurfaceVariant,
                              ),
                            ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      labels[i],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontSize: 8.5,
                        letterSpacing: 0.2,
                        fontWeight: i == current
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: i == current
                            ? scheme.onSurface
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class QuantityCard extends StatelessWidget {
  const QuantityCard({
    super.key,
    required this.label,
    required this.value,
    required this.unit,
    required this.kind,
    this.note,
    this.onTap,
  });

  final String label;
  final String value;
  final String unit;
  final MixComponentKind kind;
  final String? note;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = componentColor(kind);
    return Material(
      color: scheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.65)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Icon(componentIcon(kind), size: 14, color: color),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontSize: 9,
                        letterSpacing: 0.4,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    child: Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'IBMPlexMono',
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
                        letterSpacing: -0.5,
                        height: 1,
                      ),
                    ),
                  ),
                  const SizedBox(width: 3),
                  Text(
                    unit,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontSize: 8.5,
                      letterSpacing: 0,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              if (note != null) ...[
                const SizedBox(height: 5),
                Text(
                  note!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontSize: 9,
                    letterSpacing: 0,
                    color: color,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class MetricTile extends StatelessWidget {
  const MetricTile({
    super.key,
    required this.label,
    required this.value,
    this.unit,
    this.icon,
    this.color,
  });

  final String label;
  final String value;
  final String? unit;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = color ?? scheme.primary;
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 13, color: accent),
                const SizedBox(width: 5),
              ],
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontSize: 9,
                    letterSpacing: 0.4,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'IBMPlexMono',
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                    letterSpacing: -0.4,
                    height: 1,
                  ),
                ),
              ),
              if (unit != null) ...[
                const SizedBox(width: 3),
                Text(
                  unit!,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontSize: 8,
                    letterSpacing: 0,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class CheckRing extends StatelessWidget {
  const CheckRing({
    super.key,
    required this.passed,
    required this.total,
    this.size = 56,
  });

  final int passed;
  final int total;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fraction = total <= 0 ? 0.0 : passed / total;
    final color = fraction >= 1
        ? AppColors.success
        : fraction >= 0.7
        ? AppColors.warning
        : AppColors.danger;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size.square(size),
            painter: _RingPainter(
              fraction: fraction,
              color: color,
              track: scheme.surfaceContainerHigh,
            ),
          ),
          Text(
            '$passed/$total',
            style: TextStyle(
              fontFamily: 'IBMPlexMono',
              fontSize: size * 0.2,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.fraction,
    required this.color,
    required this.track,
  });

  final double fraction;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 4;
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..color = track;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawCircle(center, radius, trackPaint);
    if (fraction > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        math.pi * 2 * fraction.clamp(0.0, 1.0),
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.fraction != fraction ||
      oldDelegate.color != color ||
      oldDelegate.track != track;
}

/// A subtle blueprint grid used behind hero cards.
class BlueprintPainter extends CustomPainter {
  const BlueprintPainter({
    required this.lineColor,
    this.step = 22,
    this.accent,
  });

  final Color lineColor;
  final double step;
  final Color? accent;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 0.7;
    for (var x = 0.0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = 0.0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
    if (accent != null) {
      final accentPaint = Paint()
        ..color = accent!
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1;
      canvas.drawCircle(
        Offset(size.width * 0.82, size.height * 0.2),
        size.width * 0.26,
        accentPaint,
      );
      canvas.drawCircle(
        Offset(size.width * 0.82, size.height * 0.2),
        size.width * 0.17,
        accentPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant BlueprintPainter oldDelegate) =>
      oldDelegate.lineColor != lineColor ||
      oldDelegate.step != step ||
      oldDelegate.accent != accent;
}
