import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/charts.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/fields.dart';
import '../../data/app_repository.dart';
import '../../data/design_record.dart';
import '../../data/material_preset.dart';
import '../../data/project.dart';
import '../../domain/mix_design_engine.dart';
import '../../domain/mix_design_validator.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/mix_design_input.dart';
import '../../domain/models/mix_design_result.dart';
import '../projects/project_form_sheet.dart';
import '../widgets/dialogs.dart';

class DesignWizardScreen extends StatefulWidget {
  const DesignWizardScreen({
    super.key,
    required this.initialInput,
    this.initialProjectId,
    this.initialTitle,
    this.editingDesignId,
  });

  final MixDesignInput initialInput;
  final int? initialProjectId;
  final String? initialTitle;
  final int? editingDesignId;

  @override
  State<DesignWizardScreen> createState() => _DesignWizardScreenState();
}

class _DesignWizardScreenState extends State<DesignWizardScreen> {
  static const _stepTitles = [
    'Project & exposure',
    'Workability',
    'Cement & admixture',
    'Aggregates',
    'Review & save',
  ];

  static const _stepSubtitles = [
    'Set the structural context and the durability class that will cap the mix.',
    'Fix the slump, placement method and free water–cement ratio.',
    'Enter the binder and chemical admixture properties.',
    'Describe the fine and coarse aggregates, including site moisture.',
    'Check the calculated mix, then save it to the project history.',
  ];

  late MixDesignInput _input;
  late final TextEditingController _title;
  late int? _projectId;
  late bool _measuredStrength;
  final _pageController = PageController();
  int _step = 0;
  bool _saving = false;
  bool _titleEdited = false;

  @override
  void initState() {
    super.initState();
    _input = widget.initialInput;
    _projectId = widget.initialProjectId;
    _title = TextEditingController(
      text: widget.initialTitle ?? '${_input.grade.label} mix',
    );
    _measuredStrength = _input.cementStrengthMpa != null;
    _titleEdited = widget.initialTitle != null;
  }

  @override
  void dispose() {
    _title.dispose();
    _pageController.dispose();
    super.dispose();
  }

  MixDesignValidation get _validation => MixDesignValidator.validate(_input);

  MixDesignResult? get _result {
    try {
      return MixDesignEngine.calculate(_input);
    } catch (_) {
      return null;
    }
  }

  List<ValidationIssue> _issuesForStep(int step) {
    final fields = switch (step) {
      1 => const {
        'slumpMm',
        'batchVolume',
        'pumpReductionPercent',
        'manualWc',
      },
      2 => const {
        'cementSg',
        'cementStrengthMpa',
        'maxCementContent',
        'admixtureDosagePercent',
        'admixtureWaterReductionPercent',
        'admixtureSg',
      },
      3 => const {
        'faSg',
        'faMoisturePercent',
        'faAbsorptionPercent',
        'caSg',
        'caMoisturePercent',
        'caAbsorptionPercent',
      },
      _ => const <String>{},
    };
    return _validation.blocking
        .where((issue) => fields.contains(issue.field))
        .toList();
  }

  void _update(MixDesignInput input) {
    setState(() => _input = input);
  }

  void _setGrade(ConcreteGrade grade) {
    setState(() {
      _input = _input.copyWith(grade: grade);
      if (!_titleEdited) _title.text = '${grade.label} mix';
    });
  }

