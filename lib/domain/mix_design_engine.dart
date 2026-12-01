import 'dart:math' as math;

import '../core/format.dart';
import 'models/enums.dart';
import 'models/is_tables.dart';
import 'models/mix_design_input.dart';
import 'models/mix_design_result.dart';

class MixDesignException implements Exception {
  MixDesignException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Deterministic IS 10262:2019 mix proportioning engine.
///
/// The engine follows the ordinary/standard grade procedure: target strength,
/// free w/c selection, water content, cementitious content, aggregate volume
/// by the absolute volume method, and moisture correction. It does not model
/// supplementary cementitious material replacement; the cement input is
/// treated as the full binder.
abstract final class MixDesignEngine {
  MixDesignEngine._();

  static MixDesignResult calculate(MixDesignInput input) {
    if (input.slumpMm < 10 || input.slumpMm > 250) {
      throw MixDesignException('Slump must be between 10 and 250 mm.');
    }
    if (input.caNominalSize != 10 &&
        input.caNominalSize != 20 &&
        input.caNominalSize != 40) {
      throw MixDesignException('Nominal aggregate size must be 10, 20 or 40 mm.');
    }
    if (input.cementSg <= 0 ||
        input.faSg <= 0 ||
        input.caSg <= 0 ||
        input.admixtureSg <= 0) {
      throw MixDesignException('Specific gravities must be greater than zero.');
    }
    if (input.wcMode == WcMode.manual &&
        (input.manualWc < 0.20 || input.manualWc > 0.80)) {
      throw MixDesignException('Manual w/c ratio must be between 0.20 and 0.80.');
    }

    final grade = input.grade;
    final fck = grade.fck;
    final sigma = grade.assumedSigma +
        (input.siteControl == SiteControl.fair ? 1.0 : 0.0);
    final xFactor = grade.xFactor;
    final marginSigma = 1.65 * sigma;
    final marginX = xFactor;
    final target = math.max(fck + marginSigma, fck + marginX);
    final targetBasis = marginSigma >= marginX ? '1.65 S' : 'X (Table 1)';

    // ---------------------------------------------------------------------
    // Free w/c ratio
    // ---------------------------------------------------------------------
    final fig1Curve = Is10262.curveForCement(
      input.cementType,
      cementStrengthMpa: input.cementStrengthMpa,
    );
    final fig1Wc = Is10262.estimateWc(curve: fig1Curve, strength: target);
    final durabilityMaxWc = input.exposure.maxWcFor(input.memberType);
    final autoWc = math.min(fig1Wc, durabilityMaxWc);
    final designWc = input.wcMode == WcMode.auto ? autoWc : input.manualWc;

    final String wcBasis;
    if (input.wcMode == WcMode.manual) {
      wcBasis = 'Manual input';
    } else if (fig1Wc <= durabilityMaxWc + 1e-9) {
      wcBasis = 'Fig. 1 (IS 10262:2019)';
    } else {
      wcBasis = 'IS 456 durability limit';
    }

    // ---------------------------------------------------------------------
    // Water content
    // ---------------------------------------------------------------------
    final baseWater = Is10262.waterContentFor(input.caNominalSize);
    final shapeAdjustment = input.caShape.waterAdjustmentKg;
    final waterAfterShape = math.max(60.0, baseWater + shapeAdjustment);
    final slumpAdjustmentPercent = (input.slumpMm - 50) / 25 * 3.0;
    final waterAfterSlump =
        waterAfterShape * (1 + slumpAdjustmentPercent / 100);
    final admixtureWaterReductionPercent = input.hasAdmixture
        ? input.admixtureWaterReductionPercent.clamp(0, 40).toDouble()
        : 0.0;
    final waterContent =
        waterAfterSlump * (1 - admixtureWaterReductionPercent / 100);

    // ---------------------------------------------------------------------
    // Cement and admixture
    // ---------------------------------------------------------------------
    final rawCement = waterContent / designWc;
    final baseMinimumCement =
        Is456.minimumCement(input.exposure, input.memberType);
    final minimumCement = math.max(
      0.0,
      baseMinimumCement +
          Is10262.minimumCementAdjustment(input.caNominalSize),
    );
    final minimumCementApplied = rawCement < minimumCement;
    final cementContent =
        minimumCementApplied ? minimumCement : rawCement;
    final actualWc = waterContent / cementContent;
    final maximumCement = input.maxCementContent;

    final admixtureContent = input.hasAdmixture
        ? cementContent *
            input.admixtureDosagePercent.clamp(0, 5).toDouble() /
            100
        : 0.0;

    // ---------------------------------------------------------------------
    // Absolute volumes
    // ---------------------------------------------------------------------
    final airPercent = Is10262.airContentFor(input.caNominalSize);
    final cementVolume = cementContent / (input.cementSg * 1000);
    final waterVolume = waterContent / 1000;
    final admixtureVolume =
        admixtureContent / (input.admixtureSg * 1000);
    final airVolume = airPercent / 100;
    final totalAggregateVolume =
        1 - cementVolume - waterVolume - admixtureVolume - airVolume;

    if (totalAggregateVolume <= 0.02) {
      throw MixDesignException(
        'The computed aggregate volume is not positive. Reduce water/cement '
        'content or check the specific gravities.',
      );
    }

    final caFractionBase = Is10262.coarseAggregateFraction(
      nominalSize: input.caNominalSize,
      zone: input.faZone,
    );
    final wcDelta = (0.5 - designWc) / 0.05 * 0.01;
    final wcAdjustment = wcDelta.clamp(-0.05, 0.05).toDouble();
    final caFractionWcAdjusted =
        (caFractionBase + wcAdjustment).clamp(0.30, 0.85).toDouble();
    final pumpReduction = input.effectivePumpReduction / 100;
    final caFraction = (caFractionWcAdjusted * (1 - pumpReduction))
        .clamp(0.30, 0.85)
        .toDouble();

    final caVolume = totalAggregateVolume * caFraction;
    final faVolume = totalAggregateVolume - caVolume;
    final caMass = caVolume * input.caSg * 1000;
    final faMass = faVolume * input.faSg * 1000;
    final totalMass = cementContent +
        waterContent +
        admixtureContent +
        caMass +
        faMass;

    // ---------------------------------------------------------------------
    // Moisture correction
    // ---------------------------------------------------------------------
    final correction = _moistureCorrection(
      input: input,
      faSsd: faMass,
      caSsd: caMass,
      designWater: waterContent,
      cementContent: cementContent,
      admixtureContent: admixtureContent,
    );

    final actualWater = correction.totalWater;
    final batchedWc = actualWater / cementContent;

    // ---------------------------------------------------------------------
    // Steps
    // ---------------------------------------------------------------------
    final steps = _buildSteps(
      input: input,
      fck: fck,
      sigma: sigma,
      xFactor: xFactor,
      marginSigma: marginSigma,
      marginX: marginX,
      target: target,
      targetBasis: targetBasis,
      fig1Curve: fig1Curve,
      fig1Wc: fig1Wc,
      durabilityMaxWc: durabilityMaxWc,
      designWc: designWc,
      wcBasis: wcBasis,
      baseWater: baseWater,
      shapeAdjustment: shapeAdjustment,
      waterAfterShape: waterAfterShape,
      slumpAdjustmentPercent: slumpAdjustmentPercent,
      waterAfterSlump: waterAfterSlump,
      admixtureWaterReductionPercent: admixtureWaterReductionPercent,
      waterContent: waterContent,
      rawCement: rawCement,
      baseMinimumCement: baseMinimumCement,
      minimumCement: minimumCement,
      minimumCementApplied: minimumCementApplied,
      cementContent: cementContent,
      actualWc: actualWc,
      admixtureContent: admixtureContent,
      airPercent: airPercent,
      cementVolume: cementVolume,
      waterVolume: waterVolume,
      admixtureVolume: admixtureVolume,
      airVolume: airVolume,
      totalAggregateVolume: totalAggregateVolume,
      caFractionBase: caFractionBase,
      wcAdjustment: wcAdjustment,
      caFractionWcAdjusted: caFractionWcAdjusted,
      caFraction: caFraction,
      caVolume: caVolume,
      faVolume: faVolume,
      caMass: caMass,
      faMass: faMass,
      totalMass: totalMass,
      correction: correction,
      batchedWc: batchedWc,
    );

    final warnings = _buildWarnings(
      input: input,
      fig1Wc: fig1Wc,
      designWc: designWc,
      durabilityMaxWc: durabilityMaxWc,
      cementContent: cementContent,
      maximumCement: maximumCement,
      minimumCementApplied: minimumCementApplied,
      totalAggregateVolume: totalAggregateVolume,
      totalMass: totalMass,
      correction: correction,
    );

    final checks = _buildChecks(
      input: input,
      designWc: designWc,
      durabilityMaxWc: durabilityMaxWc,
      cementContent: cementContent,
      minimumCement: minimumCement,
      maximumCement: maximumCement,
      totalMass: totalMass,
      correction: correction,
    );

    return MixDesignResult(
      input: input,
      targetStrength: target,
      sigmaUsed: sigma,
      xFactor: xFactor,
      targetBasis: targetBasis,
      fig1Wc: fig1Wc,
      fig1Curve: fig1Curve,
      durabilityMaxWc: durabilityMaxWc,
      designWc: designWc,
      wcBasis: wcBasis,
      baseWater: baseWater,
      shapeWaterAdjustment: shapeAdjustment,
      waterAfterShape: waterAfterShape,
      slumpAdjustmentPercent: slumpAdjustmentPercent,
      waterAfterSlump: waterAfterSlump,
      admixtureWaterReductionPercent: admixtureWaterReductionPercent,
      waterContent: waterContent,
      cementContent: cementContent,
      minimumCement: minimumCement,
      minimumCementApplied: minimumCementApplied,
      maximumCement: maximumCement,
      admixtureContent: admixtureContent,
      airPercent: airPercent,
      cementVolume: cementVolume,
      waterVolume: waterVolume,
      admixtureVolume: admixtureVolume,
      airVolume: airVolume,
      totalAggregateVolume: totalAggregateVolume,
      caFractionBase: caFractionBase,
      caFractionWcAdjusted: caFractionWcAdjusted,
      caFraction: caFraction,
      caVolume: caVolume,
      faVolume: faVolume,
      caMass: caMass,
      faMass: faMass,
      totalMass: totalMass,
      actualWc: batchedWc,
      moisture: correction,
      steps: steps,
      checks: checks,
      warnings: warnings,
      assumptions: _assumptions(input),
    );
  }

