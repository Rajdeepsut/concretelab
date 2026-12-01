import 'package:material_ui/material_ui.dart';

import '../../core/widgets/common.dart';
import '../../core/widgets/fields.dart';
import '../../data/material_preset.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/mix_design_input.dart';

Future<MaterialPreset?> showMaterialFormSheet(
  BuildContext context, {
  MaterialPreset? preset,
  MaterialCategory initialCategory = MaterialCategory.cement,
}) {
  return showModalBottomSheet<MaterialPreset>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => _MaterialFormSheet(
      preset: preset,
      initialCategory: initialCategory,
    ),
  );
}

class _MaterialFormSheet extends StatefulWidget {
  const _MaterialFormSheet({this.preset, required this.initialCategory});

  final MaterialPreset? preset;
  final MaterialCategory initialCategory;

  @override
  State<_MaterialFormSheet> createState() => _MaterialFormSheetState();
}

class _MaterialFormSheetState extends State<_MaterialFormSheet> {
  late MaterialCategory _category;
  late final TextEditingController _name;
  late final TextEditingController _strength;

  late CementType _cementType;
  late double _cementSg;

  late FineAggregateZone _faZone;
  late FineAggregateType _faType;
  late double _faSg;
  late double _faMoisture;
  late double _faAbsorption;

  late int _caSize;
  late CoarseAggregateShape _caShape;
  late double _caSg;
  late double _caMoisture;
  late double _caAbsorption;

  late AdmixtureType _admixtureType;
  late double _dosage;
  late double _waterReduction;
  late double _admixtureSg;

  String? _error;

  @override
  void initState() {
    super.initState();
    final preset = widget.preset;
    _category = preset?.category ?? widget.initialCategory;
    final data = preset?.data ?? const <String, dynamic>{};
    final base = const MixDesignInput();

    double d(String key, double fallback) =>
        (data[key] as num?)?.toDouble() ?? fallback;

    _name = TextEditingController(text: preset?.name ?? '');
    _cementType = CementType.fromName(data['cementType'] as String?);
    _cementSg = d('sg', base.cementSg);
    _strength = TextEditingController(
      text: (data['strengthMpa'] as num?)?.toString() ?? '',
    );

    _faZone = FineAggregateZone.fromName(data['zone'] as String?);
    _faType = FineAggregateType.fromName(data['type'] as String?);
    _faSg = d('sg', base.faSg);
    _faMoisture = d('moisture', base.faMoisturePercent);
    _faAbsorption = d('absorption', base.faAbsorptionPercent);

    _caSize = (data['size'] as num?)?.toInt() ?? base.caNominalSize;
    _caShape = CoarseAggregateShape.fromName(data['shape'] as String?);
    _caSg = d('sg', base.caSg);
    _caMoisture = d('moisture', base.caMoisturePercent);
    _caAbsorption = d('absorption', base.caAbsorptionPercent);

    _admixtureType = AdmixtureType.fromName(data['type'] as String?);
    _dosage = d('dosage', base.admixtureDosagePercent);
    _waterReduction = d('waterReduction', base.admixtureWaterReductionPercent);
    _admixtureSg = d('sg', base.admixtureSg);
  }

  @override
  void dispose() {
    _name.dispose();
    _strength.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Give this material a name.');
      return;
    }
    final input = switch (_category) {
      MaterialCategory.cement => const MixDesignInput().copyWith(
        cementType: _cementType,
        cementSg: _cementSg,
        cementStrengthMpa: double.tryParse(_strength.text.trim()),
      ),
      MaterialCategory.fineAggregate => const MixDesignInput().copyWith(
        faZone: _faZone,
        faType: _faType,
        faSg: _faSg,
        faMoisturePercent: _faMoisture,
        faAbsorptionPercent: _faAbsorption,
      ),
      MaterialCategory.coarseAggregate => const MixDesignInput().copyWith(
        caNominalSize: _caSize,
        caShape: _caShape,
        caSg: _caSg,
        caMoisturePercent: _caMoisture,
        caAbsorptionPercent: _caAbsorption,
      ),
      MaterialCategory.admixture => const MixDesignInput().copyWith(
        admixtureType: _admixtureType,
        admixtureDosagePercent: _dosage,
        admixtureWaterReductionPercent: _waterReduction,
        admixtureSg: _admixtureSg,
      ),
    };