  void _goToStep(int step) {
    if (step < 0 || step > 4) return;
    FocusScope.of(context).unfocus();
    setState(() => _step = step);
    _pageController.animateToPage(
      step,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _next() async {
    FocusScope.of(context).unfocus();
    if (_step == 0) {
      if (_projectId == null) {
        showAppSnackBar(
          context,
          'Choose a project or create one before continuing.',
          error: true,
        );
        return;
      }
      _goToStep(1);
      return;
    }
    if (_step == 4) {
      await _save();
      return;
    }
    final issues = _issuesForStep(_step);
    if (issues.isNotEmpty) {
      showAppSnackBar(context, issues.first.message, error: true);
      return;
    }
    _goToStep(_step + 1);
  }

  void _back() {
    if (_step == 0) {
      _confirmClose();
    } else {
      _goToStep(_step - 1);
    }
  }

  Future<void> _confirmClose() async {
    final leave = await showConfirmDialog(
      context,
      title: 'Discard this design?',
      message:
          'Unsaved inputs will be lost. Saved revisions already in the project history are not affected.',
      confirmLabel: 'Discard',
    );
    if (leave && mounted) Navigator.of(context).pop();
  }

  int _stepForField(String field) {
    if (const {
      'slumpMm',
      'batchVolume',
      'pumpReductionPercent',
      'manualWc',
    }.contains(field)) {
      return 1;
    }
    if (const {
      'cementSg',
      'cementStrengthMpa',
      'maxCementContent',
      'admixtureDosagePercent',
      'admixtureWaterReductionPercent',
      'admixtureSg',
    }.contains(field)) {
      return 2;
    }
    if (const {
      'faSg',
      'faMoisturePercent',
      'faAbsorptionPercent',
      'caSg',
      'caMoisturePercent',
      'caAbsorptionPercent',
    }.contains(field)) {
      return 3;
    }
    return 0;
  }

  Future<void> _save() async {
    if (_saving) return;
    final validation = _validation;
    if (!validation.isValid) {
      final first = validation.blocking.first;
      _goToStep(_stepForField(first.field));
      showAppSnackBar(context, first.message, error: true);
      return;
    }
    if (_projectId == null) {
      _goToStep(0);
      showAppSnackBar(context, 'Choose a project before saving.', error: true);
      return;
    }
    setState(() => _saving = true);
    try {
      final repository = context.read<AppRepository>();
      final record = await repository.saveDesign(
        projectId: _projectId!,
        title: _title.text.trim().isEmpty
            ? '${_input.grade.label} mix'
            : _title.text,
        input: _input,
      );
      if (!mounted) return;
      Navigator.of(context).pop<DesignRecord>(record);
    } catch (error) {
      if (mounted) {
        showAppSnackBar(context, 'Could not save the design: $error', error: true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _chooseProject() async {
    final repository = context.read<AppRepository>();
    final projects = repository.projects;
    final selected = await showModalBottomSheet<int>(
      context: context,
      useSafeArea: true,
      builder: (context) => _ProjectPickerSheet(
        projects: projects,
        selectedId: _projectId,
      ),
    );
    if (selected == null || !mounted) return;
    if (selected == -1) {
      await _createProject();
      return;
    }
    setState(() => _projectId = selected);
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
      setState(() => _projectId = project.id);
      showAppSnackBar(context, 'Project “${project.name}” created.');
    } catch (error) {
      if (mounted) {
        showAppSnackBar(context, 'Could not create project: $error', error: true);
      }
    }
  }

  void _applyPreset(MaterialPreset preset) {
    setState(() {
      _input = preset.applyTo(_input);
      _measuredStrength = _input.cementStrengthMpa != null;
    });
    showAppSnackBar(context, 'Applied “${preset.name}”.');
  }

  Future<void> _savePreset(MaterialCategory category) async {
    final name = await showTextPrompt(
      context,
      title: 'Save ${category.label.toLowerCase()} preset',
      label: 'Preset name',
      helper: 'Use a name you will recognise on site.',
      initialValue: switch (category) {
        MaterialCategory.cement => _input.cementType.label,
        MaterialCategory.fineAggregate => _input.faType.label,
        MaterialCategory.coarseAggregate =>
          '${_input.caNominalSize} mm ${_input.caShape.label.toLowerCase()}',
        MaterialCategory.admixture => _input.admixtureType.label,
      },
      confirmLabel: 'Save preset',
    );
    if (name == null || !mounted) return;
    try {
      final preset = MaterialPreset.fromInput(
        category: category,
        name: name,
        input: _input,
      );
      await context.read<AppRepository>().saveMaterial(preset);
      if (mounted) showAppSnackBar(context, 'Preset “$name” saved.');
    } catch (error) {
      if (mounted) {
        showAppSnackBar(context, 'Could not save preset: $error', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final repository = context.watch<AppRepository>();
    final project = repository.projectById(_projectId);
    final result = _result;
    final validation = _validation;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: _confirmClose,
          tooltip: 'Close',
          icon: const Icon(Icons.close_rounded),
        ),
        title: Text(
          widget.editingDesignId == null ? 'New mix design' : 'Edit mix design',
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: Text(
                '${_step + 1} / 5',
                style: TextStyle(
                  fontFamily: 'IBMPlexMono',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(62),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
            child: StepProgress(
              current: _step,
              labels: const ['Project', 'Work', 'Binder', 'Aggregate', 'Review'],
              onTap: (index) {
                if (index < _step) _goToStep(index);
              },
            ),
          ),
        ),
      ),
      body: PageView(
        controller: _pageController,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          _projectStep(repository, project),
          _workabilityStep(result),
          _binderStep(repository, result),
          _aggregateStep(repository, result),
          _reviewStep(repository, project, result, validation),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        leading: _step == 0
            ? null
            : IconButton.outlined(
                onPressed: _saving ? null : _back,
                tooltip: 'Back',
                icon: const Icon(Icons.arrow_back_rounded, size: 19),
              ),
        hint: _bottomHint(),
        children: [
          FilledButton.icon(
            onPressed: _saving ? null : _next,
            icon: _saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Icon(
                    _step == 4
                        ? Icons.check_rounded
                        : Icons.arrow_forward_rounded,
                    size: 19,
                  ),
            label: Text(
              _saving
                  ? 'Saving…'
                  : _step == 4
                  ? 'Save design'
                  : 'Continue',
            ),
          ),
        ],
      ),
    );
  }

  String _bottomHint() {
    if (_step == 0) {
      return _projectId == null
          ? 'Choose a project to continue'
          : _stepTitles[_step];
    }
    if (_step == 4) {
      final result = _result;
      if (result == null) return 'Review the inputs before saving';
      return '${result.checks.where((c) => c.status == CheckStatus.pass).length}'
          '/${result.checks.length} checks pass · ${result.mixRatioString}';
    }
    final issues = _issuesForStep(_step);
    if (issues.isNotEmpty) return issues.first.message;
    return _stepTitles[_step];
  }

  Widget _projectStep(AppRepository repository, Project? project) {
    final minGrade = _input.exposure.minGradeFor(_input.memberType);
    final belowMinimum =
        minGrade != null && _input.grade.fck < minGrade.fck;
    return PageScroll(
      children: [
        _StepIntro(
          index: 0,
          title: _stepTitles[0],
          subtitle: _stepSubtitles[0],
        ),
        const SizedBox(height: 16),
        _SectionCard(
          icon: Icons.folder_outlined,
          title: 'Project',
          subtitle: 'Revisions are grouped under a project.',
          child: _ProjectSelector(
            project: project,
            onChoose: _chooseProject,
            onCreate: _createProject,
          ),
        ),
        const SizedBox(height: 12),
        _SectionCard(
          icon: Icons.straighten_rounded,
          title: 'Concrete grade',
          subtitle:
              'Characteristic cube strength at 28 days. The target mean strength adds the IS 10262 margin.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  for (final grade in ConcreteGrade.values)
                    ChoiceChip(
                      label: Text(grade.label),
                      selected: _input.grade == grade,
                      onSelected: (_) => _setGrade(grade),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                '${_input.grade.label} · fck = ${n(_input.grade.fck, decimals: 0)} N/mm² · assumed S = ${n(_input.grade.assumedSigma, decimals: 1)} N/mm²',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _SectionCard(
          icon: Icons.domain_outlined,
          title: 'Member type',
          subtitle: 'IS 456 durability limits differ for RCC and PCC.',
          child: AppSegmented<MemberType>(
            options: [
              for (final type in MemberType.values)
                AppSegment(
                  value: type,
                  label: type.label,
                  icon: type == MemberType.reinforced
                      ? Icons.grid_4x4_rounded
                      : Icons.crop_square_rounded,
                ),
            ],
            selected: _input.memberType,
            onChanged: (value) =>
                _update(_input.copyWith(memberType: value)),
            wrap: false,
          ),
        ),
        const SizedBox(height: 12),
        _SectionCard(
          icon: Icons.wb_sunny_outlined,
          title: 'Exposure class',
          subtitle:
              'The selected class caps the free w/c ratio and sets a minimum cement content.',
          child: Column(
            children: [
              for (var i = 0; i < ExposureClass.values.length; i++) ...[
                ChoiceCard(
                  title: ExposureClass.values[i].label,
                  subtitle: ExposureClass.values[i].description,
                  selected: _input.exposure == ExposureClass.values[i],
                  onTap: () => _update(
                    _input.copyWith(exposure: ExposureClass.values[i]),
                  ),
                  icon: switch (ExposureClass.values[i]) {
                    ExposureClass.mild => Icons.home_outlined,
                    ExposureClass.moderate => Icons.cloud_outlined,
                    ExposureClass.severe => Icons.water_damage_outlined,
                    ExposureClass.verySevere => Icons.waves_rounded,
                    ExposureClass.extreme => Icons.warning_amber_rounded,
                  },
                  trailing: _ExposureLimit(
                    exposure: ExposureClass.values[i],
                    memberType: _input.memberType,
                  ),
                ),
                if (i < ExposureClass.values.length - 1)
                  const SizedBox(height: 8),
              ],
            ],
          ),
        ),
        if (belowMinimum) ...[
          const SizedBox(height: 12),
          InfoBanner(
            tone: BannerTone.warning,
            title: 'Grade below IS 456 minimum',
            message:
                '${_input.exposure.label} exposure requires at least ${minGrade.label} for ${_input.memberType.label.toLowerCase()}. You can continue, but the durability check will flag it.',
          ),
        ],
        const SizedBox(height: 12),
        _SectionCard(
          icon: Icons.fact_check_outlined,
          title: 'Site control',
          subtitle:
              'Fair control adds 1 N/mm² to the assumed standard deviation.',
          child: AppSegmented<SiteControl>(
            options: [
              for (final control in SiteControl.values)
                AppSegment(
                  value: control,
                  label: control.label,
                  icon: control == SiteControl.good
                      ? Icons.verified_outlined
                      : Icons.rule_outlined,
                ),
            ],
            selected: _input.siteControl,
            onChanged: (value) =>
                _update(_input.copyWith(siteControl: value)),
            wrap: false,
          ),
        ),
      ],
    );
  }

  Widget _workabilityStep(MixDesignResult? result) {
    return PageScroll(
      children: [
        _StepIntro(
          index: 1,
          title: _stepTitles[1],
          subtitle: _stepSubtitles[1],
        ),
        const SizedBox(height: 16),
        _SectionCard(
          icon: Icons.water_drop_outlined,
          title: 'Slump',
          subtitle:
              'IS 10262 water content is based on 50 mm slump; each 25 mm change adjusts water by 3%.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppSliderField(
                label: 'Target slump',
                value: _input.slumpMm.toDouble(),
                min: 10,
                max: 250,
                divisions: 48,
                valueText: '${_input.slumpMm} mm',
                onChanged: (value) =>
                    _update(_input.copyWith(slumpMm: value.round())),
                helper: 'Typical RCC: 75–150 mm. Pumped concrete: 100–180 mm.',
              ),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  for (final slump in const [25, 50, 75, 100, 125, 150, 200])
                    ChoiceChip(
                      label: Text('$slump'),
                      selected: _input.slumpMm == slump,
                      onSelected: (_) =>
                          _update(_input.copyWith(slumpMm: slump)),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _SectionCard(
          icon: Icons.construction_outlined,
          title: 'Placement',
          subtitle:
              'Pumped mixes may reduce the coarse aggregate volume by up to 10%.',
          child: Column(
            children: [
              AppSegmented<PlacementMethod>(
                options: [
                  for (final placement in PlacementMethod.values)
                    AppSegment(
                      value: placement,
                      label: placement.label,
                      icon: placement == PlacementMethod.pumped
                          ? Icons.arrow_upward_rounded
                          : Icons.arrow_downward_rounded,
                    ),
                ],
                selected: _input.placement,
                onChanged: (value) =>
                    _update(_input.copyWith(placement: value)),
                wrap: false,
              ),
              if (_input.placement == PlacementMethod.pumped) ...[
                const SizedBox(height: 12),
                AppSliderField(
                  label: 'Coarse aggregate reduction',
                  value: _input.pumpReductionPercent,
                  min: 0,
                  max: 10,
                  divisions: 20,
                  valueText: '${n(_input.pumpReductionPercent, decimals: 1)}%',
                  onChanged: (value) => _update(
                    _input.copyWith(pumpReductionPercent: value),
                  ),
                  helper: 'A 5% reduction is a common starting point for pump mixes.',
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        _SectionCard(
          icon: Icons.scale_outlined,
          title: 'Batch size',
          subtitle:
              'Quantities per m³ are fixed; this scales the trial batch preview.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppNumberField(
                label: 'Trial batch volume',
                value: _input.batchVolume,
                unit: 'm³',
                decimals: 3,
                min: 0.001,
                max: 10,
                errorText: _validation.firstFor('batchVolume'),
                onChanged: (value) =>
                    _update(_input.copyWith(batchVolume: value)),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  for (final volume in const [0.01, 0.05, 0.1, 0.25, 0.5, 1.0])
                    ChoiceChip(
                      label: Text('${nCompact(volume)} m³'),
                      selected:
                          (_input.batchVolume - volume).abs() < 0.0005,
                      onSelected: (_) =>
                          _update(_input.copyWith(batchVolume: volume)),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _SectionCard(
          icon: Icons.percent_rounded,
          title: 'Free water–cement ratio',
          subtitle:
              'Auto uses IS 10262 Fig. 1 capped by the IS 456 durability limit. Manual lets you test a chosen ratio.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppSegmented<WcMode>(
                options: [
                  for (final mode in WcMode.values)
                    AppSegment(
                      value: mode,
                      label: mode.label,
                      icon: mode == WcMode.auto
                          ? Icons.auto_awesome_outlined
                          : Icons.edit_outlined,
                    ),
                ],
                selected: _input.wcMode,
                onChanged: (value) => _update(_input.copyWith(wcMode: value)),
                wrap: false,
              ),
              if (_input.wcMode == WcMode.manual) ...[
                const SizedBox(height: 14),
                AppSliderField(
                  label: 'Manual w/c ratio',
                  value: _input.manualWc,
                  min: 0.20,
                  max: 0.80,
                  divisions: 60,
                  valueText: n(_input.manualWc, decimals: 2),
                  errorText: _validation.firstFor('manualWc'),
                  onChanged: (value) =>
                      _update(_input.copyWith(manualWc: value)),
                  helper:
                      'IS 456 limit for ${_input.exposure.label.toLowerCase()} ${_input.memberType.short}: ${n(_input.exposure.maxWcFor(_input.memberType), decimals: 2)}.',
                ),
                if (result != null) ...[
                  const SizedBox(height: 4),
                  WcScale(
                    designWc: result.designWc,
                    limitWc: result.durabilityMaxWc,
                  ),
                ],
              ] else if (result != null) ...[
                const SizedBox(height: 14),
                _AutoWcNote(result: result),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        _LiveResultCard(result: result, showScale: true),
      ],
    );
  }

  Widget _binderStep(AppRepository repository, MixDesignResult? result) {
    final cementPresets = repository.materialsFor(MaterialCategory.cement);
    final admixturePresets = repository.materialsFor(MaterialCategory.admixture);
    return PageScroll(
      children: [
        _StepIntro(
          index: 2,
          title: _stepTitles[2],
          subtitle: _stepSubtitles[2],
        ),
        const SizedBox(height: 16),
        _SectionCard(
          icon: Icons.inventory_2_outlined,
          title: 'Cement',
          subtitle:
              'The cement is treated as the full binder. Measured 28-day strength selects the Fig. 1 curve.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppSelectField<CementType>(
                label: 'Cement type',
                value: _input.cementType,
                items: [
                  for (final type in CementType.values)
                    DropdownMenuItem(value: type, child: Text(type.label)),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  _update(
                    _input.copyWith(
                      cementType: value,
                      cementSg: value.defaultSg,
                    ),
                  );
                },
                helper: _input.cementType.description,
              ),
              const SizedBox(height: 12),
              AppFormRow(
                children: [
                  AppNumberField(
                    label: 'Specific gravity',
                    value: _input.cementSg,
                    decimals: 2,
                    min: 2.5,
                    max: 3.5,
                    errorText: _validation.firstFor('cementSg'),
                    onChanged: (value) =>
                        _update(_input.copyWith(cementSg: value)),
                  ),
                  AppNumberField(
                    label: 'Maximum cement content',
                    value: _input.maxCementContent,
                    unit: 'kg/m³',
                    decimals: 0,
                    min: 250,
                    max: 600,
                    errorText: _validation.firstFor('maxCementContent'),
                    onChanged: (value) =>
                        _update(_input.copyWith(maxCementContent: value)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              AppSwitchRow(
                title: 'Use measured 28-day strength',
                subtitle:
                    'Optional. Overrides the cement type default and selects a Fig. 1 curve directly.',
                value: _measuredStrength,
                onChanged: (value) {
                  setState(() {
                    _measuredStrength = value;
                    _input = _input.copyWith(
                      cementStrengthMpa: value
                          ? (_input.cementStrengthMpa ?? 50)
                          : null,
                    );
                  });
                },
              ),
              if (_measuredStrength) ...[
                const SizedBox(height: 10),
                AppNumberField(
                  label: 'Measured 28-day cement strength',
                  value: _input.cementStrengthMpa,
                  unit: 'N/mm²',
                  decimals: 1,
                  min: 20,
                  max: 80,
                  errorText: _validation.firstFor('cementStrengthMpa'),
                  onChanged: (value) => _update(
                    _input.copyWith(cementStrengthMpa: value),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              _PresetStrip(
                presets: cementPresets,
                onApply: _applyPreset,
                onSave: () => _savePreset(MaterialCategory.cement),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _SectionCard(
          icon: Icons.science_outlined,
          title: 'Admixture',
          subtitle:
              'Water reduction is applied before cement content. Dosage is a percentage of cement mass.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppSegmented<AdmixtureType>(
                options: [
                  for (final type in AdmixtureType.values)
                    AppSegment(value: type, label: type.label),
                ],
                selected: _input.admixtureType,
                onChanged: (value) {
                  setState(() {
                    _input = _input.copyWith(
                      admixtureType: value,
                      admixtureDosagePercent: value == AdmixtureType.none
                          ? _input.admixtureDosagePercent
                          : value.defaultDosagePercent,
                      admixtureWaterReductionPercent:
                          value == AdmixtureType.none
                          ? _input.admixtureWaterReductionPercent
                          : value.defaultWaterReductionPercent,
                      admixtureSg: value == AdmixtureType.none
                          ? _input.admixtureSg
                          : value.defaultSg,
                    );
                  });
                },
              ),
              if (_input.hasAdmixture) ...[
                const SizedBox(height: 14),
                AppFormRow(
                  children: [
                    AppNumberField(
                      label: 'Dosage',
                      value: _input.admixtureDosagePercent,
                      unit: '%',
                      decimals: 2,
                      min: 0,
                      max: 5,
                      errorText: _validation.firstFor(
                        'admixtureDosagePercent',
                      ),
                      onChanged: (value) => _update(
                        _input.copyWith(admixtureDosagePercent: value),
                      ),
                    ),
                    AppNumberField(
                      label: 'Water reduction',
                      value: _input.admixtureWaterReductionPercent,
                      unit: '%',
                      decimals: 1,
                      min: 0,
                      max: 40,
                      errorText: _validation.firstFor(
                        'admixtureWaterReductionPercent',
                      ),
                      onChanged: (value) => _update(
                        _input.copyWith(
                          admixtureWaterReductionPercent: value,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                AppNumberField(
                  label: 'Admixture specific gravity',
                  value: _input.admixtureSg,
                  decimals: 2,
                  min: 0.9,
                  max: 1.4,
                  errorText: _validation.firstFor('admixtureSg'),
                  onChanged: (value) =>
                      _update(_input.copyWith(admixtureSg: value)),
                ),
              ],
              const SizedBox(height: 12),
              _PresetStrip(
                presets: admixturePresets,
                onApply: _applyPreset,
                onSave: _input.hasAdmixture
                    ? () => _savePreset(MaterialCategory.admixture)
                    : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _LiveResultCard(result: result),
      ],
    );
  }

  Widget _aggregateStep(AppRepository repository, MixDesignResult? result) {
    final finePresets =
        repository.materialsFor(MaterialCategory.fineAggregate);
    final coarsePresets =
        repository.materialsFor(MaterialCategory.coarseAggregate);
    return PageScroll(
      children: [
        _StepIntro(
          index: 3,
          title: _stepTitles[3],
          subtitle: _stepSubtitles[3],
        ),
        const SizedBox(height: 16),
        _SectionCard(
          icon: Icons.grain,
          title: 'Fine aggregate',
          subtitle:
              'Zone II natural sand is the most common default. Moisture is the as-batched value.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppFormRow(
                children: [
                  AppSelectField<FineAggregateZone>(
                    label: 'Grading zone',
                    value: _input.faZone,
                    items: [
                      for (final zone in FineAggregateZone.values)
                        DropdownMenuItem(
                          value: zone,
                          child: Text(zone.label),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        _update(_input.copyWith(faZone: value));
                      }
                    },
                  ),
                  AppSelectField<FineAggregateType>(
                    label: 'Sand type',
                    value: _input.faType,
                    items: [
                      for (final type in FineAggregateType.values)
                        DropdownMenuItem(
                          value: type,
                          child: Text(type.label),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        _update(_input.copyWith(faType: value));
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              AppFormRow(
                children: [
                  AppNumberField(
                    label: 'Specific gravity',
                    value: _input.faSg,
                    decimals: 2,
                    min: 1.8,
                    max: 3.2,
                    errorText: _validation.firstFor('faSg'),
                    onChanged: (value) =>
                        _update(_input.copyWith(faSg: value)),
                  ),
                  AppNumberField(
                    label: 'Moisture',
                    value: _input.faMoisturePercent,
                    unit: '%',
                    decimals: 2,
                    errorText: _validation.firstFor('faMoisturePercent'),
                    onChanged: (value) => _update(
                      _input.copyWith(faMoisturePercent: value),
                    ),
                  ),
                  AppNumberField(
                    label: 'Absorption',
                    value: _input.faAbsorptionPercent,
                    unit: '%',
                    decimals: 2,
                    errorText: _validation.firstFor('faAbsorptionPercent'),
                    onChanged: (value) => _update(
                      _input.copyWith(faAbsorptionPercent: value),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _input.faMoisturePercent >= _input.faAbsorptionPercent
                    ? 'At or above SSD: the aggregate brings free water into the batch.'
                    : 'Below SSD: the aggregate will absorb water; the batch needs extra water.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 10.5,
                  color: _input.faMoisturePercent >= _input.faAbsorptionPercent
                      ? AppColors.success
                      : AppColors.warning,
                ),
              ),
              const SizedBox(height: 10),
              _PresetStrip(
                presets: finePresets,
                onApply: _applyPreset,
                onSave: () => _savePreset(MaterialCategory.fineAggregate),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _SectionCard(
          icon: Icons.landscape_outlined,
          title: 'Coarse aggregate',
          subtitle:
              'Angular crushed stone is the IS 10262 Table 5 basis. Rounded gravel reduces water demand.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppSegmented<int>(
                options: const [
                  AppSegment(value: 10, label: '10 mm'),
                  AppSegment(value: 20, label: '20 mm'),
                  AppSegment(value: 40, label: '40 mm'),
                ],
                selected: _input.caNominalSize,
                onChanged: (value) =>
                    _update(_input.copyWith(caNominalSize: value)),
                wrap: false,
              ),
              const SizedBox(height: 12),
              AppSelectField<CoarseAggregateShape>(
                label: 'Aggregate shape',
                value: _input.caShape,
                items: [
                  for (final shape in CoarseAggregateShape.values)
                    DropdownMenuItem(
                      value: shape,
                      child: Text(shape.label),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    _update(_input.copyWith(caShape: value));
                  }
                },
                helper: _input.caShape.description,
              ),
              const SizedBox(height: 12),
              AppFormRow(
                children: [
                  AppNumberField(
                    label: 'Specific gravity',
                    value: _input.caSg,
                    decimals: 2,
                    min: 1.8,
                    max: 3.2,
                    errorText: _validation.firstFor('caSg'),
                    onChanged: (value) =>
                        _update(_input.copyWith(caSg: value)),
                  ),
                  AppNumberField(
                    label: 'Moisture',
                    value: _input.caMoisturePercent,
                    unit: '%',
                    decimals: 2,
                    errorText: _validation.firstFor('caMoisturePercent'),
                    onChanged: (value) => _update(
                      _input.copyWith(caMoisturePercent: value),
                    ),
                  ),
                  AppNumberField(
                    label: 'Absorption',
                    value: _input.caAbsorptionPercent,
                    unit: '%',
                    decimals: 2,
                    errorText: _validation.firstFor('caAbsorptionPercent'),
                    onChanged: (value) => _update(
                      _input.copyWith(caAbsorptionPercent: value),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _PresetStrip(
                presets: coarsePresets,
                onApply: _applyPreset,
                onSave: () => _savePreset(MaterialCategory.coarseAggregate),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _SectionCard(
          icon: Icons.water_drop_outlined,
          title: 'Moisture correction',
          subtitle:
              'Converts SSD design masses to as-batched wet masses and adjusts added water.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppSwitchRow(
                title: 'Apply moisture correction',
                subtitle:
                    'Turn this off to report dry/SSD batching quantities only.',
                value: _input.applyMoistureCorrection,
                onChanged: (value) =>
                    _update(_input.copyWith(applyMoistureCorrection: value)),
              ),
              if (result != null) ...[
                const SizedBox(height: 12),
                _MoistureMini(result: result.moisture),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        _LiveResultCard(result: result),
      ],
    );
  }

  Widget _reviewStep(
    AppRepository repository,
    Project? project,
    MixDesignResult? result,
    MixDesignValidation validation,
  ) {
    return PageScroll(
      children: [
        _StepIntro(
          index: 4,
          title: _stepTitles[4],
          subtitle: _stepSubtitles[4],
        ),
        const SizedBox(height: 16),
        _SectionCard(
          icon: Icons.drive_file_rename_outline_rounded,
          title: 'Design title',
          subtitle: 'This label appears in the project history and PDF report.',
          child: AppTextField(
            label: 'Title',
            controller: _title,
            textInputAction: TextInputAction.done,
            onChanged: (_) => _titleEdited = true,
            hint: 'e.g. M30 raft · Revision 2',
          ),
        ),
        const SizedBox(height: 12),
        _SectionCard(
          icon: Icons.summarize_outlined,
          title: 'Input summary',
          subtitle: project?.name ?? 'No project selected',
          child: Column(
            children: [
              _SummaryRow(
                label: 'Project',
                value: project?.name ?? '—',
              ),
              _SummaryRow(
                label: 'Grade / exposure',
                value:
                    '${_input.grade.label} · ${_input.exposure.label} · ${_input.memberType.short}',
              ),
              _SummaryRow(
                label: 'Slump / placement',
                value:
                    '${_input.slumpMm} mm · ${_input.placement.label}',
              ),
              _SummaryRow(
                label: 'Cement',
                value:
                    '${_input.cementType.label} · SG ${n(_input.cementSg, decimals: 2)}',
              ),
              _SummaryRow(
                label: 'Admixture',
                value: _input.hasAdmixture
                    ? '${_input.admixtureType.label} · ${n(_input.admixtureDosagePercent, decimals: 2)}%'
                    : 'None',
              ),
              _SummaryRow(
                label: 'Fine aggregate',
                value:
                    '${_input.faType.label} · ${_input.faZone.label} · SG ${n(_input.faSg, decimals: 2)}',
              ),
              _SummaryRow(
                label: 'Coarse aggregate',
                value:
                    '${_input.caNominalSize} mm · ${_input.caShape.label} · SG ${n(_input.caSg, decimals: 2)}',
              ),
              _SummaryRow(
                label: 'Trial batch',
                value: '${n(_input.batchVolume, decimals: 3)} m³',
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (result == null)
          const InfoBanner(
            tone: BannerTone.danger,
            title: 'Calculation cannot run',
            message:
                'One or more inputs are outside the supported range. Go back and check the highlighted fields.',
          )
        else ...[
          _ReviewResult(result: result),
          const SizedBox(height: 12),
          _ReviewChecks(result: result),
          if (result.warnings.isNotEmpty) ...[
            const SizedBox(height: 12),
            InfoBanner(
              tone: BannerTone.warning,
              title: 'Review before site use',
              message: result.warnings.join('\n'),
            ),
          ],
          const SizedBox(height: 12),
          InfoBanner(
            tone: BannerTone.info,
            title: widget.editingDesignId == null
                ? 'Saving creates the first revision'
                : 'Saving creates a new revision',
            message:
                'The calculation is stored locally with the project. Earlier revisions are kept intact, and you can export a PDF from the result screen.',
          ),
        ],
        if (validation.warnings.isNotEmpty) ...[
          const SizedBox(height: 12),
          _ValidationWarnings(validation: validation),
        ],
      ],
    );
  }
}

class _StepIntro extends StatelessWidget {
  const _StepIntro({
    required this.index,
    required this.title,
    required this.subtitle,
  });

  final int index;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'STEP ${index + 1} OF 5',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: scheme.primary,
            letterSpacing: 1.4,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          title,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.title,
    required this.child,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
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
                width: 33,
                height: 33,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, size: 17, color: scheme.onPrimaryContainer),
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
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 10.5,
                          height: 1.4,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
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

class _ProjectSelector extends StatelessWidget {
  const _ProjectSelector({
    required this.project,
    required this.onChoose,
    required this.onCreate,
  });

  final Project? project;
  final VoidCallback onChoose;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (project == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.7),
              ),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.folder_open_outlined,
                  size: 26,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(height: 7),
                Text(
                  'No project selected',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Choose an existing project or create a new one.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onChoose,
                  icon: const Icon(Icons.folder_outlined, size: 17),
                  label: const Text('Choose'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.icon(
                  onPressed: onCreate,
                  icon: const Icon(Icons.add_rounded, size: 17),
                  label: const Text('New project'),
                ),
              ),
            ],
          ),
        ],
      );
    }
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: scheme.primary,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.folder_outlined,
              size: 18,
              color: scheme.onPrimary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  project!.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (project!.client.isNotEmpty ||
                    project!.location.isNotEmpty) ...[
                  const SizedBox(height: 1),
                  Text(
                    [
                      if (project!.client.isNotEmpty) project!.client,
                      if (project!.location.isNotEmpty) project!.location,
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 10.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          TextButton(
            onPressed: onChoose,
            child: const Text('Change'),
          ),
        ],
      ),
    );
  }
}

class _ProjectPickerSheet extends StatelessWidget {
  const _ProjectPickerSheet({
    required this.projects,
    required this.selectedId,
  });

  final List<Project> projects;
  final int? selectedId;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(
            eyebrow: 'Project',
            title: 'Choose a project',
            subtitle: 'Revisions for this mix will be saved under the project.',
          ),
          const SizedBox(height: 12),
          if (projects.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'No projects yet. Create one to continue.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            )
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: projects.length,
                separatorBuilder: (_, _) => const SizedBox(height: 6),
                itemBuilder: (context, index) {
                  final project = projects[index];
                  final selected = project.id == selectedId;
                  return Material(
                    color: selected
                        ? scheme.primaryContainer.withValues(alpha: 0.5)
                        : scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      onTap: () => Navigator.of(context).pop(project.id),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Icon(
                              Icons.folder_outlined,
                              size: 20,
                              color: selected
                                  ? scheme.primary
                                  : scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    project.name,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                  if (project.client.isNotEmpty ||
                                      project.location.isNotEmpty)
                                    Text(
                                      [
                                        if (project.client.isNotEmpty)
                                          project.client,
                                        if (project.location.isNotEmpty)
                                          project.location,
                                      ].join(' · '),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            fontSize: 10.5,
                                            color: scheme.onSurfaceVariant,
                                          ),
                                    ),
                                ],
                              ),
                            ),
                            if (selected)
                              Icon(
                                Icons.check_circle_rounded,
                                size: 19,
                                color: scheme.primary,
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).pop(-1),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Create a new project'),
          ),
        ],
      ),
    );
  }
}

class _ExposureLimit extends StatelessWidget {
  const _ExposureLimit({required this.exposure, required this.memberType});

  final ExposureClass exposure;
  final MemberType memberType;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final minGrade = exposure.minGradeFor(memberType);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (minGrade != null)
          Text(
            minGrade.label,
            style: TextStyle(
              fontFamily: 'IBMPlexMono',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: scheme.primary,
            ),
          ),
        const SizedBox(height: 2),
        Text(
          'w/c ≤ ${n(exposure.maxWcFor(memberType), decimals: 2)}',
          style: TextStyle(
            fontFamily: 'IBMPlexMono',
            fontSize: 9,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _AutoWcNote extends StatelessWidget {
  const _AutoWcNote({required this.result});

  final MixDesignResult result;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.auto_awesome_outlined,
                size: 15,
                color: scheme.primary,
              ),
              const SizedBox(width: 6),
              Text(
                'Auto selected ${n(result.designWc, decimals: 3)}',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                result.wcBasis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontSize: 8,
                  letterSpacing: 0.2,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          WcScale(
            designWc: result.designWc,
            limitWc: result.durabilityMaxWc,
          ),
          const SizedBox(height: 4),
          Text(
            'Fig. 1 estimate ${n(result.fig1Wc, decimals: 3)} · IS 456 limit ${n(result.durabilityMaxWc, decimals: 2)} · ${IsCurveLabel.of(result.fig1Curve)}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 10,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

abstract final class IsCurveLabel {
  static String of(int curve) => switch (curve) {
    1 => 'Fig. 1 curve 1',
    2 => 'Fig. 1 curve 2',
    _ => 'Fig. 1 curve 3',
  };
}

class _LiveResultCard extends StatelessWidget {
  const _LiveResultCard({required this.result, this.showScale = false});

  final MixDesignResult? result;
  final bool showScale;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final result = this.result;
    if (result == null) {
      return const InfoBanner(
        tone: BannerTone.warning,
        title: 'Live calculation unavailable',
        message: 'Check the values entered in this step.',
      );
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.inverseSurface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.bolt_rounded,
                size: 16,
                color: scheme.inversePrimary,
              ),
              const SizedBox(width: 6),
              Text(
                'LIVE PREVIEW',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontSize: 8.5,
                  letterSpacing: 1.1,
                  color: scheme.inversePrimary,
                ),
              ),
              const Spacer(),
              Text(
                '${n(result.waterContent, decimals: 0)} kg water · ${n(result.cementContent, decimals: 0)} kg cement',
                style: TextStyle(
                  fontFamily: 'IBMPlexMono',
                  fontSize: 9,
                  color: scheme.onInverseSurface.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                n(result.designWc, decimals: 3),
                style: TextStyle(
                  fontFamily: 'IBMPlexMono',
                  fontSize: 30,
                  fontWeight: FontWeight.w600,
                  height: 1,
                  letterSpacing: -1,
                  color: scheme.onInverseSurface,
                ),
              ),
              const SizedBox(width: 7),
              Text(
                'free w/c',
                style: TextStyle(
                  fontSize: 11,
                  color: scheme.onInverseSurface.withValues(alpha: 0.55),
                ),
              ),
              const Spacer(),
              Text(
                result.mixRatioString,
                style: TextStyle(
                  fontFamily: 'IBMPlexMono',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: scheme.inversePrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _LiveMetric(
                label: 'TARGET',
                value: '${n(result.targetStrength, decimals: 1)} N/mm²',
              ),
              const SizedBox(width: 18),
              _LiveMetric(
                label: 'CEMENT',
                value: '${n(result.cementContent, decimals: 0)} kg/m³',
              ),
              const SizedBox(width: 18),
              _LiveMetric(
                label: 'TOTAL MASS',
                value: '${n(result.totalMass, decimals: 0)} kg/m³',
              ),
            ],
          ),
          if (showScale) ...[
            const SizedBox(height: 10),
            Theme(
              data: Theme.of(context).copyWith(
                colorScheme: scheme.copyWith(
                  onSurfaceVariant: scheme.onInverseSurface.withValues(
                    alpha: 0.55,
                  ),
                  onSurface: scheme.onInverseSurface,
                  surfaceContainerHigh: Colors.white.withValues(alpha: 0.12),
                  surfaceContainerLowest: scheme.inverseSurface,
                  outlineVariant: Colors.white.withValues(alpha: 0.2),
                ),
              ),
              child: WcScale(
                designWc: result.designWc,
                limitWc: result.durabilityMaxWc,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LiveMetric extends StatelessWidget {
  const _LiveMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 8,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.7,
            color: scheme.onInverseSurface.withValues(alpha: 0.45),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'IBMPlexMono',
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: scheme.onInverseSurface,
          ),
        ),
      ],
    );
  }
}

class _PresetStrip extends StatelessWidget {
  const _PresetStrip({
    required this.presets,
    required this.onApply,
    this.onSave,
  });

  final List<MaterialPreset> presets;
  final ValueChanged<MaterialPreset> onApply;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    if (presets.isEmpty && onSave == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.bookmarks_outlined,
              size: 14,
              color: scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 5),
            Text(
              'Saved presets',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontSize: 8.5,
                letterSpacing: 0.4,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const Spacer(),
            if (onSave != null)
              TextButton.icon(
                onPressed: onSave,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                ),
                icon: const Icon(Icons.bookmark_add_outlined, size: 15),
                label: const Text('Save current'),
              ),
          ],
        ),
        if (presets.isEmpty)
          Text(
            'No saved presets for this material yet.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 10,
              color: scheme.onSurfaceVariant,
            ),
          )
        else
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              for (final preset in presets)
                ActionChip(
                  avatar: const Icon(Icons.bookmark_outline_rounded, size: 14),
                  label: Text(preset.name),
                  onPressed: () => onApply(preset),
                ),
            ],
          ),
      ],
    );
  }
}

class _MoistureMini extends StatelessWidget {
  const _MoistureMini({required this.result});

  final MoistureCorrection result;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          _SummaryRow(
            label: 'Fine aggregate wet / SSD',
            value:
                '${n(result.fine.wetMass, decimals: 1)} / ${n(result.fine.ssdMass, decimals: 1)} kg',
          ),
          _SummaryRow(
            label: 'Coarse aggregate wet / SSD',
            value:
                '${n(result.coarse.wetMass, decimals: 1)} / ${n(result.coarse.ssdMass, decimals: 1)} kg',
          ),
          _SummaryRow(
            label: 'Water to add',
            value: '${n(result.addedWater, decimals: 1)} kg/m³',
            valueColor: scheme.primary,
          ),
          _SummaryRow(
            label: 'Total free water',
            value: '${n(result.totalWater, decimals: 1)} kg/m³',
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 11,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontFamily: 'IBMPlexMono',
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
                color: valueColor ?? scheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewResult extends StatelessWidget {
  const _ReviewResult({required this.result});

  final MixDesignResult result;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GradeBadge(grade: result.input.grade.label, large: true),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  result.mixRatioString,
                  style: TextStyle(
                    fontFamily: 'IBMPlexMono',
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
              StatusBadge(
                status: result.meetsDurability
                    ? CheckStatus.pass
                    : CheckStatus.fail,
                label: result.meetsDurability ? 'Pass' : 'Review',
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final narrow = constraints.maxWidth < 390;
              final donut = MixDonut(
                components: result.composition,
                size: narrow ? 132 : 150,
                strokeWidth: 18,
                centerValue: n(result.totalMass, decimals: 0),
                centerUnit: 'kg/m³',
                centerLabel: 'TOTAL MASS',
              );
              final legend = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CompositionLegend(
                    components: result.composition,
                    showValues: true,
                  ),
                  const SizedBox(height: 10),
                  CompositionBar(components: result.composition),
                ],
              );
              if (narrow) {
                return Column(
                  children: [
                    donut,
                    const SizedBox(height: 10),
                    legend,
                  ],
                );
              }
              return Row(
                children: [
                  donut,
                  const SizedBox(width: 16),
                  Expanded(child: legend),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final component in result.composition)
                QuantityCard(
                  label: component.label,
                  value: n(component.mass, decimals: 1),
                  unit: 'kg/m³',
                  kind: component.kind,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReviewChecks extends StatelessWidget {
  const _ReviewChecks({required this.result});

  final MixDesignResult result;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final pass = result.checks.where((c) => c.status == CheckStatus.pass).length;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CheckRing(passed: pass, total: result.checks.length),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'IS 456 checks',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${result.passedChecks} pass · ${result.warningChecks} review · ${result.failedChecks} fail',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 10.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < result.checks.length && i < 4; i++) ...[
            Row(
              children: [
                StatusBadge(status: result.checks[i].status),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    result.checks[i].title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
            if (i < 3 && i < result.checks.length - 1)
              const SizedBox(height: 6),
          ],
          if (result.checks.length > 4) ...[
            const SizedBox(height: 7),
            Text(
              'See all ${result.checks.length} checks on the result screen.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 10,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ValidationWarnings extends StatelessWidget {
  const _ValidationWarnings({required this.validation});

  final MixDesignValidation validation;

  @override
  Widget build(BuildContext context) {
    return InfoBanner(
      tone: BannerTone.info,
      title: 'Design notes',
      message: validation.warnings.map((w) => '• ${w.message}').join('\n'),
    );
  }
}
