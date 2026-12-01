import 'dart:convert';

import '../domain/models/enums.dart';
import '../domain/models/mix_design_input.dart';

class MaterialPreset {
  const MaterialPreset({
    this.id,
    required this.category,
    required this.name,
    required this.data,
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final MaterialCategory category;
  final String name;
  final Map<String, dynamic> data;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory MaterialPreset.fromInput({
    required MaterialCategory category,
    required String name,
    required MixDesignInput input,
    int? id,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    final now = DateTime.now();
    final data = switch (category) {
      MaterialCategory.cement => {
          'cementType': input.cementType.name,
          'sg': input.cementSg,
          'strengthMpa': input.cementStrengthMpa,
        },
      MaterialCategory.fineAggregate => {
          'zone': input.faZone.name,
          'type': input.faType.name,
          'sg': input.faSg,
          'moisture': input.faMoisturePercent,
          'absorption': input.faAbsorptionPercent,
        },
      MaterialCategory.coarseAggregate => {
          'size': input.caNominalSize,
          'shape': input.caShape.name,
          'sg': input.caSg,
          'moisture': input.caMoisturePercent,
          'absorption': input.caAbsorptionPercent,
        },
      MaterialCategory.admixture => {
          'type': input.admixtureType.name,
          'dosage': input.admixtureDosagePercent,
          'waterReduction': input.admixtureWaterReductionPercent,
          'sg': input.admixtureSg,
        },
    };
    return MaterialPreset(
      id: id,
      category: category,
      name: name,
      data: data,
      createdAt: createdAt ?? now,
      updatedAt: updatedAt ?? now,
    );
  }

  MixDesignInput applyTo(MixDesignInput input) {
    double d(String key, double fallback) =>
        (data[key] as num?)?.toDouble() ?? fallback;

    switch (category) {
      case MaterialCategory.cement:
        return input.copyWith(
          cementType: CementType.fromName(data['cementType'] as String?),
          cementSg: d('sg', input.cementSg),
          cementStrengthMpa: (data['strengthMpa'] as num?)?.toDouble(),
        );
      case MaterialCategory.fineAggregate:
        return input.copyWith(
          faZone: FineAggregateZone.fromName(data['zone'] as String?),
          faType: FineAggregateType.fromName(data['type'] as String?),
          faSg: d('sg', input.faSg),
          faMoisturePercent: d('moisture', input.faMoisturePercent),
          faAbsorptionPercent: d('absorption', input.faAbsorptionPercent),
        );
      case MaterialCategory.coarseAggregate:
        return input.copyWith(
          caNominalSize: (data['size'] as num?)?.toInt() ?? input.caNominalSize,
          caShape: CoarseAggregateShape.fromName(data['shape'] as String?),
          caSg: d('sg', input.caSg),
          caMoisturePercent: d('moisture', input.caMoisturePercent),
          caAbsorptionPercent: d('absorption', input.caAbsorptionPercent),
        );
      case MaterialCategory.admixture:
        return input.copyWith(
          admixtureType: AdmixtureType.fromName(data['type'] as String?),
          admixtureDosagePercent: d('dosage', input.admixtureDosagePercent),
          admixtureWaterReductionPercent:
              d('waterReduction', input.admixtureWaterReductionPercent),
          admixtureSg: d('sg', input.admixtureSg),
        );
    }
  }

  String get summary {
    switch (category) {
      case MaterialCategory.cement:
        final type = CementType.fromName(data['cementType'] as String?);
        final sg = (data['sg'] as num?)?.toDouble();
        final strength = (data['strengthMpa'] as num?)?.toDouble();
        return [
          type.label,
          if (sg != null) 'SG ${sg.toStringAsFixed(2)}',
          if (strength != null) '${strength.toStringAsFixed(0)} N/mm²',
        ].join(' · ');
      case MaterialCategory.fineAggregate:
        final zone = FineAggregateZone.fromName(data['zone'] as String?);
        final type = FineAggregateType.fromName(data['type'] as String?);
        final sg = (data['sg'] as num?)?.toDouble();
        return [
          type.label,
          zone.label,
          if (sg != null) 'SG ${sg.toStringAsFixed(2)}',
        ].join(' · ');
      case MaterialCategory.coarseAggregate:
        final shape = CoarseAggregateShape.fromName(data['shape'] as String?);
        final size = (data['size'] as num?)?.toInt();
        final sg = (data['sg'] as num?)?.toDouble();
        return [
          if (size != null) '$size mm',
          shape.label,
          if (sg != null) 'SG ${sg.toStringAsFixed(2)}',
        ].join(' · ');
      case MaterialCategory.admixture:
        final type = AdmixtureType.fromName(data['type'] as String?);
        final dosage = (data['dosage'] as num?)?.toDouble();
        return [
          type.label,
          if (dosage != null) '${dosage.toStringAsFixed(2)}% dose',
        ].join(' · ');
    }
  }

  MaterialPreset copyWith({
    int? id,
    MaterialCategory? category,
    String? name,
    Map<String, dynamic>? data,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return MaterialPreset(
      id: id ?? this.id,
      category: category ?? this.category,
      name: name ?? this.name,
      data: data ?? this.data,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'category': category.name,
        'name': name,
        'data_json': jsonEncode(data),
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
      };

  factory MaterialPreset.fromMap(Map<String, Object?> map) {
    Map<String, dynamic> data = {};
    try {
      final decoded = jsonDecode(map['data_json'] as String? ?? '{}');
      if (decoded is Map<String, dynamic>) data = decoded;
    } catch (_) {}
    return MaterialPreset(
      id: map['id'] as int?,
      category: MaterialCategory.fromName(map['category'] as String?),
      name: map['name'] as String? ?? 'Material',
      data: data,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        map['created_at'] as int? ?? 0,
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        map['updated_at'] as int? ?? 0,
      ),
    );
  }
}
