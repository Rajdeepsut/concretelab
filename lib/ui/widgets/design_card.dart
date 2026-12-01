import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../data/design_record.dart';

class DesignCard extends StatelessWidget {
  const DesignCard({
    super.key,
    required this.design,
    required this.onTap,
    this.projectName,
    this.showProject = true,
    this.trailing,
  });

  final DesignRecord design;
  final VoidCallback onTap;
  final String? projectName;
  final bool showProject;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final result = design.result;
    final ok = result.meetsDurability;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(14, 14, 12, 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GradeBadge(grade: design.gradeLabel, large: true),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  design.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (showProject && (projectName?.isNotEmpty ?? false)) ...[
                  const SizedBox(height: 2),
                  Text(
                    projectName!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontSize: 11.5,
                    ),
                  ),
                ],
                const SizedBox(height: 7),
                Wrap(
                  spacing: 10,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _Meta(
                      icon: Icons.opacity_outlined,
                      text: 'w/c ${n(result.designWc, decimals: 2)}',
                    ),
                    _Meta(
                      icon: Icons.inventory_2_outlined,
                      text: '${n(result.cementContent, decimals: 0)} kg/m³',
                    ),
                    _Meta(
                      icon: Icons.event_outlined,
                      text: fmtDateShort(design.createdAt),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              trailing ??
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(top: 4),
                    decoration: BoxDecoration(
                      color: ok ? AppColors.success : AppColors.danger,
                      shape: BoxShape.circle,
                    ),
                  ),
              const SizedBox(height: 20),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: scheme.onSurfaceVariant),
        const SizedBox(width: 3),
        Text(
          text,
          style: TextStyle(
            fontFamily: 'IBMPlexMono',
            fontSize: 10,
            fontWeight: FontWeight.w500,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
