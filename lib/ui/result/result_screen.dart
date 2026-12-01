import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/charts.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/fields.dart';
import '../../data/app_repository.dart';
import '../../data/app_settings.dart';
import '../../data/design_record.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/mix_design_result.dart';
import '../../services/report_service.dart';
import '../navigation.dart';
import '../widgets/dialogs.dart';

class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key, required this.designId});

  final int designId;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  double? _batchVolume;
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (error) {
      if (mounted) {
        showAppSnackBar(context, 'Something went wrong: $error', error: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _preview(DesignRecord design) => _run(() async {
        final repository = context.read<AppRepository>();
        await MixReportService.preview(
          design: design,
          project: repository.projectById(design.projectId),
          settings: context.read<AppSettings>(),
        );
      });

  Future<void> _share(DesignRecord design) => _run(() async {
        final repository = context.read<AppRepository>();
        await MixReportService.share(
          design: design,
          project: repository.projectById(design.projectId),
          settings: context.read<AppSettings>(),
        );
      });

  Future<void> _edit(DesignRecord design) async {
    await openEditDesign(context, design);
  }

  Future<void> _duplicate(DesignRecord design) async {
    final navigator = Navigator.of(context);
    final repository = context.read<AppRepository>();
    final copy = await repository.duplicateDesign(design);
    if (!mounted) return;
    showAppSnackBar(context, 'Revision duplicated.');
    await navigator.pushReplacement<void, void>(
      MaterialPageRoute(
        builder: (_) => ResultScreen(designId: copy.id!),
      ),
    );
  }

  Future<void> _delete(DesignRecord design) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete this mix?',
      message:
          'Revision “${design.title}” will be permanently removed from this device. This cannot be undone.',
      confirmLabel: 'Delete mix',
    );
    if (!confirmed || !mounted) return;
    final navigator = Navigator.of(context);
    await context.read<AppRepository>().deleteDesign(design.id!);
    if (mounted) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final repository = context.watch<AppRepository>();
    final design = repository.designById(widget.designId);
    final theme = Theme.of(context);

    if (design == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Mix design')),
        body: const EmptyState(
          title: 'Design not found',
          message: 'This revision may have been deleted from the device.',
          icon: Icons.description_outlined,
        ),
      );
    }

    final result = design.result;
    final project = repository.projectById(design.projectId);
    final batchVolume = _batchVolume ?? design.input.batchVolume;

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mix design'),
          actions: [
            IconButton(
              tooltip: 'Preview or print PDF',
              onPressed: _busy ? null : () => _preview(design),
              icon: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.picture_as_pdf_outlined),
            ),
            PopupMenuButton<String>(
              tooltip: 'More actions',
              onSelected: (value) => switch (value) {
                'share' => _share(design),
                'edit' => _edit(design),
                'duplicate' => _duplicate(design),
                'delete' => _delete(design),
                _ => null,
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'share',
                  child: _MenuRow(
                    icon: Icons.ios_share_rounded,
                    label: 'Share PDF report',
                  ),
                ),
                const PopupMenuItem(
                  value: 'edit',
                  child: _MenuRow(
                    icon: Icons.tune_rounded,
                    label: 'Edit & recalculate',
                  ),
                ),
                const PopupMenuItem(
                  value: 'duplicate',
                  child: _MenuRow(
                    icon: Icons.copy_all_outlined,
                    label: 'Duplicate revision',
                  ),
                ),
                const PopupMenuDivider(),
                PopupMenuItem(
                  value: 'delete',
                  child: _MenuRow(
                    icon: Icons.delete_outline_rounded,
                    label: 'Delete mix',
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 4),
          ],
        ),
        body: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 860),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
                    child: _ResultHero(design: design, projectName: project?.name),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 860),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _QuantityRail(
                      design: design,
                      onBatching: () =>
                          DefaultTabController.of(context).animateTo(3),
                    ),
                  ),
                ),
              ),
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: _TabHeaderDelegate(
                tabBar: const TabBar(
                  tabAlignment: TabAlignment.fill,
                  tabs: [
                    Tab(text: 'Overview'),
                    Tab(text: 'Steps'),
                    Tab(text: 'Checks'),
                    Tab(text: 'Batching'),
                  ],
                ),
                background: theme.colorScheme.surface,
              ),
            ),
          ],
          body: TabBarView(
            children: [
              _OverviewTab(
                design: design,
                projectName: project?.name,
              ),
              _StepsTab(result: result),
              _ChecksTab(result: result),
              _BatchingTab(
                design: design,
                batchVolume: batchVolume,
                onBatchVolumeChanged: (value) =>
                    setState(() => _batchVolume = value),
                onDefaultBatchVolume: () =>
                    setState(() => _batchVolume = design.input.batchVolume),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _TabHeaderDelegate({required this.tabBar, required this.background});

  final TabBar tabBar;
  final Color background;

  @override
  double get minExtent => 50;

  @override
  double get maxExtent => 50;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return ColoredBox(
      color: background,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: tabBar,
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _TabHeaderDelegate oldDelegate) =>
      oldDelegate.tabBar != tabBar || oldDelegate.background != background;
}

class _ResultHero extends StatelessWidget {
  const _ResultHero({required this.design, this.projectName});

  final DesignRecord design;
  final String? projectName;

  @override
  Widget build(BuildContext context) {
    final result = design.result;
    final passed = result.meetsDurability;
    final statusColor = passed ? AppColors.lime : const Color(0xFFFFC2B8);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [AppColors.oxideDeep, AppColors.ink],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: BlueprintPainter(
                lineColor: Colors.white.withValues(alpha: 0.045),
                accent: AppColors.mint.withValues(alpha: 0.16),
                step: 26,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.lime,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Text(
                        design.gradeLabel,
                        style: const TextStyle(
                          fontFamily: 'IBMPlexMono',
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                          height: 1,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            design.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  height: 1.2,
                                ),
                          ),
                          if (projectName != null && projectName!.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              projectName!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.7),
                                    fontSize: 11.5,
                                  ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    _HeroMetric(
                      label: 'FREE W/C',
                      value: n(result.designWc, decimals: 3),
                      unit: 'ratio',
                    ),
                    _HeroMetric(
                      label: 'CEMENT',
                      value: n(result.cementContent, decimals: 0),
                      unit: 'kg/m³',
                    ),
                    _HeroMetric(
                      label: 'MIX RATIO',
                      value: result.mixRatioString,
                      unit: 'C : FA : CA',
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Icon(
                      Icons.event_outlined,
                      size: 12,
                      color: Colors.white.withValues(alpha: 0.55),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      fmtDate(design.createdAt),
                      style: TextStyle(
                        fontFamily: 'IBMPlexMono',
                        fontSize: 9.5,
                        color: Colors.white.withValues(alpha: 0.55),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'IS 10262',
                      style: TextStyle(
                        fontFamily: 'IBMPlexMono',
                        fontSize: 9.5,
                        color: Colors.white.withValues(alpha: 0.55),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            passed
                                ? Icons.verified_rounded
                                : Icons.error_outline_rounded,
                            size: 10,
                            color: statusColor,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            passed ? 'CHECKS PASS' : 'REVIEW',
                            style: TextStyle(
                              fontFamily: 'IBMPlexMono',
                              fontSize: 7.5,
                              fontWeight: FontWeight.w700,
                              color: statusColor,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    if (design.id != null)
                      Text(
                        'REV ${design.id.toString().padLeft(3, '0')}',
                        style: TextStyle(
                          fontFamily: 'IBMPlexMono',
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.55),
                          letterSpacing: 0.5,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({
    required this.label,
    required this.value,
    required this.unit,
  });

  final String label;
  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Barlow',
              fontSize: 8.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
              color: Colors.white.withValues(alpha: 0.55),
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: const TextStyle(
                fontFamily: 'IBMPlexMono',
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: Colors.white,
                letterSpacing: -0.4,
                height: 1.1,
              ),
            ),
          ),
          Text(
            unit,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Barlow',
              fontSize: 8.5,
              color: Colors.white.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuantityRail extends StatelessWidget {
  const _QuantityRail({required this.design, required this.onBatching});

  final DesignRecord design;
  final VoidCallback onBatching;

  @override
  Widget build(BuildContext context) {
    final result = design.result;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'PER CUBIC METRE',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      letterSpacing: 1.2,
                    ),
              ),
            ),
            TextButton.icon(
              onPressed: onBatching,
              icon: const Icon(Icons.scale_outlined, size: 15),
              label: const Text('Batch quantities'),
            ),
          ],
        ),
        SizedBox(
          height: 96,
          child: ListView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            children: [
              _QuantityChip(
                label: 'Cement',
                value: n(result.cementContent, decimals: 0),
                unit: 'kg',
                color: AppColors.cement,
              ),
              _QuantityChip(
                label: 'Water',
                value: n(result.waterContent, decimals: 1),
                unit: 'kg',
                color: AppColors.water,
              ),
              _QuantityChip(
                label: 'Fine agg.',
                value: n(result.faMass, decimals: 0),
                unit: 'kg',
                color: AppColors.fine,
              ),
              _QuantityChip(
                label: 'Coarse agg.',
                value: n(result.caMass, decimals: 0),
                unit: 'kg',
                color: AppColors.coarse,
              ),
              if (result.admixtureContent > 0)
                _QuantityChip(
                  label: 'Admixture',
                  value: n(result.admixtureContent, decimals: 2),
                  unit: 'kg',
                  color: AppColors.admixture,
                ),
              _QuantityChip(
                label: 'Cement bags',
                value: n(result.cementBagsPerM3, decimals: 1),
                unit: '× 50 kg',
                color: AppColors.oxide,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuantityChip extends StatelessWidget {
  const _QuantityChip({
    required this.label,
    required this.value,
    required this.unit,
    required this.color,
  });

  final String label;
  final String value;
  final String unit;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 112,
      margin: const EdgeInsets.only(right: 8, bottom: 4),
      padding: const EdgeInsets.fromLTRB(11, 9, 11, 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.65),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontSize: 8.5,
                        letterSpacing: 0.3,
                        color: scheme.onSurfaceVariant,
                      ),
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'IBMPlexMono',
              fontSize: 15.5,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
              letterSpacing: -0.5,
              height: 1,
            ),
          ),
          Text(
            unit,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontSize: 8,
                  letterSpacing: 0,
                  color: scheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }
}

class _OverviewTab extends StatelessWidget {
  const _OverviewTab({required this.design, this.projectName});

  final DesignRecord design;
  final String? projectName;

  @override
  Widget build(BuildContext context) {
    final result = design.result;
    final input = design.input;
    final scheme = Theme.of(context).colorScheme;
    return PageScroll(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 40),
      maxWidth: 860,
      children: [
        const SectionHeader(
          eyebrow: 'Design summary',
          title: 'The proportions at a glance',
          subtitle:
              'Every figure below is recomputed from the saved inputs, so the history stays reproducible.',
        ),
        const SizedBox(height: 14),
        _MetricGrid(
          items: [
            _Metric(
              label: 'Target mean strength',
              value: n(result.targetStrength, decimals: 1),
              unit: 'N/mm²',
              icon: Icons.trending_up_rounded,
            ),
            _Metric(
              label: 'Free w/c ratio',
              value: n(result.designWc, decimals: 3),
              unit: 'ratio',
              icon: Icons.opacity_outlined,
            ),
            _Metric(
              label: 'Water content',
              value: n(result.waterContent, decimals: 1),
              unit: 'kg/m³',
              icon: Icons.water_drop_outlined,
            ),
            _Metric(
              label: 'Cement content',
              value: n(result.cementContent, decimals: 0),
              unit: 'kg/m³',
              icon: Icons.inventory_2_outlined,
            ),
            _Metric(
              label: 'Entrapped air',
              value: n(result.airPercent, decimals: 1),
              unit: '%',
              icon: Icons.bubble_chart_outlined,
            ),
            _Metric(
              label: 'Total mass',
              value: n(result.totalMass, decimals: 0),
              unit: 'kg/m³',
              icon: Icons.scale_outlined,
            ),
            _Metric(
              label: 'Admixture',
              value: result.admixtureContent > 0
                  ? n(result.admixtureContent, decimals: 2)
                  : '—',
              unit: 'kg/m³',
              icon: Icons.science_outlined,
            ),
            _Metric(
              label: 'Cement bags',
              value: n(result.cementBagsPerM3, decimals: 1),
              unit: 'per m³',
              icon: Icons.inventory_outlined,
            ),
          ],
        ),
        const SizedBox(height: 18),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(
                title: 'Mass composition',
                subtitle: 'Share of each ingredient in the SSD mix by mass.',
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final chart = MixDonut(
                    components: result.composition,
                    size: 176,
                    strokeWidth: 20,
                    centerValue: n(result.totalMass, decimals: 0),
                    centerUnit: 'kg/m³',
                    centerLabel: 'TOTAL',
                  );
                  final legend = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CompositionBar(components: result.composition),
                      const SizedBox(height: 16),
                      CompositionLegend(components: result.composition),
                      const SizedBox(height: 12),
                      Text(
                        'Mix ratio  ${result.mixRatioString}',
                        style: TextStyle(
                          fontFamily: 'IBMPlexMono',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: scheme.primary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Cement : fine aggregate : coarse aggregate',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontSize: 10.5,
                              color: scheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  );
                  if (constraints.maxWidth < 470) {
                    return Column(
                      children: [
                        Center(child: chart),
                        const SizedBox(height: 18),
                        legend,
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      chart,
                      const SizedBox(width: 24),
                      Expanded(child: legend),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(
                title: 'Water–cement basis',
                subtitle:
                    'The free w/c is the lower of the Fig. 1 estimate and the IS 456 durability limit (or the manual value).',
              ),
              const SizedBox(height: 16),
              WcScale(
                designWc: result.designWc,
                limitWc: result.durabilityMaxWc,
              ),
              const SizedBox(height: 14),
              KeyValueRow(
                label: 'Fig. 1 estimate',
                value: n(result.fig1Wc, decimals: 4),
                unit: 'w/c',
              ),
              const Divider(height: 1),
              KeyValueRow(
                label: 'IS 456 durability limit',
                value: n(result.durabilityMaxWc, decimals: 2),
                unit: 'max',
              ),
              const Divider(height: 1),
              KeyValueRow(
                label: 'Adopted free w/c',
                value: n(result.designWc, decimals: 4),
                valueColor: scheme.primary,
              ),
              const SizedBox(height: 6),
              InfoBanner(
                message: result.wcBasis,
                tone: BannerTone.info,
                icon: Icons.rule_rounded,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(
                title: 'Design basis',
                subtitle: 'Context and material assumptions used by the engine.',
              ),
              const SizedBox(height: 10),
              KeyValueRow(
                label: 'Grade / member',
                value: '${input.grade.label} · ${input.memberType.short}',
              ),
              KeyValueRow(
                label: 'Exposure class',
                value: input.exposure.label,
              ),
              KeyValueRow(
                label: 'Site control',
                value: input.siteControl.label,
              ),
              KeyValueRow(
                label: 'Slump / placement',
                value: '${input.slumpMm} mm · ${input.placement.label}',
              ),
              KeyValueRow(
                label: 'Cement',
                value:
                    '${input.cementType.label} · SG ${n(input.cementSg, decimals: 2)}',
              ),
              KeyValueRow(
                label: 'Fine aggregate',
                value:
                    '${input.faType.label} · ${input.faZone.label} · SG ${n(input.faSg, decimals: 2)}',
              ),
              KeyValueRow(
                label: 'Coarse aggregate',
                value:
                    '${input.caNominalSize} mm ${input.caShape.label.toLowerCase()} · SG ${n(input.caSg, decimals: 2)}',
              ),
              KeyValueRow(
                label: 'Admixture',
                value: input.hasAdmixture
                    ? '${input.admixtureType.label} · ${n(input.admixtureDosagePercent, decimals: 2)}%'
                    : 'None',
              ),
              if (projectName != null && projectName!.isNotEmpty)
                KeyValueRow(label: 'Project', value: projectName!),
              KeyValueRow(
                label: 'Saved',
                value: fmtDateTime(design.updatedAt),
                mono: false,
              ),
            ],
          ),
        ),
        if (result.warnings.isNotEmpty) ...[
          const SizedBox(height: 12),
          InfoBanner(
            title: 'Review these points',
            message: result.warnings.join('\n\n'),
            tone: BannerTone.warning,
            icon: Icons.warning_amber_rounded,
          ),
        ],
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(
                title: 'Assumptions',
                subtitle: 'Held constant while proportioning this mix.',
              ),
              const SizedBox(height: 10),
              for (final assumption in result.assumptions) _Bullet(assumption),
            ],
          ),
        ),
      ],
    );
  }
}

class _Metric {
  const _Metric({
    required this.label,
    required this.value,
    required this.unit,
    required this.icon,
  });

  final String label;
  final String value;
  final String unit;
  final IconData icon;
}

class _MetricGrid extends StatelessWidget {
  const _MetricGrid({required this.items});

  final List<_Metric> items;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 700
            ? 4
            : constraints.maxWidth >= 430
                ? 2
                : 2;
        const spacing = 8.0;
        final width = (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final item in items)
              SizedBox(
                width: width,
                child: MetricTile(
                  label: item.label,
                  value: item.value,
                  unit: item.unit,
                  icon: item.icon,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _StepsTab extends StatelessWidget {
  const _StepsTab({required this.result});

  final MixDesignResult result;

  @override
  Widget build(BuildContext context) {
    return PageScroll(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 40),
      maxWidth: 860,
      children: [
        SectionHeader(
          eyebrow: 'Transparent working',
          title: '${result.steps.length} calculation steps',
          subtitle:
              'Each step shows the clause, the formula, the substitution and the adopted value. No black box.',
        ),
        const SizedBox(height: 12),
        const InfoBanner(
          message:
              'IS 10262:2019 is a design aid: trial mixes 1–4 must still be cast, tested and the free w/c adjusted by about ±10% before adoption on site.',
          tone: BannerTone.info,
          icon: Icons.menu_book_outlined,
        ),
        const SizedBox(height: 14),
        for (final step in result.steps) ...[
          _StepCard(step: step),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({required this.step});

  final CalcStep step;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.65)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              border: Border(
                bottom: BorderSide(
                  color: scheme.outlineVariant.withValues(alpha: 0.55),
                ),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    '${step.number}',
                    style: TextStyle(
                      fontFamily: 'IBMPlexMono',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: scheme.onPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        step.title,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        step.reference,
                        style: TextStyle(
                          fontFamily: 'IBMPlexMono',
                          fontSize: 9.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  step.narrative,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.5,
                      ),
                ),
                if (step.formula != null) ...[
                  const SizedBox(height: 9),
                  _FormulaBox(text: step.formula!),
                ],
                if (step.substitution != null) ...[
                  const SizedBox(height: 5),
                  Text(
                    step.substitution!,
                    style: TextStyle(
                      fontFamily: 'IBMPlexMono',
                      fontSize: 11,
                      color: scheme.onSurfaceVariant,
                      height: 1.45,
                    ),
                  ),
                ],
                if (step.details.isNotEmpty) ...[
                  const SizedBox(height: 9),
                  Wrap(
                    spacing: 12,
                    runSpacing: 5,
                    children: [
                      for (final detail in step.details)
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: '${detail.label}: ',
                                style: TextStyle(color: scheme.onSurfaceVariant),
                              ),
                              TextSpan(
                                text:
                                    '${detail.value}${detail.unit == null ? '' : ' ${detail.unit}'}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                fontSize: 11,
                              ),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          step.resultLabel,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                fontSize: 9,
                                letterSpacing: 0.5,
                                color: scheme.onPrimaryContainer,
                              ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        step.resultValue,
                        style: TextStyle(
                          fontFamily: 'IBMPlexMono',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: scheme.primary,
                        ),
                      ),
                      if (step.resultUnit != null) ...[
                        const SizedBox(width: 3),
                        Text(
                          step.resultUnit!,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                fontSize: 8.5,
                                letterSpacing: 0,
                                color: scheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FormulaBox extends StatelessWidget {
  const _FormulaBox({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'IBMPlexMono',
          fontSize: 11,
          height: 1.45,
          color: scheme.onSurface,
        ),
      ),
    );
  }
}

class _ChecksTab extends StatelessWidget {
  const _ChecksTab({required this.result});

  final MixDesignResult result;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final passed = result.passedChecks;
    final total = result.checks.length;
    final status = result.meetsDurability
        ? BannerTone.success
        : BannerTone.danger;
    return PageScroll(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 40),
      maxWidth: 860,
      children: [
        SectionHeader(
          eyebrow: 'IS 456 durability',
          title: result.meetsDurability
              ? 'All mandatory checks pass'
              : 'Design needs review',
          subtitle:
              'The w/c limit, minimum cement content, grade and cement ceiling are checked against the exposure class.',
        ),
        const SizedBox(height: 14),
        AppCard(
          child: Row(
            children: [
              CheckRing(passed: passed, total: total, size: 66),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      result.meetsDurability
                          ? 'Ready for trial mixes'
                          : 'Resolve the failing checks',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$passed passing · ${result.warningChecks} to review · ${result.failedChecks} failing',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Minimum cement ${n(result.minimumCement, decimals: 0)} kg/m³ · maximum ${n(result.maximumCement, decimals: 0)} kg/m³',
                      style: TextStyle(
                        fontFamily: 'IBMPlexMono',
                        fontSize: 10,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final check in result.checks) ...[
          _CheckCard(check: check),
          const SizedBox(height: 9),
        ],
        const SizedBox(height: 4),
        InfoBanner(
          message:
              'Checks reflect IS 456:2000 Table 5 for the selected exposure and member type. Additional project specifications may be stricter.',
          tone: status == BannerTone.danger ? BannerTone.warning : BannerTone.info,
          icon: Icons.gavel_rounded,
        ),
      ],
    );
  }
}

class _CheckCard extends StatelessWidget {
  const _CheckCard({required this.check});

  final DesignCheck check;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (tone, icon) = switch (check.status) {
      CheckStatus.pass => (AppColors.success, Icons.check_circle_rounded),
      CheckStatus.warn => (AppColors.warning, Icons.error_outline_rounded),
      CheckStatus.fail => (AppColors.danger, Icons.cancel_rounded),
      CheckStatus.info => (AppColors.water, Icons.info_rounded),
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.65)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 19, color: tone),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            check.title,
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusBadge(status: check.status),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      check.reference,
                      style: TextStyle(
                        fontFamily: 'IBMPlexMono',
                        fontSize: 9,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _CheckValue(
                    label: 'REQUIREMENT',
                    value: check.requirement,
                  ),
                ),
                Container(
                  width: 1,
                  height: 30,
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  color: scheme.outlineVariant,
                ),
                Expanded(
                  child: _CheckValue(
                    label: 'PROVIDED',
                    value: check.provided,
                    color: tone,
                  ),
                ),
              ],
            ),
          ),
          if (check.note != null) ...[
            const SizedBox(height: 7),
            Text(
              check.note!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.4,
                  ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CheckValue extends StatelessWidget {
  const _CheckValue({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontSize: 7.5,
                letterSpacing: 0.7,
                color: scheme.onSurfaceVariant,
              ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'IBMPlexMono',
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: color ?? scheme.onSurface,
          ),
        ),
      ],
    );
  }
}

class _BatchingTab extends StatelessWidget {
  const _BatchingTab({
    required this.design,
    required this.batchVolume,
    required this.onBatchVolumeChanged,
    required this.onDefaultBatchVolume,
  });

  final DesignRecord design;
  final double batchVolume;
  final ValueChanged<double> onBatchVolumeChanged;
  final VoidCallback onDefaultBatchVolume;

  @override
  Widget build(BuildContext context) {
    final result = design.result;
    final moisture = result.moisture;
    final scheme = Theme.of(context).colorScheme;
    final totalBatch = result.totalMass * batchVolume +
        (moisture.applied ? moisture.fine.wetMass + moisture.coarse.wetMass -
            result.faMass - result.caMass : 0);

    return PageScroll(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 40),
      maxWidth: 860,
      children: [
        const SectionHeader(
          eyebrow: 'Site batching',
          title: 'Weigh this batch',
          subtitle:
              'Quantities scale linearly with volume. Adjust the trial batch size, then apply the aggregate moisture correction.',
        ),
        const SizedBox(height: 14),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Batch volume',
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Design default ${n(design.input.batchVolume, decimals: 3)} m³',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${n(batchVolume, decimals: 3)} m³',
                    style: TextStyle(
                      fontFamily: 'IBMPlexMono',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: scheme.primary,
                    ),
                  ),
                ],
              ),
              Slider(
                value: batchVolume.clamp(0.01, 0.5).toDouble(),
                min: 0.01,
                max: 0.5,
                divisions: 98,
                label: '${n(batchVolume, decimals: 3)} m³',
                onChanged: onBatchVolumeChanged,
              ),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  for (final preset in const [0.025, 0.05, 0.1, 0.15, 0.25])
                    ChoiceChip(
                      label: Text('${n(preset, decimals: 3)} m³'),
                      selected: (batchVolume - preset).abs() < 0.0005,
                      onSelected: (_) => onBatchVolumeChanged(preset),
                      visualDensity: VisualDensity.compact,
                    ),
                  if ((batchVolume - design.input.batchVolume).abs() > 0.0005)
                    TextButton.icon(
                      onPressed: onDefaultBatchVolume,
                      icon: const Icon(Icons.restart_alt_rounded, size: 16),
                      label: const Text('Reset'),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _BatchSummary(
          result: result,
          batchVolume: batchVolume,
          totalBatch: totalBatch,
        ),
        const SizedBox(height: 12),
        AppCard(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 0, 2, 9),
                child: Text(
                  'Batch schedule',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              _BatchHeader(),
              _BatchRow(
                label: 'Cement',
                perM3: n(result.cementContent, decimals: 1),
                batch: n(result.cementContent * batchVolume, decimals: 2),
                perBag: '50.00',
              ),
              _BatchRow(
                label: 'Free water',
                perM3: n(result.waterContent, decimals: 1),
                batch: n(result.waterContent * batchVolume, decimals: 2),
                perBag: n(result.perBagFactor * result.waterContent, decimals: 2),
              ),
              _BatchRow(
                label: 'Fine aggregate (SSD)',
                perM3: n(result.faMass, decimals: 1),
                batch: n(result.faMass * batchVolume, decimals: 2),
                perBag: n(result.perBagFactor * result.faMass, decimals: 2),
              ),
              _BatchRow(
                label: 'Coarse aggregate (SSD)',
                perM3: n(result.caMass, decimals: 1),
                batch: n(result.caMass * batchVolume, decimals: 2),
                perBag: n(result.perBagFactor * result.caMass, decimals: 2),
              ),
              if (result.admixtureContent > 0)
                _BatchRow(
                  label: 'Admixture',
                  perM3: n(result.admixtureContent, decimals: 2),
                  batch: n(result.admixtureContent * batchVolume, decimals: 3),
                  perBag:
                      n(result.perBagFactor * result.admixtureContent, decimals: 2),
                ),
              Container(
                height: 1,
                margin: const EdgeInsets.only(top: 4),
                color: scheme.outlineVariant.withValues(alpha: 0.6),
              ),
              _BatchRow(
                label: 'Total (SSD)',
                perM3: n(result.totalMass, decimals: 0),
                batch: n(result.totalMass * batchVolume, decimals: 2),
                perBag: n(result.perBagFactor * result.totalMass, decimals: 2),
                bold: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Moisture correction',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  AppBadge(
                    label: moisture.applied ? 'APPLIED' : 'NOT APPLIED',
                    dense: true,
                    color: moisture.applied
                        ? scheme.primaryContainer
                        : scheme.surfaceContainerHigh,
                    textColor: moisture.applied
                        ? scheme.onPrimaryContainer
                        : scheme.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                moisture.applied
                    ? 'Wet aggregate masses and water to add at the mixer, for this batch volume.'
                    : 'The mix is stated on a saturated-surface-dry basis. Enter site moisture percentages in the wizard to batch by wet weight.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.45,
                    ),
              ),
              const SizedBox(height: 10),
              if (moisture.applied) ...[
                _MoistureRow(
                  correction: moisture.fine,
                  batchVolume: batchVolume,
                ),
                _MoistureRow(
                  correction: moisture.coarse,
                  batchVolume: batchVolume,
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Column(
                    children: [
                      KeyValueRow(
                        label: 'Free water in aggregates',
                        value:
                            '${n((moisture.fine.freeWater + moisture.coarse.freeWater) * batchVolume, decimals: 2)} kg',
                        unit: 'for batch',
                        dense: true,
                      ),
                      KeyValueRow(
                        label: 'Water to add at the mixer',
                        value:
                            '${n(moisture.addedWater * batchVolume, decimals: 2)} kg',
                        unit: 'for batch',
                        dense: true,
                        valueColor: scheme.primary,
                      ),
                      KeyValueRow(
                        label: 'Water per m³ of concrete',
                        value: n(moisture.designWater, decimals: 2),
                        unit: 'kg',
                        dense: true,
                      ),
                    ],
                  ),
                ),
              ] else
                InfoBanner(
                  message:
                      'With 0% entered moisture and positive absorption, aggregates are drier than SSD and the mixer will need more water than the design value. Measure moisture before batching.',
                  tone: BannerTone.warning,
                  icon: Icons.water_drop_outlined,
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        InfoBanner(
          message:
              'Weigh cement and aggregates to the nearest 0.1 kg for a lab batch. Water is adjusted last, after checking the actual slump. Admixture dose is based on cement mass.',
          tone: BannerTone.info,
          icon: Icons.science_outlined,
        ),
      ],
    );
  }
}

class _BatchSummary extends StatelessWidget {
  const _BatchSummary({
    required this.result,
    required this.batchVolume,
    required this.totalBatch,
  });

  final MixDesignResult result;
  final double batchVolume;
  final double totalBatch;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: QuantityCard(
            label: 'CEMENT',
            value: n(result.cementContent * batchVolume, decimals: 2),
            unit: 'kg',
            kind: MixComponentKind.cement,
            note: '${n(result.cementBagsPerM3 * batchVolume, decimals: 2)} bags',
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: QuantityCard(
            label: 'WATER',
            value: n(result.waterContent * batchVolume, decimals: 2),
            unit: 'kg',
            kind: MixComponentKind.water,
            note: 'free water',
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: QuantityCard(
            label: 'TOTAL',
            value: n(totalBatch, decimals: 1),
            unit: 'kg',
            kind: MixComponentKind.coarse,
            note: 'batch mass',
          ),
        ),
      ],
    );
  }
}

class _BatchHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = Theme.of(context).textTheme.labelSmall?.copyWith(
          fontSize: 8,
          letterSpacing: 0.6,
          color: scheme.onSurfaceVariant,
        );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
      child: Row(
        children: [
          Expanded(flex: 4, child: Text('MATERIAL', style: style)),
          Expanded(
            flex: 3,
            child: Text('PER M³', style: style, textAlign: TextAlign.right),
          ),
          Expanded(
            flex: 3,
            child: Text('BATCH', style: style, textAlign: TextAlign.right),
          ),
          Expanded(
            flex: 3,
            child: Text('PER 50 KG', style: style, textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }
}

class _BatchRow extends StatelessWidget {
  const _BatchRow({
    required this.label,
    required this.perM3,
    required this.batch,
    required this.perBag,
    this.bold = false,
  });

  final String label;
  final String perM3;
  final String batch;
  final String perBag;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = TextStyle(
      fontFamily: 'IBMPlexMono',
      fontSize: 10.5,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
      color: scheme.onSurface,
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 9),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.4),
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 11.5,
                    fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
                  ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(perM3, style: style, textAlign: TextAlign.right),
          ),
          Expanded(
            flex: 3,
            child: Text(batch, style: style, textAlign: TextAlign.right),
          ),
          Expanded(
            flex: 3,
            child: Text(perBag, style: style, textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }
}

class _MoistureRow extends StatelessWidget {
  const _MoistureRow({required this.correction, required this.batchVolume});

  final AggregateCorrection correction;
  final double batchVolume;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final wet = correction.wetMass * batchVolume;
    final free = correction.freeWater * batchVolume;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  correction.label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
              Text(
                '${n(correction.moisturePercent, decimals: 2)}% moisture · ${n(correction.absorptionPercent, decimals: 2)}% absorption',
                style: TextStyle(
                  fontFamily: 'IBMPlexMono',
                  fontSize: 9.5,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Text(
                '${n(correction.ssdMass, decimals: 1)} kg/m³ SSD → ${n(wet, decimals: 2)} kg wet',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 11,
                      color: scheme.onSurfaceVariant,
                    ),
              ),
              const Spacer(),
              Text(
                '${free >= 0 ? '+' : ''}${n(free, decimals: 2)} kg free water',
                style: TextStyle(
                  fontFamily: 'IBMPlexMono',
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  color: free > 0 ? AppColors.water : AppColors.warning,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.icon, required this.label, this.color});

  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tint = color ?? scheme.onSurface;
    return Row(
      children: [
        Icon(icon, size: 19, color: tint),
        const SizedBox(width: 12),
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
                color: tint,
              ),
        ),
      ],
    );
  }
}

class _Bullet extends StatelessWidget {
  const _Bullet(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 5,
            height: 5,
            margin: const EdgeInsets.only(top: 5, right: 8),
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.6),
              shape: BoxShape.circle,
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.5,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
