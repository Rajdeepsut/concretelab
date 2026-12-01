import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/fields.dart';
import '../../core/widgets/screen_header.dart';
import '../../data/app_repository.dart';
import '../../data/material_preset.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/is_tables.dart';
import '../widgets/dialogs.dart';
import 'material_form_sheet.dart';

enum _LibraryView { reference, materials }

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  _LibraryView _view = _LibraryView.reference;
  MaterialCategory? _category;

  Future<void> _addMaterial() async {
    final preset = await showMaterialFormSheet(
      context,
      initialCategory: _category ?? MaterialCategory.cement,
    );
    if (preset == null || !mounted) return;
    try {
      await context.read<AppRepository>().saveMaterial(preset);
      if (mounted) {
        showAppSnackBar(context, 'Material preset “${preset.name}” saved.');
      }
    } catch (error) {
      if (mounted) {
        showAppSnackBar(context, 'Could not save preset: $error', error: true);
      }
    }
  }

  Future<void> _editMaterial(MaterialPreset preset) async {
    final updated = await showMaterialFormSheet(context, preset: preset);
    if (updated == null || !mounted) return;
    try {
      await context.read<AppRepository>().saveMaterial(updated);
      if (mounted) showAppSnackBar(context, 'Material preset updated.');
    } catch (error) {
      if (mounted) {
        showAppSnackBar(context, 'Could not update preset: $error', error: true);
      }
    }
  }

  Future<void> _deleteMaterial(MaterialPreset preset) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete material preset?',
      message: '“${preset.name}” will be removed from the local library.',
      confirmLabel: 'Delete preset',
    );
    if (!confirmed || !mounted) return;
    await context.read<AppRepository>().deleteMaterial(preset.id!);
    if (mounted) showAppSnackBar(context, 'Material preset deleted.');
  }

  @override
  Widget build(BuildContext context) {
    final repository = context.watch<AppRepository>();
    final materials = repository.materials
        .where((m) => _category == null || m.category == _category)
        .toList();

    return SafeArea(
      bottom: false,
      child: PageScroll(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        children: [
          ScreenHeader(
            eyebrow: 'Reference',
            title: 'Library',
            subtitle:
                'IS tables, digitised design curves and your own material presets — all available offline.',
            actions: [
              IconButton.filledTonal(
                onPressed: _addMaterial,
                tooltip: 'New material preset',
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          AppSegmented<_LibraryView>(
            options: const [
              AppSegment(
                value: _LibraryView.reference,
                label: 'IS reference',
                icon: Icons.menu_book_outlined,
              ),
              AppSegment(
                value: _LibraryView.materials,
                label: 'Materials',
                icon: Icons.inventory_2_outlined,
              ),
            ],
            selected: _view,
            onChanged: (value) => setState(() => _view = value),
            wrap: false,
          ),
          const SizedBox(height: 18),
          if (_view == _LibraryView.reference)
            const _ReferenceView()
          else ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterChip(
                  label: const Text('All'),
                  selected: _category == null,
                  onSelected: (_) => setState(() => _category = null),
                ),
                for (final category in MaterialCategory.values)
                  FilterChip(
                    label: Text(category.label),
                    avatar: Icon(category.icon, size: 15),
                    selected: _category == category,
                    onSelected: (_) => setState(() => _category = category),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (materials.isEmpty)
              EmptyState(
                icon: Icons.inventory_2_outlined,
                title: 'No material presets',
                message:
                    'Save measured specific gravities, moisture and absorption values once, then apply them in the wizard.',
                action: FilledButton.icon(
                  onPressed: _addMaterial,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add material preset'),
                ),
              )
            else
              Column(
                children: [
                  for (var i = 0; i < materials.length; i++) ...[
                    _MaterialCard(
                      preset: materials[i],
                      onEdit: () => _editMaterial(materials[i]),
                      onDelete: () => _deleteMaterial(materials[i]),
                    ),
                    if (i < materials.length - 1) const SizedBox(height: 10),
                  ],
                ],
              ),
          ],
        ],
      ),
    );
  }
}

class _MaterialCard extends StatelessWidget {
  const _MaterialCard({
    required this.preset,
    required this.onEdit,
    required this.onDelete,
  });

  final MaterialPreset preset;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: scheme.primaryContainer.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              preset.category.icon,
              size: 19,
              color: scheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  preset.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  preset.summary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'edit') onEdit();
              if (value == 'delete') onDelete();
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'edit', child: Text('Edit')),
              PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReferenceView extends StatelessWidget {
  const _ReferenceView();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _RefCard(
          icon: Icons.straighten_rounded,
          title: 'Target mean strength',
          subtitle: 'IS 10262:2019 · Cl. 4.2, Table 1, Table 2',
          initiallyExpanded: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'f′ck = max(fck + 1.65 S, fck + X)',
                style: _monoStyle(context, 13),
              ),
              const SizedBox(height: 12),
              _RefTable(
                headers: const ['Grade', 'X (N/mm²)', 'Assumed S (N/mm²)'],
                rows: [
                  ['M10 – M15', '5.0', '3.5'],
                  ['M20 – M25', '5.5', '4.0'],
                  ['M30 – M60', '6.5', '5.0'],
                ],
              ),
              const SizedBox(height: 8),
              _Note(
                'For fair site control, S is increased by 1 N/mm². The higher of the two margins governs.',
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _RefCard(
          icon: Icons.water_drop_outlined,
          title: 'Water & air content',
          subtitle: 'IS 10262:2019 · Table 3 and Table 4',
          child: Column(
            children: [
              _RefTable(
                headers: const ['Nominal CA size', 'Water (kg/m³)', 'Entrapped air (%)'],
                rows: [
                  for (final size in Is10262.nominalAggregateSizes)
                    [
                      '$size mm',
                      n(Is10262.waterContentFor(size.toInt()), decimals: 0),
                      n(Is10262.airContentFor(size.toInt()), decimals: 1),
                    ],
                ],
              ),
              const SizedBox(height: 8),
              _Note(
                'Water content is for 50 mm slump with angular aggregate. Adjust for slump, shape and admixture as shown in the calculation steps.',
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _RefCard(
          icon: Icons.grid_on_rounded,
          title: 'Coarse aggregate volume',
          subtitle: 'IS 10262:2019 · Table 5 (at w/c = 0.50)',
          child: Column(
            children: [
              _RefTable(
                headers: const [
                  'CA size',
                  'Zone I',
                  'Zone II',
                  'Zone III',
                  'Zone IV',
                ],
                rows: [
                  for (final size in Is10262.nominalAggregateSizes)
                    [
                      '$size mm',
                      for (final zone in FineAggregateZone.values)
                        n(
                          Is10262.coarseAggregateFraction(
                            nominalSize: size.toInt(),
                            zone: zone,
                          ),
                          decimals: 2,
                        ),
                    ],
                ],
              ),
              const SizedBox(height: 8),
              _Note(
                'Values are volume of coarse aggregate per unit volume of total aggregate. Adjust by 0.01 for each 0.05 change in w/c; pumped mixes may reduce the coarse fraction by up to 10%.',
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _RefCard(
          icon: Icons.show_chart_rounded,
          title: 'Free w/c from Fig. 1',
          subtitle: 'IS 10262:2019 · digitised curves',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final curve in [1, 2, 3]) ...[
                Text(
                  Is10262.fig1CurveLabel(curve),
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontSize: 11,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 5,
                  runSpacing: 5,
                  children: [
                    for (var i = 0; i < Is10262.fig1WcPoints.length; i++)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          '${n(Is10262.fig1WcPoints[i], decimals: 2)} → ${n(Is10262.fig1CurveValues(curve)[i], decimals: 1)}',
                          style: TextStyle(
                            fontFamily: 'IBMPlexMono',
                            fontSize: 8.5,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
              _Note(
                'Points are w/c → 28-day strength (N/mm²). The engine interpolates linearly and then applies the IS 456 durability cap.',
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _RefCard(
          icon: Icons.health_and_safety_outlined,
          title: 'Durability requirements',
          subtitle: 'IS 456:2000 · Table 5 and Table 6',
          child: Column(
            children: [
              _RefTable(
                headers: const [
                  'Exposure',
                  'RCC min grade',
                  'Min cement (kg/m³)',
                  'Max w/c',
                ],
                rows: [
                  for (final exposure in ExposureClass.values)
                    [
                      exposure.label,
                      exposure.rccMinGrade.label,
                      n(exposure.rccMinCement, decimals: 0),
                      n(exposure.rccMaxWc, decimals: 2),
                    ],
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Plain concrete (PCC) limits',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              _RefTable(
                headers: const [
                  'Exposure',
                  'Min grade',
                  'Min cement (kg/m³)',
                  'Max w/c',
                ],
                rows: [
                  for (final exposure in ExposureClass.values)
                    [
                      exposure.label,
                      exposure.plainMinGrade?.label ?? '—',
                      n(exposure.plainMinCement, decimals: 0),
                      n(exposure.plainMaxWc, decimals: 2),
                    ],
                ],
              ),
              const SizedBox(height: 10),
              _RefTable(
                headers: const ['Nominal CA size', 'Minimum cement adjustment'],
                rows: const [
                  ['10 mm', '+40 kg/m³'],
                  ['20 mm', '0 kg/m³'],
                  ['40 mm', '−30 kg/m³'],
                ],
              ),
              const SizedBox(height: 8),
              _Note(
                'Maximum cement content is 450 kg/m³ unless the project specification sets a different limit. Confirm all values against the current BIS standards.',
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _RefCard(
          icon: Icons.science_outlined,
          title: 'Method assumptions',
          subtitle: 'Scope of this calculator',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              _Bullet(
                'Normal-weight concrete using OPC, PPC or PSC as the full binder. SCM replacement is not modelled.',
              ),
              _Bullet(
                'Absolute volume method with 1 m³ basis and moisture correction for SSD aggregate.',
              ),
              _Bullet(
                'Admixture water reduction is applied before cement content is computed; dosage is by mass of cement.',
              ),
              _Bullet(
                'No SCC, mass-concrete thermal control, or pumpability pressure modelling.',
              ),
              _Bullet(
                'Trial mixes are mandatory before adopting any proportion on site.',
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _Disclaimer(),
      ],
    );
  }
}

class _RefCard extends StatelessWidget {
  const _RefCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.child,
    this.initiallyExpanded = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget child;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerLowest,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.65)),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          tilePadding: const EdgeInsets.fromLTRB(14, 4, 12, 4),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
          leading: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: scheme.primaryContainer.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: scheme.onPrimaryContainer),
          ),
          title: Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontSize: 8.5,
              letterSpacing: 0.2,
              color: scheme.onSurfaceVariant,
            ),
          ),
          children: [child],
        ),
      ),
    );
  }
}

class _RefTable extends StatelessWidget {
  const _RefTable({required this.headers, required this.rows});

  final List<String> headers;
  final List<List<String>> rows;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.7)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Table(
        columnWidths: {
          for (var i = 0; i < headers.length; i++)
            i: i == 0 ? const FlexColumnWidth(1.6) : const FlexColumnWidth(1),
        },
        border: TableBorder(
          horizontalInside: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.45),
          ),
          verticalInside: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.45),
          ),
        ),
        children: [
          TableRow(
            decoration: BoxDecoration(color: scheme.surfaceContainerLow),
            children: [
              for (final header in headers)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 7,
                  ),
                  child: Text(
                    header,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontSize: 8,
                      letterSpacing: 0.2,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
          for (final row in rows)
            TableRow(
              children: [
                for (var i = 0; i < row.length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 7,
                    ),
                    child: Text(
                      row[i],
                      style: i == 0
                          ? Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                            )
                          : TextStyle(
                              fontFamily: 'IBMPlexMono',
                              fontSize: 10,
                              color: scheme.onSurface,
                            ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline_rounded, size: 14, color: scheme.primary),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 10.5,
              height: 1.45,
              color: scheme.onSurfaceVariant,
            ),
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
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 4,
            height: 4,
            margin: const EdgeInsets.only(top: 6),
            decoration: BoxDecoration(
              color: scheme.primary,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 11.5,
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

class _Disclaimer extends StatelessWidget {
  const _Disclaimer();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            size: 18,
            color: AppColors.warning,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'These tables are reproduced for calculation transparency. Always verify against the current BIS-controlled copies of IS 10262:2019 and IS 456:2000, and confirm the mix with trial mixes.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 10.5,
                height: 1.5,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

TextStyle _monoStyle(BuildContext context, double size) => TextStyle(
  fontFamily: 'IBMPlexMono',
  fontSize: size,
  fontWeight: FontWeight.w500,
  color: Theme.of(context).colorScheme.onSurface,
);