  static MoistureCorrection _moistureCorrection({
    required MixDesignInput input,
    required double faSsd,
    required double caSsd,
    required double designWater,
    required double cementContent,
    required double admixtureContent,
  }) {
    final applied = input.applyMoistureCorrection;
    final fine = _aggregateCorrection(
      label: 'Fine aggregate',
      ssdMass: faSsd,
      moisturePercent: input.faMoisturePercent,
      absorptionPercent: input.faAbsorptionPercent,
      applied: applied,
    );
    final coarse = _aggregateCorrection(
      label: 'Coarse aggregate',
      ssdMass: caSsd,
      moisturePercent: input.caMoisturePercent,
      absorptionPercent: input.caAbsorptionPercent,
      applied: applied,
    );

    final freeWater = fine.freeWater + coarse.freeWater;
    final rawAdded = designWater - freeWater;
    final added = applied ? math.max(0.0, rawAdded) : designWater;
    final totalWater = applied ? added + freeWater : designWater;
    final wetTotalMass = cementContent +
        admixtureContent +
        (applied
            ? fine.wetMass + coarse.wetMass + added
            : faSsd + caSsd + designWater);

    return MoistureCorrection(
      fine: fine,
      coarse: coarse,
      designWater: designWater,
      addedWater: added,
      totalWater: totalWater,
      wetTotalMass: wetTotalMass,
      applied: applied,
    );
  }

