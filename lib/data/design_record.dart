import 'dart:convert';

import '../domain/mix_design_engine.dart';
import '../domain/models/mix_design_input.dart';
import '../domain/models/mix_design_result.dart';

class DesignRecord {
  const DesignRecord({
    this.id,
    required this.projectId,
    required this.title,
    required this.input,
    required this.result,
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final int projectId;
  final String title;
  final MixDesignInput input;
  final MixDesignResult result;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get gradeLabel => input.grade.label;
  String get exposureLabel => input.exposure.label;
  String get mixRatio => result.mixRatioString;
  double get wc => result.designWc;

  DesignRecord copyWith({
    int? id,
    int? projectId,
    String? title,
    MixDesignInput? input,
    MixDesignResult? result,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DesignRecord(
      id: id ?? this.id,
      projectId: projectId ?? this.projectId,
      title: title ?? this.title,
      input: input ?? this.input,
      result: result ?? this.result,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'project_id': projectId,
        'title': title,
        'grade': input.grade.name,
        'exposure': input.exposure.name,
        'target_strength': result.targetStrength,
        'wc_ratio': result.designWc,
        'cement_kg': result.cementContent,
        'input_json': MixDesignJson.encode(input),
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
      };

  factory DesignRecord.fromMap(Map<String, Object?> map) {
    final input = MixDesignJson.decode(map['input_json'] as String? ?? '{}');
    return DesignRecord(
      id: map['id'] as int?,
      projectId: map['project_id'] as int? ?? 0,
      title: map['title'] as String? ?? 'Mix design',
      input: input,
      result: MixDesignEngine.calculate(input),
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        map['created_at'] as int? ?? 0,
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        map['updated_at'] as int? ?? 0,
      ),
    );
  }

  String get statusLabel => result.meetsDurability
      ? 'IS 456 checks passed'
      : 'Review required';
}

class MixDesignJson {
  MixDesignJson._();

  static String encode(MixDesignInput input) => jsonEncode(input.toJson());

  static MixDesignInput decode(String source) {
    try {
      final decoded = jsonDecode(source);
      if (decoded is Map<String, dynamic>) {
        return MixDesignInput.fromJson(decoded);
      }
    } catch (_) {
      // Corrupt record: fall back to defaults rather than crashing history.
    }
    return const MixDesignInput();
  }
}
