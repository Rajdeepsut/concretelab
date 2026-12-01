import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/fields.dart';
import '../../core/widgets/screen_header.dart';
import '../../data/app_repository.dart';
import '../navigation.dart';
import '../widgets/design_card.dart';
import '../widgets/dialogs.dart';
import 'project_detail_screen.dart';
import 'project_form_sheet.dart';

enum _ProjectsView { projects, designs }

class ProjectsScreen extends StatefulWidget {
  const ProjectsScreen({super.key});

  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  final _searchController = TextEditingController();
  _ProjectsView _view = _ProjectsView.projects;
  bool _favoritesOnly = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _createProject() async {
    final draft = await showProjectFormSheet(context);
    if (draft == null || !mounted) return;
    try {
      final repository = context.read<AppRepository>();
      final project = await repository.createProject(
        name: draft.name,
        client: draft.client,
        location: draft.location,
        engineer: draft.engineer,
        notes: draft.notes,
      );
      if (!mounted) return;
      showAppSnackBar(context, 'Project “${project.name}” created.');
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ProjectDetailScreen(projectId: project.id!),
        ),
      );
    } catch (error) {
      if (mounted) {
        showAppSnackBar(context, 'Could not create project: $error', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final repository = context.watch<AppRepository>();
    final query = _searchController.text.trim().toLowerCase();
    var summaries = repository.projectSummaries;
    if (_favoritesOnly) {
      summaries = summaries.where((s) => s.project.isFavorite).toList();
    }
    if (query.isNotEmpty) {
      summaries = summaries.where((summary) {
        final project = summary.project;
        return project.name.toLowerCase().contains(query) ||
            project.client.toLowerCase().contains(query) ||
            project.location.toLowerCase().contains(query) ||
            project.engineer.toLowerCase().contains(query) ||
            summary.designs.any(
              (d) =>
                  d.title.toLowerCase().contains(query) ||
                  d.gradeLabel.toLowerCase().contains(query),
            );
      }).toList();
    }

    var designs = repository.recentDesigns;
    if (query.isNotEmpty) {
      designs = designs.where((design) {
        final project = repository.projectById(design.projectId);
        return design.title.toLowerCase().contains(query) ||
            design.gradeLabel.toLowerCase().contains(query) ||
            (project?.name.toLowerCase().contains(query) ?? false);
      }).toList();
    }

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: repository.refresh,
        child: PageScroll(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          children: [
            ScreenHeader(
              eyebrow: 'Workspace',
              title: 'Projects & history',
              subtitle:
                  'Group revisions by site, keep the material context, and reopen any saved mix.',
              actions: [
                IconButton.filledTonal(
                  onPressed: _createProject,
                  tooltip: 'New project',
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            AppSegmented<_ProjectsView>(
              options: const [
                AppSegment(
                  value: _ProjectsView.projects,
                  label: 'Projects',
                  icon: Icons.folder_outlined,
                ),
                AppSegment(
                  value: _ProjectsView.designs,
                  label: 'All designs',
                  icon: Icons.history_rounded,
                ),
              ],
              selected: _view,
              onChanged: (value) => setState(() => _view = value),
              wrap: false,
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: _view == _ProjectsView.projects
                    ? 'Search projects, clients or grades'
                    : 'Search designs or projects',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
              ),
            ),
            if (_view == _ProjectsView.projects) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  FilterChip(
                    label: const Text('Favourites'),
                    avatar: const Icon(Icons.star_rounded, size: 16),
                    selected: _favoritesOnly,
                    onSelected: (value) =>
                        setState(() => _favoritesOnly = value),
                  ),
                  const Spacer(),
                  Text(
                    '${summaries.length} ${plural(summaries.length, 'project')}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (summaries.isEmpty)
                EmptyState(
                  icon: _favoritesOnly
                      ? Icons.star_border_rounded
                      : Icons.folder_open_rounded,
                  title: _favoritesOnly
                      ? 'No favourite projects'
                      : 'No projects found',
                  message: _favoritesOnly
                      ? 'Star a project from its card to keep it at the top of this list.'
                      : query.isEmpty
                      ? 'Create a project to group revisions for a site or structural element.'
                      : 'Nothing matches “${_searchController.text.trim()}”. Try a different search.',
                  action: query.isEmpty && !_favoritesOnly
                      ? FilledButton.icon(
                          onPressed: _createProject,
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('New project'),
                        )
                      : null,
                )
              else
                Column(
                  children: [
                    for (var i = 0; i < summaries.length; i++) ...[
                      _ProjectCard(
                        summary: summaries[i],
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ProjectDetailScreen(
                              projectId: summaries[i].project.id!,
                            ),
                          ),
                        ),
                        onFavorite: () => repository.toggleFavorite(
                          summaries[i].project,
                        ),
                      ),
                      if (i < summaries.length - 1)
                        const SizedBox(height: 10),
                    ],
                  ],
                ),
            ] else ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Text(
                    '${designs.length} ${plural(designs.length, 'design')}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const Spacer(),
                  if (designs.isNotEmpty)
                    TextButton.icon(
                      onPressed: () => openNewDesign(context),
                      icon: const Icon(Icons.add_rounded, size: 17),
                      label: const Text('New mix'),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              if (designs.isEmpty)
                EmptyState(
                  icon: Icons.history_rounded,
                  title: 'No saved designs',
                  message: query.isEmpty
                      ? 'Every saved mix and revision will be listed here.'
                      : 'Nothing matches “${_searchController.text.trim()}”.',
                  action: query.isEmpty
                      ? FilledButton.icon(
                          onPressed: () => openNewDesign(context),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('New mix design'),
                        )
                      : null,
                )
              else
                Column(
                  children: [
                    for (var i = 0; i < designs.length; i++) ...[
                      DesignCard(
                        design: designs[i],
                        projectName:
                            repository.projectById(designs[i].projectId)?.name,
                        onTap: () => openResult(context, designs[i].id!),
                      ),
                      if (i < designs.length - 1) const SizedBox(height: 10),
                    ],
                  ],
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({
    required this.summary,
    required this.onTap,
    required this.onFavorite,
  });

  final ProjectSummary summary;
  final VoidCallback onTap;
  final VoidCallback onFavorite;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final project = summary.project;
    final latest = summary.latest;
    final allPass = summary.designs.isNotEmpty && summary.meetsAllChecks;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (project.isFavorite) ...[
                          const Icon(
                            Icons.star_rounded,
                            size: 15,
                            color: AppColors.warning,
                          ),
                          const SizedBox(width: 4),
                        ],
                        Expanded(
                          child: Text(
                            project.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    if (project.client.isNotEmpty ||
                        project.location.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        [
                          if (project.client.isNotEmpty) project.client,
                          if (project.location.isNotEmpty) project.location,
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                onPressed: onFavorite,
                tooltip: project.isFavorite
                    ? 'Remove from favourites'
                    : 'Add to favourites',
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  project.isFavorite
                      ? Icons.star_rounded
                      : Icons.star_border_rounded,
                  size: 20,
                  color: project.isFavorite
                      ? AppColors.warning
                      : scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _Pill(
                icon: Icons.layers_outlined,
                text: '${summary.designCount} ${plural(summary.designCount, 'revision')}',
              ),
              const SizedBox(width: 7),
              for (final grade in summary.grades.take(3)) ...[
                GradeBadge(grade: grade),
                const SizedBox(width: 6),
              ],
              const Spacer(),
              if (latest != null)
                Text(
                  fmtDateShort(latest.createdAt),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontSize: 9,
                    letterSpacing: 0.2,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
          if (latest != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: allPass ? AppColors.success : AppColors.warning,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      latest.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'w/c ${n(latest.wc, decimals: 2)}',
                    style: TextStyle(
                      fontFamily: 'IBMPlexMono',
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 17,
                    color: scheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: scheme.onSurfaceVariant),
          const SizedBox(width: 4),
          Text(
            text,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontSize: 8.5,
              letterSpacing: 0.2,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