    final preset = MaterialPreset.fromInput(
      category: _category,
      name: name,
      input: input,
      id: widget.preset?.id,
      createdAt: widget.preset?.createdAt,
    );
    Navigator.of(context).pop(preset);
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.preset != null;
    final scheme = Theme.of(context).colorScheme;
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
              eyebrow: editing ? 'Edit material' : 'New material',
              title: 'Material preset',
              subtitle:
                  'Save measured properties once and reuse them across mix designs.',
            ),
            const SizedBox(height: 18),
            if (!editing) ...[
              AppSegmented<MaterialCategory>(
                options: [
                  for (final category in MaterialCategory.values)
                    AppSegment(
                      value: category,
                      label: category.label,
                      icon: category.icon,
                    ),
                ],
                selected: _category,
                onChanged: (value) => setState(() => _category = value),
              ),
              const SizedBox(height: 14),
            ],
            AppTextField(
              label: 'Preset name',
              controller: _name,
              autofocus: !editing,
              textInputAction: TextInputAction.next,
              errorText: _error,
              hint: _category == MaterialCategory.cement
                  ? 'e.g. OPC 53 — UltraTech'
                  : 'e.g. M-sand, Zone II',
            ),
            const SizedBox(height: 14),
            ..._categoryFields(context),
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
                    icon: const Icon(Icons.bookmark_add_outlined),
                    label: Text(editing ? 'Save changes' : 'Save preset'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Presets are stored locally and can be applied inside the mix wizard.',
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

  List<Widget> _categoryFields(BuildContext context) {
    switch (_category) {
      case MaterialCategory.cement:
        return [
          AppSelectField<CementType>(
            label: 'Cement type',
            value: _cementType,
            items: [
              for (final type in CementType.values)
                DropdownMenuItem(value: type, child: Text(type.label)),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() {
                _cementType = value;
                _cementSg = value.defaultSg;
              });
            },
          ),
          const SizedBox(height: 12),
          AppFormRow(
            children: [
              AppNumberField(
                label: 'Specific gravity',
                value: _cementSg,
                decimals: 2,
                min: 2.5,
                max: 3.5,
                onChanged: (value) => setState(() => _cementSg = value),
              ),
              AppTextField(
                label: '28-day strength (optional)',
                controller: _strength,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                suffixText: 'N/mm²',
                helper: 'Leave blank to use the cement type default.',
              ),
            ],
          ),
        ];
      case MaterialCategory.fineAggregate:
        return [
          AppFormRow(
            children: [
              AppSelectField<FineAggregateZone>(
                label: 'Grading zone',
                value: _faZone,
                items: [
                  for (final zone in FineAggregateZone.values)
                    DropdownMenuItem(value: zone, child: Text(zone.label)),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _faZone = value);
                },
              ),
              AppSelectField<FineAggregateType>(
                label: 'Sand type',
                value: _faType,
                items: [
                  for (final type in FineAggregateType.values)
                    DropdownMenuItem(value: type, child: Text(type.label)),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _faType = value);
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          AppFormRow(
            children: [
              AppNumberField(
                label: 'Specific gravity',
                value: _faSg,
                decimals: 2,
                min: 1.8,
                max: 3.2,
                onChanged: (value) => setState(() => _faSg = value),
              ),
              AppNumberField(
                label: 'Moisture',
                value: _faMoisture,
                decimals: 2,
                unit: '%',
                onChanged: (value) => setState(() => _faMoisture = value),
              ),
              AppNumberField(
                label: 'Absorption',
                value: _faAbsorption,
                decimals: 2,
                unit: '%',
                onChanged: (value) => setState(() => _faAbsorption = value),
              ),
            ],
          ),
        ];
      case MaterialCategory.coarseAggregate:
        return [
          AppFormRow(
            children: [
              AppSelectField<int>(
                label: 'Nominal size',
                value: _caSize,
                items: const [
                  DropdownMenuItem(value: 10, child: Text('10 mm')),
                  DropdownMenuItem(value: 20, child: Text('20 mm')),
                  DropdownMenuItem(value: 40, child: Text('40 mm')),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _caSize = value);
                },
              ),
              AppSelectField<CoarseAggregateShape>(
                label: 'Shape',
                value: _caShape,
                items: [
                  for (final shape in CoarseAggregateShape.values)
                    DropdownMenuItem(value: shape, child: Text(shape.label)),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _caShape = value);
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          AppFormRow(
            children: [
              AppNumberField(
                label: 'Specific gravity',
                value: _caSg,
                decimals: 2,
                min: 1.8,
                max: 3.2,
                onChanged: (value) => setState(() => _caSg = value),
              ),
              AppNumberField(
                label: 'Moisture',
                value: _caMoisture,
                decimals: 2,
                unit: '%',
                onChanged: (value) => setState(() => _caMoisture = value),
              ),
              AppNumberField(
                label: 'Absorption',
                value: _caAbsorption,
                decimals: 2,
                unit: '%',
                onChanged: (value) => setState(() => _caAbsorption = value),
              ),
            ],
          ),
        ];
      case MaterialCategory.admixture:
        return [
          AppSelectField<AdmixtureType>(
            label: 'Admixture type',
            value: _admixtureType,
            items: [
              for (final type in AdmixtureType.values)
                DropdownMenuItem(value: type, child: Text(type.label)),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() {
                _admixtureType = value;
                if (value != AdmixtureType.none) {
                  _dosage = value.defaultDosagePercent;
                  _waterReduction = value.defaultWaterReductionPercent;
                  _admixtureSg = value.defaultSg;
                }
              });
            },
          ),
          if (_admixtureType != AdmixtureType.none) ...[
            const SizedBox(height: 12),
            AppFormRow(
              children: [
                AppNumberField(
                  label: 'Dosage',
                  value: _dosage,
                  decimals: 2,
                  unit: '%',
                  onChanged: (value) => setState(() => _dosage = value),
                ),
                AppNumberField(
                  label: 'Water reduction',
                  value: _waterReduction,
                  decimals: 1,
                  unit: '%',
                  onChanged: (value) =>
                      setState(() => _waterReduction = value),
                ),
                AppNumberField(
                  label: 'Specific gravity',
                  value: _admixtureSg,
                  decimals: 2,
                  onChanged: (value) => setState(() => _admixtureSg = value),
                ),
              ],
            ),
          ],
        ];
    }
  }
}
