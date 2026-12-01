import 'package:material_ui/material_ui.dart';

import '../domain/mix_design_engine.dart';
import '../domain/models/enums.dart';
import '../domain/models/mix_design_input.dart';
import 'app_database.dart';
import 'design_record.dart';
import 'material_preset.dart';
import 'project.dart';

class ProjectSummary {
  const ProjectSummary({required this.project, required this.designs});

  final Project project;
  final List<DesignRecord> designs;

  int get designCount => designs.length;
  DesignRecord? get latest => designs.isEmpty ? null : designs.first;
  Set<String> get grades => designs.map((d) => d.gradeLabel).toSet();
  bool get meetsAllChecks => designs.every((d) => d.result.meetsDurability);
}

/// Offline repository. In production it is backed by [AppDatabase]; an
/// in-memory mode is used by tests and previews.
class AppRepository extends ChangeNotifier {
  AppRepository({AppDatabase? database})
      : _database = database ?? AppDatabase.instance,
        _memory = false;

  AppRepository.memory({
    List<Project> projects = const [],
    List<DesignRecord> designs = const [],
    List<MaterialPreset> materials = const [],
  })  : _database = null,
        _memory = true,
        _projects = List.of(projects),
        _designs = List.of(designs),
        _materials = List.of(materials) {
    _loading = false;
  }

  final AppDatabase? _database;
  final bool _memory;

  bool _loading = true;
  String? _error;
  List<Project> _projects = [];
  List<DesignRecord> _designs = [];
  List<MaterialPreset> _materials = [];

  bool get isLoading => _loading;
  String? get error => _error;
  List<Project> get projects => List.unmodifiable(_projects);
  List<DesignRecord> get designs => List.unmodifiable(_designs);
  List<MaterialPreset> get materials => List.unmodifiable(_materials);

