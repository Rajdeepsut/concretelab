import 'package:material_ui/material_ui.dart';

import '../../core/widgets/common.dart';
import '../../core/widgets/fields.dart';
import '../../data/project.dart';

class ProjectDraft {
  const ProjectDraft({
    required this.name,
    this.client = '',
    this.location = '',
    this.engineer = '',
    this.notes = '',
  });

  final String name;
  final String client;
  final String location;
  final String engineer;
  final String notes;
}

Future<ProjectDraft?> showProjectFormSheet(
  BuildContext context, {
  Project? project,
}) {
  return showModalBottomSheet<ProjectDraft>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => _ProjectFormSheet(project: project),
  );
}

class _ProjectFormSheet extends StatefulWidget {
  const _ProjectFormSheet({this.project});

  final Project? project;

  @override
  State<_ProjectFormSheet> createState() => _ProjectFormSheetState();
}

class _ProjectFormSheetState extends State<_ProjectFormSheet> {
  late final TextEditingController _name;
  late final TextEditingController _client;
  late final TextEditingController _location;
  late final TextEditingController _engineer;
  late final TextEditingController _notes;
  String? _error;

  @override
  void initState() {
    super.initState();
    final project = widget.project;
    _name = TextEditingController(text: project?.name ?? '');
    _client = TextEditingController(text: project?.client ?? '');
    _location = TextEditingController(text: project?.location ?? '');
    _engineer = TextEditingController(text: project?.engineer ?? '');
    _notes = TextEditingController(text: project?.notes ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _client.dispose();
    _location.dispose();
    _engineer.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Give the project a name.');
      return;
    }
    Navigator.of(context).pop(
      ProjectDraft(
        name: name,
        client: _client.text.trim(),
        location: _location.text.trim(),
        engineer: _engineer.text.trim(),
        notes: _notes.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final editing = widget.project != null;
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 4,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeader(
              eyebrow: editing ? 'Edit project' : 'New project',
              title: editing ? 'Update project details' : 'Set up a project',
              subtitle:
                  'Projects group revisions and keep the site context with each mix.',
            ),
            const SizedBox(height: 20),
            AppTextField(
              label: 'Project name',
              controller: _name,
              autofocus: !editing,
              textInputAction: TextInputAction.next,
              errorText: _error,
              hint: 'e.g. Skyline Residency — raft',
            ),
            const SizedBox(height: 12),
            AppFormRow(
              children: [
                AppTextField(
                  label: 'Client',
                  controller: _client,
                  textInputAction: TextInputAction.next,
                ),
                AppTextField(
                  label: 'Location',
                  controller: _location,
                  textInputAction: TextInputAction.next,
                ),
              ],
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'Engineer / checker',
              controller: _engineer,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'Notes',
              controller: _notes,
              maxLines: 3,
              hint: 'Scope, exposure notes, trial-mix instructions…',
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: _submit,
                    icon: Icon(editing ? Icons.save_outlined : Icons.add_rounded),
                    label: Text(editing ? 'Save changes' : 'Create project'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'All project data is stored on this device.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 11,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