  static AggregateCorrection _aggregateCorrection({
    required String label,
    required double ssdMass,
    required double moisturePercent,
    required double absorptionPercent,
    required bool applied,
  }) {
    final dryMass = ssdMass / (1 + absorptionPercent / 100);
    final wetMass = applied
        ? dryMass * (1 + moisturePercent / 100)
        : ssdMass;
    final freeWater = applied ? wetMass - ssdMass : 0.0;
    return AggregateCorrection(
      label: label,
      ssdMass: ssdMass,
      moisturePercent: moisturePercent,
      absorptionPercent: absorptionPercent,
      dryMass: dryMass,
      wetMass: wetMass,
      freeWater: freeWater,
    );
  }

  static List<CalcStep> _buildSteps({
    required MixDesignInput input,
    required double fck,
    required double sigma,
    required double xFactor,
    required double marginSigma,
    required double marginX,
    required double target,
    required String targetBasis,
    required int fig1Curve,
    required double fig1Wc,
    required double durabilityMaxWc,
    required double designWc,
    required String wcBasis,
    required double baseWater,
    required double shapeAdjustment,
    required double waterAfterShape,
    required double slumpAdjustmentPercent,
    required double waterAfterSlump,
    required double admixtureWaterReductionPercent,
    required double waterContent,
    required double rawCement,
    required double baseMinimumCement,
    required double minimumCement,
    required bool minimumCementApplied,
    required double cementContent,
    required double actualWc,
    required double admixtureContent,
    required double airPercent,
    required double cementVolume,
    required double waterVolume,
    required double admixtureVolume,
    required double airVolume,
    required double totalAggregateVolume,
    required double caFractionBase,
    required double wcAdjustment,
    required double caFractionWcAdjusted,
    required double caFraction,
    required double caVolume,
    required double faVolume,
    required double caMass,
    required double faMass,
    required double totalMass,
    required MoistureCorrection correction,
    required double batchedWc,
  }) {
    final steps = <CalcStep>[];

    steps.add(CalcStep(
      number: 1,
      title: 'Target mean strength',
      reference: 'IS 10262:2019 · Cl. 4.2, Table 1',
      narrative:
          'The mix is proportioned for a target mean strength so that only a '
          'small proportion of results is expected to fall below the '
          'characteristic strength. IS 10262 requires the higher of '
          'fck + 1.65S and fck + X.',
      formula: "f′ck = max(fck + 1.65 S, fck + X)",
      substitution:
          'max(${n(fck, decimals: 1)} + 1.65 × ${n(sigma, decimals: 1)}, '
          '${n(fck, decimals: 1)} + ${n(xFactor, decimals: 1)})',
      resultLabel: 'Target mean strength',
      resultValue: n(target, decimals: 2),
      resultUnit: 'N/mm²',
      details: [
        StepDetail('Characteristic strength, fck', n(fck, decimals: 1), unit: 'N/mm²'),
        StepDetail('Standard deviation, S', n(sigma, decimals: 2), unit: 'N/mm²'),
        StepDetail('Grade factor, X', n(xFactor, decimals: 1), unit: 'N/mm²'),
        StepDetail('fck + 1.65 S', n(fck + marginSigma, decimals: 2), unit: 'N/mm²'),
        StepDetail('fck + X', n(fck + marginX, decimals: 2), unit: 'N/mm²'),
        StepDetail('Governing margin', targetBasis),
      ],
    ));

    final manual = input.wcMode == WcMode.manual;
    steps.add(CalcStep(
      number: 2,
      title: 'Free water–cement ratio',
      reference: 'IS 10262:2019 · Cl. 5.1, Fig. 1; IS 456:2000 · Table 5',
      narrative: manual
          ? 'The entered free w/c ratio is used for proportioning and is '
              'checked against the maximum permitted by IS 456 for the '
              'selected exposure. A value above the durability limit is '
              'reported as a failed check.'
          : 'Fig. 1 gives a preliminary free w/c ratio for the target strength '
              'and cement curve. It is compared with the maximum free w/c '
              'permitted by IS 456 for the selected exposure; the lower of the '
              'two is adopted.',
      formula: manual
          ? 'w/c adopted = w/c entered'
          : 'w/c = min(w/c from Fig. 1, w/c durability limit)',
      substitution: manual
          ? n(input.manualWc, decimals: 3)
          : 'min(${n(fig1Wc, decimals: 3)}, ${n(durabilityMaxWc, decimals: 2)})',
      resultLabel: 'Adopted free w/c',
      resultValue: n(designWc, decimals: 3),
      resultUnit: 'by mass',
      details: [
        StepDetail('Fig. 1 curve', Is10262.fig1CurveLabel(fig1Curve)),
        StepDetail('Fig. 1 w/c estimate', n(fig1Wc, decimals: 3)),
        StepDetail('IS 456 maximum w/c', n(durabilityMaxWc, decimals: 2)),
        StepDetail('Adopted basis', wcBasis),
      ],
    ));

    steps.add(CalcStep(
      number: 3,
      title: 'Water content',
      reference: 'IS 10262:2019 · Cl. 5.3, Table 4',
      narrative:
          'Table 4 gives the water content for a 50 mm slump with angular '
          'coarse aggregate. The value is adjusted for aggregate shape and the '
          'required slump, then reduced by the declared efficiency of the '
          'chemical admixture.',
      formula:
          'W = [W_table + Δshape] × [1 + 0.03(slump − 50)/25] × [1 − WR/100]',
      substitution:
          '[${n(baseWater, decimals: 0)} + (${n(shapeAdjustment, decimals: 0)})] '
          '× [1 + 0.03(${input.slumpMm} − 50)/25] '
          '× [1 − ${n(admixtureWaterReductionPercent, decimals: 1)}/100]',
      resultLabel: 'Free water content',
      resultValue: n(waterContent, decimals: 1),
      resultUnit: 'kg/m³',
      details: [
        StepDetail('Table 4 base water', n(baseWater, decimals: 0), unit: 'kg/m³'),
        StepDetail('Aggregate shape adjustment', n(shapeAdjustment, decimals: 0), unit: 'kg/m³'),
        StepDetail('After shape adjustment', n(waterAfterShape, decimals: 1), unit: 'kg/m³'),
        StepDetail('Slump adjustment', n(slumpAdjustmentPercent, decimals: 1), unit: '%'),
        StepDetail('After slump adjustment', n(waterAfterSlump, decimals: 1), unit: 'kg/m³'),
        StepDetail('Admixture water reduction', n(admixtureWaterReductionPercent, decimals: 1), unit: '%'),
      ],
    ));

    steps.add(CalcStep(
      number: 4,
      title: 'Cement content',
      reference:
          'IS 10262:2019 · Cl. 5.4; IS 456:2000 · Table 5, Table 6, Cl. 8.2.4.2',
      narrative:
          'Cement content is the free water divided by the adopted w/c ratio. '
          'It is then raised to the durability minimum if necessary. The '
          'minimum cement content is adjusted for the nominal aggregate size '
          'using IS 456 Table 6.',
      formula: 'C = W / (w/c), subject to C_min ≤ C ≤ C_max',
      substitution:
          '${n(waterContent, decimals: 1)} / ${n(designWc, decimals: 3)} '
          '= ${n(rawCement, decimals: 1)} kg/m³',
      resultLabel: 'Cement content',
      resultValue: n(cementContent, decimals: 1),
      resultUnit: 'kg/m³',
      details: [
        StepDetail('Calculated cement', n(rawCement, decimals: 1), unit: 'kg/m³'),
        StepDetail('IS 456 Table 5 minimum', n(baseMinimumCement, decimals: 0), unit: 'kg/m³'),
        StepDetail('Table 6 aggregate adjustment', n(Is10262.minimumCementAdjustment(input.caNominalSize), decimals: 0), unit: 'kg/m³'),
        StepDetail('Adjusted minimum', n(minimumCement, decimals: 0), unit: 'kg/m³'),
        StepDetail('Maximum permitted', n(input.maxCementContent, decimals: 0), unit: 'kg/m³'),
        StepDetail('Actual free w/c', n(actualWc, decimals: 3)),
        StepDetail('Minimum applied', minimumCementApplied ? 'Yes' : 'No'),
      ],
    ));

    steps.add(CalcStep(
      number: 5,
      title: 'Chemical admixture',
      reference: 'IS 10262:2019 · Cl. 5.3; IS 9103:1999',
      narrative: input.hasAdmixture
          ? 'The admixture is dosed by mass of cement. The declared water '
              'reduction is already reflected in the water content above. '
              'Confirm the saturation dose and solids content with the '
              'supplier and trial mixes.'
          : 'No chemical admixture is used in this mix.',
      formula: input.hasAdmixture ? 'A = C × d / 100' : null,
      substitution: input.hasAdmixture
          ? '${n(cementContent, decimals: 1)} × '
              '${n(input.admixtureDosagePercent, decimals: 2)} / 100'
          : null,
      resultLabel: 'Admixture content',
      resultValue: n(admixtureContent, decimals: 2),
      resultUnit: 'kg/m³',
      details: [
        StepDetail('Type', input.admixtureType.label),
        StepDetail('Dosage', input.hasAdmixture ? n(input.admixtureDosagePercent, decimals: 2) : '0', unit: '% of cement'),
        StepDetail('Specific gravity', n(input.admixtureSg, decimals: 2)),
        StepDetail('Volume', n(admixtureVolume, decimals: 4), unit: 'm³'),
      ],
    ));

    steps.add(CalcStep(
      number: 6,
      title: 'Entrapped air',
      reference: 'IS 10262:2019 · Cl. 5.2, Table 3',
      narrative:
          'Normal, non-air-entrained concrete contains entrapped air. Its '
          'volume is taken from Table 3 for the nominal maximum aggregate '
          'size and deducted from the unit volume.',
      formula: 'V_air = air % / 100',
      substitution: '${n(airPercent, decimals: 1)} / 100',
      resultLabel: 'Entrapped air',
      resultValue: n(airPercent, decimals: 1),
      resultUnit: '% of volume',
      details: [
        StepDetail('Air volume', n(airVolume, decimals: 4), unit: 'm³/m³'),
      ],
    ));

    steps.add(CalcStep(
      number: 7,
      title: 'Absolute volume of total aggregate',
      reference: 'IS 10262:2019 · Cl. 5.7',
      narrative:
          'The absolute volumes of cement, water, admixture and entrapped air '
          'are subtracted from one cubic metre. The remainder is the volume '
          'available for fine and coarse aggregate.',
      formula:
          'V_agg = 1 − [C/(Gc·1000) + W/1000 + A/(Ga·1000) + V_air]',
      substitution:
          '1 − [${n(cementVolume, decimals: 4)} + ${n(waterVolume, decimals: 4)} '
          '+ ${n(admixtureVolume, decimals: 4)} + ${n(airVolume, decimals: 4)}]',
      resultLabel: 'Total aggregate volume',
      resultValue: n(totalAggregateVolume, decimals: 4),
      resultUnit: 'm³/m³',
      details: [
        StepDetail('Cement volume', n(cementVolume, decimals: 4), unit: 'm³'),
        StepDetail('Water volume', n(waterVolume, decimals: 4), unit: 'm³'),
        StepDetail('Admixture volume', n(admixtureVolume, decimals: 4), unit: 'm³'),
        StepDetail('Air volume', n(airVolume, decimals: 4), unit: 'm³'),
      ],
    ));

    steps.add(CalcStep(
      number: 8,
      title: 'Coarse aggregate proportion',
      reference: 'IS 10262:2019 · Cl. 5.5, Table 5',
      narrative:
          'Table 5 gives the volume of coarse aggregate per unit volume of '
          'total aggregate at w/c = 0.50. The proportion is increased by 0.01 '
          'for every 0.05 decrease in w/c and decreased for every increase. '
          'For pumped concrete, the coarse aggregate volume may be reduced by '
          'up to 10%.',
      formula:
          'p_ca = p_table + 0.01(0.50 − w/c)/0.05, then reduce for pumping',
      substitution:
          '${n(caFractionBase, decimals: 3)} + '
          '${n(wcAdjustment, decimals: 4)} = '
          '${n(caFractionWcAdjusted, decimals: 3)}; '
          'pump reduction ${n(input.effectivePumpReduction, decimals: 1)}%',
      resultLabel: 'Coarse aggregate fraction',
      resultValue: n(caFraction, decimals: 3),
      resultUnit: 'of total aggregate volume',
      details: [
        StepDetail('Table 5 base fraction', n(caFractionBase, decimals: 3)),
        StepDetail('w/c adjustment', n(wcAdjustment, decimals: 4)),
        StepDetail('After w/c adjustment', n(caFractionWcAdjusted, decimals: 3)),
        StepDetail('Pumpability reduction', n(input.effectivePumpReduction, decimals: 1), unit: '%'),
        StepDetail('Fine aggregate fraction', n(1 - caFraction, decimals: 3)),
      ],
    ));

    steps.add(CalcStep(
      number: 9,
      title: 'Fine and coarse aggregate quantities',
      reference: 'IS 10262:2019 · Cl. 5.7',
      narrative:
          'The total aggregate volume is split by the coarse aggregate '
          'fraction. Each volume is converted to mass using the saturated '
          'surface dry specific gravity of the aggregate.',
      formula: 'V_ca = p_ca × V_agg;  M = V × G × 1000',
      substitution:
          'V_ca = ${n(caFraction, decimals: 3)} × '
          '${n(totalAggregateVolume, decimals: 4)} = '
          '${n(caVolume, decimals: 4)} m³',
      resultLabel: 'Coarse aggregate',
      resultValue: n(caMass, decimals: 1),
      resultUnit: 'kg/m³',
      details: [
        StepDetail('Coarse aggregate volume', n(caVolume, decimals: 4), unit: 'm³'),
        StepDetail('Coarse aggregate mass', n(caMass, decimals: 1), unit: 'kg/m³'),
        StepDetail('Fine aggregate volume', n(faVolume, decimals: 4), unit: 'm³'),
        StepDetail('Fine aggregate mass', n(faMass, decimals: 1), unit: 'kg/m³'),
      ],
    ));

    steps.add(CalcStep(
      number: 10,
      title: 'SSD mix proportions',
      reference: 'IS 10262:2019 · Cl. 5.8, 5.8.1',
      narrative:
          'The saturated surface dry mix proportions are summarised below. '
          'The cement : fine aggregate : coarse aggregate ratio is by mass '
          'with cement taken as 1.',
      formula: 'Cement : FA : CA = 1 : (FA/C) : (CA/C)',
      substitution:
          '1 : ${n(faMass / cementContent, decimals: 2)} : '
          '${n(caMass / cementContent, decimals: 2)}',
      resultLabel: 'Mix ratio',
      resultValue:
          '1 : ${n(faMass / cementContent, decimals: 2)} : ${n(caMass / cementContent, decimals: 2)}',
      resultUnit: 'by mass',
      details: [
        StepDetail('Cement', n(cementContent, decimals: 1), unit: 'kg/m³'),
        StepDetail('Free water', n(waterContent, decimals: 1), unit: 'kg/m³'),
        StepDetail('Admixture', n(admixtureContent, decimals: 2), unit: 'kg/m³'),
        StepDetail('Fine aggregate (SSD)', n(faMass, decimals: 1), unit: 'kg/m³'),
        StepDetail('Coarse aggregate (SSD)', n(caMass, decimals: 1), unit: 'kg/m³'),
        StepDetail('Total mass', n(totalMass, decimals: 0), unit: 'kg/m³'),
        StepDetail('Cement bags', n(cementContent / 50, decimals: 2), unit: 'per m³'),
      ],
    ));

    steps.add(CalcStep(
      number: 11,
      title: 'Moisture and absorption correction',
      reference: 'IS 10262:2019 · Cl. 5.8; IS 2386 (Part 3)',
      narrative: correction.applied
          ? 'The SSD design masses are converted to as-received wet masses. '
              'Free water in the aggregates is deducted from the design water '
              'so that the free w/c ratio is preserved at batching.'
          : 'Moisture correction is disabled. The aggregates must be batched '
              'in a saturated surface dry condition, or the correction must be '
              'applied separately at the batching plant.',
      formula: correction.applied
          ? 'M_wet = M_SSD (1 + m)/(1 + a);  W_added = W_design − SUM(M_wet − M_SSD)'
          : null,
      substitution: correction.applied
          ? 'FA: ${n(correction.fine.ssdMass, decimals: 1)} × '
              '(1 + ${n(correction.fine.moisturePercent, decimals: 2)}/100) / '
              '(1 + ${n(correction.fine.absorptionPercent, decimals: 2)}/100) '
              '= ${n(correction.fine.wetMass, decimals: 1)} kg'
          : null,
      resultLabel: 'Water to add at batching',
      resultValue: n(correction.addedWater, decimals: 1),
      resultUnit: 'kg/m³',
      details: [
        StepDetail('Fine aggregate wet mass', n(correction.fine.wetMass, decimals: 1), unit: 'kg/m³'),
        StepDetail('Coarse aggregate wet mass', n(correction.coarse.wetMass, decimals: 1), unit: 'kg/m³'),
        StepDetail('Free water in fine aggregate', n(correction.fine.freeWater, decimals: 2), unit: 'kg/m³'),
        StepDetail('Free water in coarse aggregate', n(correction.coarse.freeWater, decimals: 2), unit: 'kg/m³'),
        StepDetail('Design free water', n(correction.designWater, decimals: 1), unit: 'kg/m³'),
        StepDetail('Total free water after correction', n(correction.totalWater, decimals: 1), unit: 'kg/m³'),
        StepDetail('Batched w/c', n(batchedWc, decimals: 3)),
      ],
    ));

    final batch = input.batchVolume;
    steps.add(CalcStep(
      number: 12,
      title: 'Trial batch quantities',
      reference: 'IS 10262:2019 · Cl. 5.8',
      narrative:
          'Quantities are scaled to a trial batch of ${n(batch, decimals: 3)} m³. '
          'Cast trial mixes 1–4, vary the free w/c by about ±10% for trials 3 '
          'and 4, and confirm workability and 28-day strength before adopting '
          'the mix.',
      formula: 'Quantity per batch = quantity per m³ × batch volume',
      substitution:
          '${n(cementContent, decimals: 1)} × ${n(batch, decimals: 3)}',
      resultLabel: 'Cement for trial batch',
      resultValue: n(cementContent * batch, decimals: 2),
      resultUnit: 'kg',
      details: [
        StepDetail('Cement', n(cementContent * batch, decimals: 2), unit: 'kg'),
        StepDetail('Water to add', n(correction.addedWater * batch, decimals: 2), unit: 'kg'),
        StepDetail('Admixture', n(admixtureContent * batch, decimals: 2), unit: 'kg'),
        StepDetail('Fine aggregate (wet)', n(correction.fine.wetMass * batch, decimals: 2), unit: 'kg'),
        StepDetail('Coarse aggregate (wet)', n(correction.coarse.wetMass * batch, decimals: 2), unit: 'kg'),
        StepDetail('Approximate batch mass', n(totalMass * batch, decimals: 1), unit: 'kg'),
      ],
    ));

    return steps;
  }

