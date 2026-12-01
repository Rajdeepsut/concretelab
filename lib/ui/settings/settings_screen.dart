import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/brand.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/fields.dart';
import '../../core/widgets/screen_header.dart';
import '../../data/app_repository.dart';
import '../../data/app_settings.dart';
import '../../data/demo_data.dart';
import '../widgets/dialogs.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _organisation;
  late final TextEditingController _preparedBy;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final settings = context.read<AppSettings>();
    _organisation = TextEditingController(text: settings.organisationName);
    _preparedBy = TextEditingController(text: settings.preparedBy);
  }

  @override
  void dispose() {
    _organisation.dispose();
    _preparedBy.dispose();
    super.dispose();
  }

  Future<void> _seedSamples() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await DemoData.seed(context.read<AppRepository>());
      if (mounted) {
        showAppSnackBar(context, 'Sample projects and mix designs loaded.');
      }
    } catch (error) {
      if (mounted) {
        showAppSnackBar(context, 'Could not load samples: $error', error: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clearData() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Clear all local data?',
      message:
          'This deletes every project, mix design and material preset from this device. It cannot be undone.',
      confirmLabel: 'Clear everything',
    );
    if (!confirmed || !mounted) return;
    try {
      await context.read<AppRepository>().clearAll();
      if (mounted) showAppSnackBar(context, 'All local data cleared.');
    } catch (error) {
      if (mounted) {
        showAppSnackBar(context, 'Could not clear data: $error', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final repository = context.watch<AppRepository>();
    final scheme = Theme.of(context).colorScheme;
    final designs = repository.designs.length;
    final projects = repository.projects.length;
    final materials = repository.materials.length;

    return SafeArea(
      bottom: false,
      child: PageScroll(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        children: [
          const ScreenHeader(
            eyebrow: 'Preferences',
            title: 'Settings',
            subtitle:
                'Tune the workspace, report identity and local data for this device.',
          ),
          _SettingsCard(
            icon: Icons.palette_outlined,
            title: 'Appearance',
            subtitle: 'Choose how ConcreteLab looks on this device.',
            child: AppSegmented<ThemeMode>(
              options: const [
                AppSegment(
                  value: ThemeMode.system,
                  label: 'System',
                  icon: Icons.brightness_auto_outlined,
                ),
                AppSegment(
                  value: ThemeMode.light,
                  label: 'Light',
                  icon: Icons.light_mode_outlined,
                ),
                AppSegment(
                  value: ThemeMode.dark,
                  label: 'Dark',
                  icon: Icons.dark_mode_outlined,
                ),
              ],
              selected: settings.themeMode,
              onChanged: settings.setThemeMode,
              wrap: false,
            ),
          ),
          const SizedBox(height: 12),
          _SettingsCard(
            icon: Icons.tune_rounded,
            title: 'Design defaults',
            subtitle: 'Used when you start a new mix design.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppNumberField(
                  label: 'Default trial batch volume',
                  value: settings.defaultBatchVolume,
                  unit: 'm³',
                  decimals: 3,
                  helper:
                      'The wizard starts with this batch size. You can still change it per design.',
                  onChanged: settings.setDefaultBatchVolume,
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 16,
                        color: scheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Fresh concrete weighs roughly 2,200–2,600 kg/m³. A 0.05 m³ trial batch is about one 50 kg cement bag plus aggregate.',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                fontSize: 11,
                                height: 1.45,
                                color: scheme.onSurfaceVariant,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _SettingsCard(
            icon: Icons.badge_outlined,
            title: 'Report identity',
            subtitle: 'Printed on every PDF report cover.',
            child: Column(
              children: [
                AppTextField(
                  label: 'Organisation / firm',
                  controller: _organisation,
                  hint: 'e.g. Meridian Structures',
                  textInputAction: TextInputAction.next,
                  onChanged: settings.setOrganisationName,
                ),
                const SizedBox(height: 12),
                AppTextField(
                  label: 'Prepared by',
                  controller: _preparedBy,
                  hint: 'e.g. A. Kulkarni',
                  onChanged: settings.setPreparedBy,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _SettingsCard(
            icon: Icons.storage_outlined,
            title: 'Local data',
            subtitle:
                '$projects ${plural(projects, 'project')} · $designs ${plural(designs, 'mix', 'mixes')} · $materials ${plural(materials, 'preset')}',
            child: Column(
              children: [
                _ActionRow(
                  icon: Icons.auto_awesome_outlined,
                  title: 'Load sample projects',
                  subtitle:
                      'Adds three realistic projects, including the IS 10262 worked example.',
                  onTap: _busy ? null : _seedSamples,
                  trailing: _busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : null,
                ),
                const Divider(height: 20),
                _ActionRow(
                  icon: Icons.delete_sweep_outlined,
                  title: 'Clear all local data',
                  subtitle:
                      'Remove every project, design and material preset from this device.',
                  onTap: _clearData,
                  destructive: true,
                ),
                const SizedBox(height: 6),
                Text(
                  'ConcreteLab works fully offline. No data leaves this device unless you export or share a report.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 10.5,
                    height: 1.45,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _SettingsCard(
            icon: Icons.info_outline_rounded,
            title: 'About ConcreteLab',
            subtitle: 'Version 1.0.0 · offline-first mix design',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const ConcreteMark(size: 44),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Wordmark(size: 22, showTagline: true),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(
                          color: scheme.outlineVariant.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Text(
                        'v1.0.0',
                        style: TextStyle(
                          fontFamily: 'IBMPlexMono',
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'A transparent concrete mix proportioning tool built on IS 10262:2019 and IS 456:2000. Every result shows the governing clause, substitution and check so it can be reviewed like a hand calculation.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    height: 1.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.18),
                    ),
                  ),
                  child: Text(
                    'Design aid only. Verify against the current BIS standards and confirm every mix with trial mixes before use in construction.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 10.5,
                      height: 1.45,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => showLicensePage(
                        context: context,
                        applicationName: 'ConcreteLab',
                        applicationVersion: '1.0.0',
                      ),
                      icon: const Icon(Icons.description_outlined, size: 17),
                      label: const Text('Open-source licences'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _showReferences(context),
                      icon: const Icon(Icons.menu_book_outlined, size: 17),
                      label: const Text('References'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Made for site engineers who want the numbers to add up.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 10.5,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  void _showReferences(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader(
              eyebrow: 'Standards',
              title: 'Reference documents',
              subtitle:
                  'The calculator digitises values from these Indian Standards. Use the current BIS-controlled copies for contractual work.',
            ),
            const SizedBox(height: 14),
            const _ReferenceRow(
              code: 'IS 10262:2019',
              title: 'Concrete mix proportioning — guidelines',
            ),
            const _ReferenceRow(
              code: 'IS 456:2000',
              title: 'Plain and reinforced concrete — code of practice',
            ),
            const _ReferenceRow(
              code: 'IS 383:2016',
              title: 'Coarse and fine aggregate for concrete',
            ),
            const _ReferenceRow(
              code: 'IS 9103:1999',
              title: 'Admixtures for concrete',
            ),
            const _ReferenceRow(
              code: 'IS 2386 (Part 3)',
              title: 'Methods of test for aggregates — specific gravity, density, absorption',
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: scheme.onPrimaryContainer),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                        color: scheme.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.trailing,
    this.destructive = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = destructive ? scheme.error : scheme.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(icon, size: 19, color: color),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: destructive ? scheme.error : null,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 10.5,
                      color: scheme.onSurfaceVariant,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            trailing ??
                Icon(
                  Icons.chevron_right_rounded,
                  size: 19,
                  color: scheme.onSurfaceVariant,
                ),
          ],
        ),
      ),
    );
  }
}

class _ReferenceRow extends StatelessWidget {
  const _ReferenceRow({required this.code, required this.title});

  final String code;
  final String title;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.6),
              ),
            ),
            child: Text(
              code,
              style: TextStyle(
                fontFamily: 'IBMPlexMono',
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 11.5,
                height: 1.4,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