  List<DesignRecord> get recentDesigns {
    final list = List<DesignRecord>.of(_designs)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  List<ProjectSummary> get projectSummaries {
    final summaries = <ProjectSummary>[];
    for (final project in _projects) {
      final designs = _designs
          .where((d) => d.projectId == project.id)
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      summaries.add(ProjectSummary(project: project, designs: designs));
    }
    summaries.sort((a, b) {
      if (a.project.isFavorite != b.project.isFavorite) {
        return a.project.isFavorite ? -1 : 1;
      }
      return b.project.updatedAt.compareTo(a.project.updatedAt);
    });
    return summaries;
  }

  ProjectSummary? summaryForProject(int projectId) {
    for (final summary in projectSummaries) {
      if (summary.project.id == projectId) return summary;
    }
    return null;
  }

  Project? projectById(int? id) {
    if (id == null) return null;
    for (final project in _projects) {
      if (project.id == id) return project;
    }
    return null;
  }

  DesignRecord? designById(int? id) {
    if (id == null) return null;
    for (final design in _designs) {
      if (design.id == id) return design;
    }
    return null;
  }

  List<DesignRecord> designsForProject(int projectId) {
    final list = _designs.where((d) => d.projectId == projectId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  DesignRecord? latestDesignForProject(int projectId) {
    final list = designsForProject(projectId);
    return list.isEmpty ? null : list.first;
  }

  List<MaterialPreset> materialsFor(MaterialCategory category) {
    final list = _materials
        .where((m) => m.category == category)
        .toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  Future<void> load() async {
    _loading = true;
    _error = null;
    if (_memory) {
      _loading = false;
      notifyListeners();
      return;
    }
    try {
      final db = await _database!.database;
      final projectRows = await db.query(
        'projects',
        orderBy: 'is_favorite DESC, updated_at DESC',
      );
      final designRows = await db.query('designs', orderBy: 'created_at DESC');
      final materialRows = await db.query(
        'materials',
        orderBy: 'category ASC, name COLLATE NOCASE ASC',
      );
      _projects = projectRows.map(Project.fromMap).toList();
      _designs = _safeDesigns(designRows);
      _materials = materialRows.map(MaterialPreset.fromMap).toList();
      _error = null;
    } catch (e) {
      _error = 'Could not open the local library: $e';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  List<DesignRecord> _safeDesigns(List<Map<String, Object?>> rows) {
    final result = <DesignRecord>[];
    for (final row in rows) {
      try {
        result.add(DesignRecord.fromMap(row));
      } catch (_) {
        // Skip a corrupt row rather than losing the entire history.
      }
    }
    return result;
  }

  Future<void> refresh() => load();

  Future<Project> createProject({
    required String name,
    String client = '',
    String location = '',
    String engineer = '',
    String notes = '',
  }) async {
    final now = DateTime.now();
    final project = Project(
      name: name.trim().isEmpty ? 'Untitled project' : name.trim(),
      client: client.trim(),
      location: location.trim(),
      engineer: engineer.trim(),
      notes: notes.trim(),
      createdAt: now,
      updatedAt: now,
    );

    if (_memory) {
      final created = project.copyWith(id: _nextId(_projects.map((p) => p.id)));
      _projects = [created, ..._projects];
      notifyListeners();
      return created;
    }

    final db = await _database!.database;
    final id = await db.insert('projects', project.toMap());
    final created = project.copyWith(id: id);
    _projects = [created, ..._projects];
    notifyListeners();
    return created;
  }

  Future<void> updateProject(Project project) async {
    final updated = project.copyWith(updatedAt: DateTime.now());
    if (_memory) {
      _replaceProject(updated);
      notifyListeners();
      return;
    }
    final db = await _database!.database;
    await db.update(
      'projects',
      updated.toMap(),
      where: 'id = ?',
      whereArgs: [project.id],
    );
    _replaceProject(updated);
    notifyListeners();
  }

  void _replaceProject(Project project) {
    _projects = _projects
        .map((p) => p.id == project.id ? project : p)
        .toList();
  }

  Future<void> toggleFavorite(Project project) async {
    await updateProject(project.copyWith(isFavorite: !project.isFavorite));
  }

  Future<void> deleteProject(int id) async {
    if (_memory) {
      _projects = _projects.where((p) => p.id != id).toList();
      _designs = _designs.where((d) => d.projectId != id).toList();
      notifyListeners();
      return;
    }
    final db = await _database!.database;
    await db.delete('projects', where: 'id = ?', whereArgs: [id]);
    _projects = _projects.where((p) => p.id != id).toList();
    _designs = _designs.where((d) => d.projectId != id).toList();
    notifyListeners();
  }

  Future<DesignRecord> saveDesign({
    required int projectId,
    required String title,
    required MixDesignInput input,
  }) async {
    final now = DateTime.now();
    final result = MixDesignEngine.calculate(input);
    final record = DesignRecord(
      projectId: projectId,
      title: title.trim().isEmpty ? '${input.grade.label} mix' : title.trim(),
      input: input,
      result: result,
      createdAt: now,
      updatedAt: now,
    );

    if (_memory) {
      final created = record.copyWith(id: _nextId(_designs.map((d) => d.id)));
      _designs = [created, ..._designs];
      _touchProject(projectId, now);
      notifyListeners();
      return created;
    }

    final db = await _database!.database;
    final id = await db.insert('designs', record.toMap());
    await db.update(
      'projects',
      {'updated_at': now.millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [projectId],
    );
    final created = record.copyWith(id: id);
    _designs = [created, ..._designs];
    _touchProject(projectId, now);
    notifyListeners();
    return created;
  }

  void _touchProject(int projectId, DateTime now) {
    _projects = _projects
        .map((p) => p.id == projectId ? p.copyWith(updatedAt: now) : p)
        .toList();
  }

  Future<void> deleteDesign(int id) async {
    if (_memory) {
      _designs = _designs.where((d) => d.id != id).toList();
      notifyListeners();
      return;
    }
    final db = await _database!.database;
    await db.delete('designs', where: 'id = ?', whereArgs: [id]);
    _designs = _designs.where((d) => d.id != id).toList();
    notifyListeners();
  }

  Future<DesignRecord> duplicateDesign(DesignRecord source) async {
    return saveDesign(
      projectId: source.projectId,
      title: '${source.title} (copy)',
      input: source.input,
    );
  }

  Future<MaterialPreset> saveMaterial(MaterialPreset preset) async {
    final now = DateTime.now();
    if (preset.id != null) {
      final updated = preset.copyWith(updatedAt: now);
      if (_memory) {
        _materials = _materials
            .map((m) => m.id == preset.id ? updated : m)
            .toList();
        notifyListeners();
        return updated;
      }
      final db = await _database!.database;
      await db.update(
        'materials',
        updated.toMap(),
        where: 'id = ?',
        whereArgs: [preset.id],
      );
      _materials = _materials
          .map((m) => m.id == preset.id ? updated : m)
          .toList();
      notifyListeners();
      return updated;
    }

    if (_memory) {
      final created =
          preset.copyWith(id: _nextId(_materials.map((m) => m.id)));
      _materials = [..._materials, created];
      notifyListeners();
      return created;
    }
    final db = await _database!.database;
    final id = await db.insert('materials', preset.toMap());
    final created = preset.copyWith(id: id);
    _materials = [..._materials, created];
    notifyListeners();
    return created;
  }

  Future<void> deleteMaterial(int id) async {
    if (_memory) {
      _materials = _materials.where((m) => m.id != id).toList();
      notifyListeners();
      return;
    }
    final db = await _database!.database;
    await db.delete('materials', where: 'id = ?', whereArgs: [id]);
    _materials = _materials.where((m) => m.id != id).toList();
    notifyListeners();
  }

  Future<void> clearAll() async {
    if (_memory) {
      _projects = [];
      _designs = [];
      _materials = [];
      notifyListeners();
      return;
    }
    await _database!.deleteAllData();
    _projects = [];
    _designs = [];
    _materials = [];
    notifyListeners();
  }

  int _nextId(Iterable<int?> ids) {
    var max = 0;
    for (final id in ids) {
      if (id != null && id > max) max = id;
    }
    return max + 1;
  }
}
