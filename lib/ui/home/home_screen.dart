import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/brand.dart';
import '../../core/widgets/charts.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/fields.dart';
import '../../core/widgets/screen_header.dart';
import '../../data/app_repository.dart';
import '../../data/app_settings.dart';
import '../../data/demo_data.dart';
import '../navigation.dart';
import '../widgets/design_card.dart';
import '../widgets/dialogs.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.onOpenProjects,
    this.onOpenLibrary,
    this.onOpenSettings,
  });

  final VoidCallback? onOpenProjects;
  final VoidCallback? onOpenLibrary;
  final VoidCallback? onOpenSettings;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _busy = false;

  Future<void> _openExample() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final repository = context.read<AppRepository>();
      final record = await DemoData.createWorkedExample(repository);
      if (!mounted) return;
      await openResult(context, record.id!);
    } catch (error) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Could not create the worked example: $error',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repository = context.watch<AppRepository>();
    final settings = context.watch<AppSettings>();
    final summaries = repository.projectSummaries;
    final designs = repository.recentDesigns;
    final passed = designs.where((d) => d.result.meetsDurability).length;
    final scheme = Theme.of(context).colorScheme;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: repository.refresh,
        child: PageScroll(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          children: [
            BrandHeader(
              actions: [
                if (settings.preparedBy.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Tooltip(
                      message: 'Prepared by ${settings.preparedBy}',
                      child: CircleAvatar(
                        radius: 17,
                        backgroundColor: scheme.primaryContainer,
                        child: Text(
                          initials(settings.preparedBy),
                          style: TextStyle(
                            fontFamily: 'IBMPlexMono',
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                    ),
                  ),
                IconButton(
                  onPressed: widget.onOpenSettings,
                  tooltip: 'Settings',
                  icon: const Icon(Icons.tune_rounded),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _HeroCard(
              onNewDesign: () => openNewDesign(context),
              onWorkedExample: _openExample,
              busy: _busy,
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    label: 'Projects',
                    value: '${summaries.length}',
                    icon: Icons.folder_outlined,
                    color: AppColors.oxide,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    label: 'Mix designs',
                    value: '${designs.length}',
                    icon: Icons.science_outlined,
                    color: AppColors.water,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    label: 'Checks passed',
                    value: designs.isEmpty ? '—' : '$passed/${designs.length}',
                    icon: Icons.verified_outlined,
                    color: designs.isEmpty
                        ? AppColors.stone
                        : passed == designs.length
                        ? AppColors.success
                        : AppColors.warning,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            SectionHeader(
              eyebrow: 'History',
              title: 'Recent mix designs',
              subtitle: designs.isEmpty
                  ? 'Saved designs appear here with their revision history.'
                  : 'Reopen a design to review the steps or export a report.',
              action: designs.isEmpty
                  ? null
                  : TextButton(
                      onPressed: widget.onOpenProjects,
                      child: const Text('View all'),
                    ),
            ),
            const SizedBox(height: 12),
            if (designs.isEmpty)
              EmptyState(
                icon: Icons.science_outlined,
                title: 'No mixes yet',
                message:
                    'Start with your own materials, or load the IS 10262 worked example to see every calculation.',
                action: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: () => openNewDesign(context),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('New mix design'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _openExample,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Worked example'),
                    ),
                  ],
                ),
              )
            else
              Column(
                children: [
                  for (var i = 0; i < designs.length && i < 3; i++) ...[
                    DesignCard(
                      design: designs[i],
                      projectName: repository
                          .projectById(designs[i].projectId)
                          ?.name,
                      onTap: () => openResult(context, designs[i].id!),
                    ),
                    if (i < designs.length - 1 && i < 2)
                      const SizedBox(height: 10),
                  ],
                ],
              ),
            const SizedBox(height: 28),
            SectionHeader(
              eyebrow: 'Workspace',
              title: 'Keep the site context',
              subtitle:
                  'Projects, material presets and reference tables stay available offline.',
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _QuickCard(
                    icon: Icons.folder_copy_outlined,
                    title: 'Projects',
                    subtitle:
                        '${summaries.length} ${plural(summaries.length, 'project')} · ${designs.length} ${plural(designs.length, 'mix', 'mixes')}',
                    color: AppColors.oxide,
                    onTap: widget.onOpenProjects,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickCard(
                    icon: Icons.menu_book_outlined,
                    title: 'Materials & tables',
                    subtitle:
                        '${repository.materials.length} ${plural(repository.materials.length, 'preset')} · IS reference',
                    color: AppColors.orange,
                    onTap: widget.onOpenLibrary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            const _ReferenceStrip(),
          ],
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.onNewDesign,
    required this.onWorkedExample,
    required this.busy,
  });

  final VoidCallback onNewDesign;
  final VoidCallback onWorkedExample;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.oxideDeep, AppColors.ink],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: BlueprintPainter(
                  lineColor: Colors.white.withValues(alpha: 0.045),
                  accent: AppColors.lime.withValues(alpha: 0.10),
                ),
              ),
            ),
            Positioned(
              right: -18,
              top: -18,
              child: Opacity(
                opacity: 0.13,
                child: Transform.rotate(
                  angle: 0.18,
                  child: const ConcreteMark(size: 148),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.lime,
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          'IS 10262:2019',
                          style: textTheme.labelSmall?.copyWith(
                            fontSize: 9.5,
                            letterSpacing: 0.7,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 7),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.14),
                          ),
                        ),
                        child: Text(
                          'IS 456:2000',
                          style: textTheme.labelSmall?.copyWith(
                            fontSize: 9.5,
                            letterSpacing: 0.7,
                            color: Colors.white.withValues(alpha: 0.8),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Design a mix\nthat holds up.',
                    style: textTheme.displaySmall?.copyWith(
                      color: Colors.white,
                      fontSize: 36,
                      height: 1.02,
                      letterSpacing: -1.2,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Text(
                      'Proportion, check and batch concrete with a transparent IS-based workflow. Every step is shown.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.68),
                        height: 1.45,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      FilledButton.icon(
                        onPressed: onNewDesign,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.lime,
                          foregroundColor: AppColors.ink,
                        ),
                        icon: const Icon(Icons.add_rounded, size: 20),
                        label: const Text('New mix design'),
                      ),
                      OutlinedButton.icon(
                        onPressed: busy ? null : onWorkedExample,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.22),
                          ),
                        ),
                        icon: busy
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.play_arrow_rounded, size: 19),
                        label: const Text('Worked example'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 13,
                        color: Colors.white.withValues(alpha: 0.45),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Offline · no account · data stays on this device',
                        style: textTheme.labelSmall?.copyWith(
                          fontSize: 9,
                          letterSpacing: 0.2,
                          color: Colors.white.withValues(alpha: 0.45),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 11),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.65)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: color),
          const SizedBox(height: 9),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'IBMPlexMono',
              fontSize: 18,
              height: 1,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.5,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontSize: 8.5,
              letterSpacing: 0.3,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickCard extends StatelessWidget {
  const _QuickCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            maxLines: 2,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 11,
              color: scheme.onSurfaceVariant,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReferenceStrip extends StatelessWidget {
  const _ReferenceStrip();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.55)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.gavel_outlined, size: 17, color: scheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Calculations follow IS 10262:2019 and IS 456:2000. Results are a design aid — confirm with trial mixes and the current BIS standards before construction.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 11,
                height: 1.45,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
