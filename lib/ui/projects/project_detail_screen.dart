import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/fields.dart';
import '../../data/app_repository.dart';
import '../../data/project.dart';
import '../navigation.dart';
import '../widgets/design_card.dart';
import '../widgets/dialogs.dart';
import 'project_form_sheet.dart';

class ProjectDetailScreen extends StatelessWidget {
  const ProjectDetailScreen({super.key, required this.projectId});

  final int projectId;

  Future<void> _edit(BuildContext context, Project project) async {
    final draft = await showProjectFormSheet(context, project: project);
    if (draft == null || !context.mounted) return;
    final repository = context.read<AppRepository>();
    await repository.updateProject(
      project.copyWith(
        name: draft.name,
        client: draft.client,
        location: draft.location,
        engineer: draft.engineer,
        notes: draft.notes,
      ),
    );
    if (context.mounted) {
      showAppSnackBar(context, 'Project details updated.');
    }
  }

  Future<void> _delete(BuildContext context, Project project) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete project?',
      message:
          'This will permanently remove “${project.name}” and all of its saved mix designs from this device.',
      confirmLabel: 'Delete project',
    );
    if (!confirmed || !context.mounted) return;
    final repository = context.read<AppRepository>();
    final navigator = Navigator.of(context);
    await repository.deleteProject(project.id!);
    if (context.mounted) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final repository = context.watch<AppRepository>();
    final project = repository.projectById(projectId);
    if (project == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Project')),
        body: const EmptyState(
          title: 'Project not found',
          message: 'It may have been deleted from this device.',
          icon: Icons.folder_off_outlined,
        ),
      );
    }
    final designs = repository.designsForProject(projectId);
    final passed = designs.where((d) => d.result.meetsDurability).length;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          project.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            onPressed: () => repository.toggleFavorite(project),
            tooltip: project.isFavorite
                ? 'Remove from favourites'
                : 'Add to favourites',
            icon: Icon(
              project.isFavorite
                  ? Icons.star_rounded
                  : Icons.star_border_rounded,
              color: project.isFavorite ? AppColors.warning : null,
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'edit') _edit(context, project);
              if (value == 'delete') _delete(context, project);
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'edit',
                child: ListTile(
                  leading: Icon(Icons.edit_outlined),
                  title: Text('Edit project'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: ListTile(
                  leading: Icon(Icons.delete_outline_rounded),
                  title: Text('Delete project'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
      body: PageScroll(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.oxideDeep, AppColors.ink],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PROJECT',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.lime,
                    letterSpacing: 1.3,
                    fontSize: 9,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  project.name,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                  ),
                ),
                if (project.client.isNotEmpty ||
                    project.location.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    [
                      if (project.client.isNotEmpty) project.client,
                      if (project.location.isNotEmpty) project.location,
                    ].join(' · '),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.62),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                Row(
                  children: [
                    _HeroStat(
                      value: '${designs.length}',
                      label: 'REVISIONS',
                    ),
                    const SizedBox(width: 22),
                    _HeroStat(
                      value: designs.isEmpty ? '—' : '$passed/${designs.length}',
                      label: 'CHECKS PASSED',
                    ),
                    const Spacer(),
                    FilledButton.icon(
                      onPressed: () => openNewDesign(
                        context,
                        projectId: project.id,
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.lime,
                        foregroundColor: AppColors.ink,
                        minimumSize: const Size(0, 42),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('New mix'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 17,
                      color: scheme.primary,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      'Project details',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (project.engineer.isNotEmpty)
                  KeyValueRow(
                    label: 'Engineer / checker',
                    value: project.engineer,
                    mono: false,
                    dense: true,
                  ),
                KeyValueRow(
                  label: 'Created',
                  value: fmtDate(project.createdAt),
                  mono: false,
                  dense: true,
                ),
                KeyValueRow(
                  label: 'Last updated',
                  value: fmtDate(project.updatedAt),
                  mono: false,
                  dense: true,
                ),
                if (project.notes.isNotEmpty) ...[
                  const Divider(height: 20),
                  Text(
                    project.notes,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
          SectionHeader(
            eyebrow: 'History',
            title: 'Mix designs',
            subtitle: designs.isEmpty
                ? 'No revisions yet for this project.'
                : 'Every save creates a new revision, so earlier calculations stay intact.',
            action: designs.isEmpty
                ? null
                : TextButton.icon(
                    onPressed: () =>
                        openNewDesign(context, projectId: project.id),
                    icon: const Icon(Icons.add_rounded, size: 17),
                    label: const Text('New'),
                  ),
          ),
          const SizedBox(height: 12),
          if (designs.isEmpty)
            EmptyState(
              icon: Icons.science_outlined,
              title: 'No mix designs yet',
              message:
                  'Create the first mix for this project. The grade, exposure and material inputs will be saved with it.',
              action: FilledButton.icon(
                onPressed: () =>
                    openNewDesign(context, projectId: project.id),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Create mix design'),
              ),
            )
          else
            Column(
              children: [
                for (var i = 0; i < designs.length; i++) ...[
                  DesignCard(
                    design: designs[i],
                    showProject: false,
                    onTap: () => openResult(context, designs[i].id!),
                  ),
                  if (i < designs.length - 1) const SizedBox(height: 10),
                ],
              ],
            ),
          const SizedBox(height: 18),
          Text(
            'Deleting this project removes its revisions from the local database.',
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
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'IBMPlexMono',
            fontSize: 19,
            fontWeight: FontWeight.w600,
            color: Colors.white,
            height: 1,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            fontSize: 8,
            letterSpacing: 0.7,
            color: Colors.white.withValues(alpha: 0.5),
          ),
        ),
      ],
    );
  }
}
