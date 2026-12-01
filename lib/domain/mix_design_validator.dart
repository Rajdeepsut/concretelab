import 'models/enums.dart';
import 'models/mix_design_input.dart';

class ValidationIssue {
  const ValidationIssue({
    required this.field,
    required this.message,
    this.blocking = true,
  });

  final String field;
  final String message;
  final bool blocking;
}

class MixDesignValidation {
  const MixDesignValidation(this.issues);

  final List<ValidationIssue> issues;

  bool get isValid => !issues.any((i) => i.blocking);
  List<ValidationIssue> get blocking =>
      issues.where((i) => i.blocking).toList();
  List<ValidationIssue> get warnings =>
      issues.where((i) => !i.blocking).toList();

  String? firstFor(String field) {
    for (final issue in issues) {
      if (issue.field == field && issue.blocking) return issue.message;
    }
    return null;
  }
}

abstract final class MixDesignValidator {
  MixDesignValidator._();

  static MixDesignValidation validate(MixDesignInput input) {
    final issues = <ValidationIssue>[];

    void require(bool condition, String field, String message) {
      if (!condition) {
        issues.add(ValidationIssue(field: field, message: message));
      }
    }

    void warn(bool condition, String field, String message) {
      if (!condition) {
        issues.add(ValidationIssue(
          field: field,
          message: message,
          blocking: false,
        ));
      }
    }

    require(input.slumpMm >= 10 && input.slumpMm <= 250, 'slumpMm',
        'Slump should be between 10 and 250 mm.');
    require(input.batchVolume > 0 && input.batchVolume <= 10, 'batchVolume',
        'Batch volume should be between 0.001 and 10 m³.');
    require(input.pumpReductionPercent >= 0 && input.pumpReductionPercent <= 10,
        'pumpReductionPercent', 'Pumpability reduction must be 0–10%.');

    require(input.cementSg >= 2.5 && input.cementSg <= 3.5, 'cementSg',
        'Cement specific gravity should be 2.50–3.50.');
    if (input.cementStrengthMpa != null) {
      require(
        input.cementStrengthMpa! >= 20 && input.cementStrengthMpa! <= 80,
        'cementStrengthMpa',
        'Cement 28-day strength should be 20–80 N/mm².',
      );
    }
    require(input.maxCementContent >= 250 && input.maxCementContent <= 600,
        'maxCementContent', 'Maximum cement content should be 250–600 kg/m³.');

    require(input.faSg >= 1.8 && input.faSg <= 3.2, 'faSg',
        'Fine aggregate specific gravity should be 1.80–3.20.');
    require(input.faMoisturePercent >= 0 && input.faMoisturePercent <= 25,
        'faMoisturePercent', 'Fine aggregate moisture should be 0–25%.');
    require(
        input.faAbsorptionPercent >= 0 && input.faAbsorptionPercent <= 10,
        'faAbsorptionPercent',
        'Fine aggregate absorption should be 0–10%.');

    require(input.caSg >= 1.8 && input.caSg <= 3.2, 'caSg',
        'Coarse aggregate specific gravity should be 1.80–3.20.');
    require(input.caMoisturePercent >= 0 && input.caMoisturePercent <= 20,
        'caMoisturePercent', 'Coarse aggregate moisture should be 0–20%.');
    require(
        input.caAbsorptionPercent >= 0 && input.caAbsorptionPercent <= 10,
        'caAbsorptionPercent',
        'Coarse aggregate absorption should be 0–10%.');

    if (input.hasAdmixture) {
      require(
        input.admixtureDosagePercent >= 0 &&
            input.admixtureDosagePercent <= 5,
        'admixtureDosagePercent',
        'Admixture dosage should be 0–5% of cement mass.',
      );
      require(
        input.admixtureWaterReductionPercent >= 0 &&
            input.admixtureWaterReductionPercent <= 40,
        'admixtureWaterReductionPercent',
        'Water reduction should be 0–40%.',
      );
      require(input.admixtureSg >= 0.9 && input.admixtureSg <= 1.4,
          'admixtureSg', 'Admixture specific gravity should be 0.90–1.40.');
    }

    if (input.wcMode == WcMode.manual) {
      require(input.manualWc >= 0.20 && input.manualWc <= 0.80, 'manualWc',
          'Free w/c ratio should be between 0.20 and 0.80.');
    }

    final minGrade = input.exposure.minGradeFor(input.memberType);
    if (minGrade != null && input.grade.fck < minGrade.fck) {
      issues.add(ValidationIssue(
        field: 'grade',
        message:
            'IS 456 Table 5 requires at least ${minGrade.label} for '
            '${input.exposure.label.toLowerCase()} exposure.',
        blocking: false,
      ));
    }
    if (input.faZone == FineAggregateZone.zoneIV &&
        input.memberType == MemberType.reinforced) {
      issues.add(const ValidationIssue(
        field: 'faZone',
        message: 'Zone IV sand is not recommended for RCC without trial mixes.',
        blocking: false,
      ));
    }
    if (input.hasAdmixture && input.admixtureWaterReductionPercent > 30) {
      issues.add(const ValidationIssue(
        field: 'admixtureWaterReductionPercent',
        message: 'Water reduction above 30% needs trial-mix confirmation.',
        blocking: false,
      ));
    }
    if (input.slumpMm > 180) {
      issues.add(const ValidationIssue(
        field: 'slumpMm',
        message: 'Very high slump; confirm with a superplasticiser trial.',
        blocking: false,
      ));
    }

    // These warnings are computed to keep the validator consistent, even
    // though they are also reported by the engine.
    warn(
      input.faMoisturePercent >= input.faAbsorptionPercent,
      'faMoisturePercent',
      'Fine aggregate is drier than SSD; it will absorb water from the mix.',
    );
    warn(
      input.caMoisturePercent >= input.caAbsorptionPercent,
      'caMoisturePercent',
      'Coarse aggregate is drier than SSD; it will absorb water from the mix.',
    );

    return MixDesignValidation(issues);
  }
}