  static List<DesignCheck> _buildChecks({
    required MixDesignInput input,
    required double designWc,
    required double durabilityMaxWc,
    required double cementContent,
    required double minimumCement,
    required double maximumCement,
    required double totalMass,
    required MoistureCorrection correction,
  }) {
    final checks = <DesignCheck>[];
    final minGrade = input.exposure.minGradeFor(input.memberType);

    if (minGrade == null) {
      checks.add(DesignCheck(
        title: 'Minimum grade for exposure',
        reference: 'IS 456:2000 · Table 5',
        requirement: 'No minimum grade specified for plain concrete in mild exposure',
        provided: input.grade.label,
        status: CheckStatus.info,
        note: 'Durability is still governed by the minimum cement content and '
            'maximum free w/c ratio.',
      ));
    } else {
      checks.add(DesignCheck(
        title: 'Minimum grade for exposure',
        reference: 'IS 456:2000 · Table 5',
        requirement: '≥ ${minGrade.label} for ${input.exposure.label.toLowerCase()} exposure',
        provided: input.grade.label,
        status: input.grade.fck + 1e-9 >= minGrade.fck
            ? CheckStatus.pass
            : CheckStatus.fail,
        note: input.grade.fck + 1e-9 >= minGrade.fck
            ? null
            : 'Increase the grade to ${minGrade.label} or revise the exposure classification.',
      ));
    }

    final wcPass = designWc <= durabilityMaxWc + 1e-9;
    checks.add(DesignCheck(
      title: 'Maximum free water–cement ratio',
      reference: 'IS 456:2000 · Table 5',
      requirement: '≤ ${n(durabilityMaxWc, decimals: 2)}',
      provided: n(designWc, decimals: 3),
      status: wcPass ? CheckStatus.pass : CheckStatus.fail,
      note: wcPass
          ? null
          : 'Reduce the free w/c ratio, use a water-reducing admixture, or '
              'reclassify the exposure.',
    ));

    final cementPass = cementContent + 0.5 >= minimumCement;
    checks.add(DesignCheck(
      title: 'Minimum cement content',
      reference: 'IS 456:2000 · Table 5 and Table 6',
      requirement: '≥ ${n(minimumCement, decimals: 0)} kg/m³',
      provided: '${n(cementContent, decimals: 1)} kg/m³',
      status: cementPass ? CheckStatus.pass : CheckStatus.fail,
      note: 'The minimum is adjusted for a ${input.caNominalSize} mm nominal '
          'maximum aggregate size.',
    ));

    final maxPass = cementContent <= maximumCement + 0.5;
    checks.add(DesignCheck(
      title: 'Maximum cement content',
      reference: 'IS 456:2000 · Cl. 8.2.4.2',
      requirement: '≤ ${n(maximumCement, decimals: 0)} kg/m³',
      provided: '${n(cementContent, decimals: 1)} kg/m³',
      status: maxPass ? CheckStatus.pass : CheckStatus.fail,
      note: maxPass
          ? null
          : 'Review the mix with mineral admixtures or a lower water content; '
              'the IS 456 limit is 450 kg/m³ unless the project specifies otherwise.',
    ));

    if (input.faZone == FineAggregateZone.zoneIV &&
        input.memberType == MemberType.reinforced) {
      checks.add(const DesignCheck(
        title: 'Fine aggregate grading zone',
        reference: 'IS 10262:2019 · Table 5, note 4',
        requirement: 'Zone IV sand is not recommended for RCC without trials',
        provided: 'Zone IV',
        status: CheckStatus.warn,
        note: 'Carry out trial mixes to confirm workability, bleeding and '
            'strength, or blend the sand to Zone II/III.',
      ));
    } else {
      checks.add(DesignCheck(
        title: 'Fine aggregate grading zone',
        reference: 'IS 10262:2019 · Table 5',
        requirement: 'Zone I–IV per IS 383:2016',
        provided: input.faZone.label,
        status: CheckStatus.pass,
      ));
    }

    final densityPass = totalMass >= 2200 && totalMass <= 2600;
    checks.add(DesignCheck(
      title: 'Fresh concrete density',
      reference: 'Engineering sanity check',
      requirement: '2,200–2,600 kg/m³ for normal-weight concrete',
      provided: '${n(totalMass, decimals: 0)} kg/m³',
      status: densityPass ? CheckStatus.pass : CheckStatus.warn,
      note: densityPass
          ? null
          : 'Check specific gravities, aggregate volumes and air content.',
    ));

    if (input.hasAdmixture &&
        designWc >= durabilityMaxWc - 0.01) {
      checks.add(const DesignCheck(
        title: 'Water contributed by admixture',
        reference: 'IS 10262:2019 · Cl. 5.1.1, note',
        requirement: 'Include admixture water when w/c is at the durability limit',
        provided: 'At or near the limit',
        status: CheckStatus.warn,
        note: 'Confirm the water content of the admixture from the supplier TDS '
            'and adjust the final free w/c if necessary.',
      ));
    }

    if (correction.applied && correction.addedWater <= 0.01) {
      checks.add(const DesignCheck(
        title: 'Aggregate free water',
        reference: 'IS 10262:2019 · Cl. 5.8',
        requirement: 'Added water must remain positive',
        provided: 'Zero after correction',
        status: CheckStatus.fail,
        note: 'The aggregates contain more free water than the design water. '
            'Use drier aggregates or revise the mix before batching.',
      ));
    }

    checks.add(const DesignCheck(
      title: 'Chloride and sulphate exposure',
      reference: 'IS 456:2000 · Cl. 8.2.5, 8.2.6',
      requirement: 'Verify against project-specific limits',
      provided: 'Not modelled by this calculator',
      status: CheckStatus.info,
      note: 'Check cement, aggregate and water chloride/sulphate contents '
          'against IS 456 for the actual service environment.',
    ));

    checks.add(const DesignCheck(
      title: 'Trial mix confirmation',
      reference: 'IS 10262:2019 · Cl. 5.8',
      requirement: 'Trial mixes 1–4 with ±10% w/c',
      provided: 'Design calculation only',
      status: CheckStatus.info,
      note: 'The calculated mix is a starting point. Workability, density and '
          'strength must be confirmed by trial batches before production.',
    ));

    return checks;
  }

