import 'enums.dart';
import 'mix_design_input.dart';

class StepDetail {
  const StepDetail(this.label, this.value, {this.unit});

  final String label;
  final String value;
  final String? unit;
}

class CalcStep {
  const CalcStep({
    required this.number,
    required this.title,
    required this.reference,
    required this.narrative,
    this.formula,
    this.substitution,
    required this.resultLabel,
    required this.resultValue,
    this.resultUnit,
    this.details = const [],
  });

  final int number;
  final String title;
  final String reference;
  final String narrative;
  final String? formula;
  final String? substitution;
  final String resultLabel;
  final String resultValue;
  final String? resultUnit;
  final List<StepDetail> details;
}

class DesignCheck {
  const DesignCheck({
    required this.title,
    required this.reference,
    required this.requirement,
    required this.provided,
    required this.status,
    this.note,
  });

  final String title;
  final String reference;
  final String requirement;
  final String provided;
  final CheckStatus status;
  final String? note;
}

class AggregateCorrection {
  const AggregateCorrection({
    required this.label,
    required this.ssdMass,
    required this.moisturePercent,
    required this.absorptionPercent,
    required this.dryMass,
    required this.wetMass,
    required this.freeWater,
  });

  final String label;
  final double ssdMass;
  final double moisturePercent;
  final double absorptionPercent;
  final double dryMass;
  final double wetMass;

  /// Positive when the aggregate brings free water into the mix; negative
  /// when it absorbs water and the batch needs extra water.
  final double freeWater;

  double get freeMoisturePercent => moisturePercent - absorptionPercent;
}

class MoistureCorrection {
  const MoistureCorrection({
    required this.fine,
    required this.coarse,
    required this.designWater,
    required this.addedWater,
    required this.totalWater,
    required this.wetTotalMass,
    required this.applied,
  });

  final AggregateCorrection fine;
  final AggregateCorrection coarse;
  final double designWater;
  final double addedWater;
  final double totalWater;
  final double wetTotalMass;
  final bool applied;
}

enum MixComponentKind { cement, water, fine, coarse, admixture }

class MixComponent {
  const MixComponent({
    required this.kind,
    required this.label,
    required this.mass,
    required this.percent,
  });

  final MixComponentKind kind;
  final String label;
  final double mass;
  final double percent;
}

class MixDesignResult {
  const MixDesignResult({
    required this.input,
    required this.targetStrength,
    required this.sigmaUsed,
    required this.xFactor,
    required this.targetBasis,
    required this.fig1Wc,
    required this.fig1Curve,
    required this.durabilityMaxWc,
    required this.designWc,
    required this.wcBasis,
    required this.baseWater,
    required this.shapeWaterAdjustment,
    required this.waterAfterShape,
    required this.slumpAdjustmentPercent,
    required this.waterAfterSlump,
    required this.admixtureWaterReductionPercent,
    required this.waterContent,
    required this.cementContent,
    required this.minimumCement,
    required this.minimumCementApplied,
    required this.maximumCement,
    required this.admixtureContent,
    required this.airPercent,
    required this.cementVolume,
    required this.waterVolume,
    required this.admixtureVolume,
    required this.airVolume,
    required this.totalAggregateVolume,
    required this.caFractionBase,
    required this.caFractionWcAdjusted,
    required this.caFraction,
    required this.caVolume,
    required this.faVolume,
    required this.caMass,
    required this.faMass,
    required this.totalMass,
    required this.actualWc,
    required this.moisture,
    required this.steps,
    required this.checks,
    required this.warnings,
    required this.assumptions,
  });

  final MixDesignInput input;
  final double targetStrength;
  final double sigmaUsed;
  final double xFactor;
  final String targetBasis;
  final double fig1Wc;
  final int fig1Curve;
  final double durabilityMaxWc;
  final double designWc;
  final String wcBasis;

  final double baseWater;
  final double shapeWaterAdjustment;
  final double waterAfterShape;
  final double slumpAdjustmentPercent;
  final double waterAfterSlump;
  final double admixtureWaterReductionPercent;
  final double waterContent;

  final double cementContent;
  final double minimumCement;
  final bool minimumCementApplied;
  final double maximumCement;
  final double admixtureContent;

  final double airPercent;
  final double cementVolume;
  final double waterVolume;
  final double admixtureVolume;
  final double airVolume;
  final double totalAggregateVolume;
  final double caFractionBase;
  final double caFractionWcAdjusted;
  final double caFraction;
  final double caVolume;
  final double faVolume;
  final double caMass;
  final double faMass;
  final double totalMass;
  final double actualWc;

  final MoistureCorrection moisture;
  final List<CalcStep> steps;
  final List<DesignCheck> checks;
  final List<String> warnings;
  final List<String> assumptions;

  bool get meetsDurability => !checks.any((c) => c.status == CheckStatus.fail);

  int get passedChecks =>
      checks.where((c) => c.status == CheckStatus.pass).length;

  int get failedChecks =>
      checks.where((c) => c.status == CheckStatus.fail).length;

  int get warningChecks =>
      checks.where((c) => c.status == CheckStatus.warn).length;

  double get cementBagsPerM3 => cementContent / 50;

  String get mixRatioString {
    if (cementContent <= 0) return '—';
    final f = faMass / cementContent;
    final c = caMass / cementContent;
    return '1 : ${f.toStringAsFixed(2)} : ${c.toStringAsFixed(2)}';
  }

  List<MixComponent> get composition {
    final total = totalMass;
    if (total <= 0) return const [];
    return [
      MixComponent(
        kind: MixComponentKind.cement,
        label: 'Cement',
        mass: cementContent,
        percent: cementContent / total * 100,
      ),
      MixComponent(
        kind: MixComponentKind.water,
        label: 'Water',
        mass: waterContent,
        percent: waterContent / total * 100,
      ),
      MixComponent(
        kind: MixComponentKind.fine,
        label: 'Fine aggregate',
        mass: faMass,
        percent: faMass / total * 100,
      ),
      MixComponent(
        kind: MixComponentKind.coarse,
        label: 'Coarse aggregate',
        mass: caMass,
        percent: caMass / total * 100,
      ),
      if (admixtureContent > 0)
        MixComponent(
          kind: MixComponentKind.admixture,
          label: 'Admixture',
          mass: admixtureContent,
          percent: admixtureContent / total * 100,
        ),
    ];
  }

  double batchCement(double volume) => cementContent * volume;
  double batchWater(double volume) => waterContent * volume;
  double batchAdmixture(double volume) => admixtureContent * volume;
  double batchFine(double volume) => faMass * volume;
  double batchCoarse(double volume) => caMass * volume;

  double get perBagFactor => cementContent > 0 ? 50 / cementContent : 0;
}