  static List<String> _buildWarnings({
    required MixDesignInput input,
    required double fig1Wc,
    required double designWc,
    required double durabilityMaxWc,
    required double cementContent,
    required double maximumCement,
    required bool minimumCementApplied,
    required double totalAggregateVolume,
    required double totalMass,
    required MoistureCorrection correction,
  }) {
    final warnings = <String>[];
    if (designWc > durabilityMaxWc + 1e-9) {
      warnings.add(
        'The adopted free w/c ratio (${n(designWc, decimals: 3)}) exceeds the '
        'IS 456 limit of ${n(durabilityMaxWc, decimals: 2)} for '
        '${input.exposure.label.toLowerCase()} exposure.',
      );
    }
    if (cementContent > maximumCement + 0.5) {
      warnings.add(
        'Cement content (${n(cementContent, decimals: 1)} kg/m³) exceeds the '
        'maximum of ${n(maximumCement, decimals: 0)} kg/m³.',
      );
    }
    if (minimumCementApplied) {
      warnings.add(
        'Cement was raised to the durability minimum. The actual free w/c is '
        'lower than the selected value, which is conservative for strength.',
      );
    }
    if (fig1Wc <= 0.2501 || fig1Wc >= 0.6499) {
      warnings.add(
        'The target strength falls at the edge of IS 10262 Fig. 1. Confirm the '
        'w/c ratio with trial mixes or an established strength relationship.',
      );
    }
    if (totalAggregateVolume < 0.55) {
      warnings.add(
        'The total aggregate volume is unusually low '
        '(${n(totalAggregateVolume, decimals: 3)} m³/m³). Check the paste '
        'content and specific gravities.',
      );
    }
    if (totalMass < 2200 || totalMass > 2600) {
      warnings.add(
        'The computed fresh density (${n(totalMass, decimals: 0)} kg/m³) is '
        'outside the usual 2,200–2,600 kg/m³ range for normal-weight concrete.',
      );
    }
    if (input.hasAdmixture && input.admixtureWaterReductionPercent > 30) {
      warnings.add(
        'A water reduction above 30% is at the upper end of typical '
        'superplasticiser performance. Confirm the dose by trial mix.',
      );
    }
    if (input.faZone == FineAggregateZone.zoneIV &&
        input.memberType == MemberType.reinforced) {
      warnings.add(
        'Zone IV fine aggregate is not recommended for reinforced concrete '
        'without trial mixes (IS 10262 Table 5, note 4).',
      );
    }
    if (correction.applied && correction.addedWater <= 0.01) {
      warnings.add(
        'Aggregate free water exceeds the design water. The batch cannot be '
        'made as designed without drying the aggregates.',
      );
    }
    if (input.placement == PlacementMethod.pumped &&
        input.pumpReductionPercent > 0) {
      warnings.add(
        'A pumpability reduction of ${n(input.effectivePumpReduction, decimals: 1)}% '
        'has been applied to the coarse aggregate volume. Confirm the slump '
        'and cohesion in a trial mix.',
      );
    }
    return warnings;
  }

  static List<String> _assumptions(MixDesignInput input) => [
        'Aggregates are proportioned in a saturated surface dry (SSD) '
            'condition; moisture correction is applied separately for batching.',
        'The cement input is treated as the total cementitious content. '
            'Supplementary cementitious material replacement is not modelled.',
        'The water content in Table 4 is for angular coarse aggregate and a '
            '50 mm slump; adjustments follow IS 10262 Cl. 5.3.',
        'The Fig. 1 w/c estimate is preliminary. IS 10262 requires the final '
            'w/c and proportions to be confirmed by trial mixes.',
        if (input.hasAdmixture)
          'The declared admixture water reduction is assumed to be achievable '
              'at the selected dose. Admixture water is not added separately; '
              'confirm with the supplier TDS.',
        'Calculations are for normal-weight concrete and do not cover '
            'self-compacting, mass concrete or high-strength procedures.',
        'Displayed values are rounded. The calculation uses unrounded values.',
      ];
}
