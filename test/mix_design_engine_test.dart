import 'package:concretelab/domain/mix_design_engine.dart';
import 'package:concretelab/domain/mix_design_validator.dart';
import 'package:concretelab/domain/models/enums.dart';
import 'package:concretelab/domain/models/is_tables.dart';
import 'package:concretelab/domain/models/mix_design_input.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('IS table lookups', () {
    test('water content and air content', () {
      expect(Is10262.waterContentFor(10), 208);
      expect(Is10262.waterContentFor(20), 186);
      expect(Is10262.waterContentFor(40), 165);
      expect(Is10262.airContentFor(20), 1.0);
    });

    test('coarse aggregate volume table', () {
      expect(
        Is10262.coarseAggregateFraction(
          nominalSize: 20,
          zone: FineAggregateZone.zoneII,
        ),
        0.62,
      );
      expect(
        Is10262.coarseAggregateFraction(
          nominalSize: 40,
          zone: FineAggregateZone.zoneIV,
        ),
        0.73,
      );
    });

    test('Fig. 1 interpolation', () {
      // Curve 3 at w/c 0.50 is 37.1 N/mm².
      expect(Is10262.estimateWc(curve: 3, strength: 37.1), closeTo(0.50, 1e-9));
      expect(Is10262.estimateWc(curve: 3, strength: 42.7), closeTo(0.45, 1e-9));
      // Clamped at the edges of the chart.
      expect(Is10262.estimateWc(curve: 1, strength: 90), 0.25);
      expect(Is10262.estimateWc(curve: 1, strength: 5), 0.65);
    });

    test('IS 456 durability limits', () {
      expect(Is456.maximumWc(ExposureClass.moderate, MemberType.reinforced), 0.50);
      expect(Is456.minimumCement(ExposureClass.severe, MemberType.reinforced), 320);
      expect(
        Is456.adjustedMinimumCement(
          exposure: ExposureClass.moderate,
          memberType: MemberType.reinforced,
          nominalSize: 10,
        ),
        340,
      );
    });
  });

  group('M30 reference design', () {
    const input = MixDesignInput(
      grade: ConcreteGrade.m30,
      exposure: ExposureClass.moderate,
      memberType: MemberType.reinforced,
      slumpMm: 100,
      caNominalSize: 20,
      faZone: FineAggregateZone.zoneII,
      faMoisturePercent: 0,
      faAbsorptionPercent: 1.0,
      caMoisturePercent: 0,
      caAbsorptionPercent: 0.5,
      admixtureType: AdmixtureType.superplasticizer,
      admixtureDosagePercent: 1.0,
      admixtureWaterReductionPercent: 22,
      wcMode: WcMode.auto,
      batchVolume: 0.05,
    );

    final result = MixDesignEngine.calculate(input);

    test('target mean strength is the higher of 1.65S and X', () {
      expect(result.sigmaUsed, 5.0);
      expect(result.targetStrength, closeTo(38.25, 1e-9));
      expect(result.targetBasis, '1.65 S');
    });

    test('Fig. 1 gives a w/c below the moderate exposure cap', () {
      expect(result.fig1Wc, closeTo(0.4897, 0.001));
      expect(result.designWc, closeTo(0.4897, 0.001));
      expect(result.wcBasis, contains('Fig. 1'));
    });

    test('water content includes slump and admixture reductions', () {
      expect(result.baseWater, 186);
      expect(result.slumpAdjustmentPercent, closeTo(6.0, 1e-9));
      expect(result.waterAfterSlump, closeTo(197.16, 0.01));
      expect(result.waterContent, closeTo(153.7848, 0.01));
    });

    test('cement and admixture content', () {
      expect(result.cementContent, closeTo(314.0, 0.5));
      expect(result.minimumCementApplied, isFalse);
      expect(result.admixtureContent, closeTo(3.14, 0.02));
      expect(result.actualWc, closeTo(0.4897, 0.001));
    });

    test('absolute volumes sum to one', () {
      final sum = result.cementVolume +
          result.waterVolume +
          result.admixtureVolume +
          result.airVolume +
          result.totalAggregateVolume;
      expect(sum, closeTo(1.0, 1e-9));
      expect(result.caVolume + result.faVolume,
          closeTo(result.totalAggregateVolume, 1e-9));
    });

    test('mix ratio and durability checks', () {
      expect(result.mixRatioString, matches(RegExp(r'^1 : \d+\.\d{2} : \d+\.\d{2}$')));
      expect(result.meetsDurability, isTrue);
      expect(result.checks.any((c) => c.status == CheckStatus.fail), isFalse);
      expect(result.steps, hasLength(12));
    });

    test('moisture correction is identity for SSD aggregate', () {
      final ssd = MixDesignEngine.calculate(const MixDesignInput(
        faMoisturePercent: 1.0,
        faAbsorptionPercent: 1.0,
        caMoisturePercent: 0.5,
        caAbsorptionPercent: 0.5,
      ));
      expect(ssd.moisture.applied, isTrue);
      expect(ssd.moisture.addedWater, closeTo(ssd.waterContent, 1e-9));
      expect(ssd.moisture.fine.freeWater, closeTo(0, 1e-9));
      expect(ssd.moisture.coarse.freeWater, closeTo(0, 1e-9));
    });
  });

  group('durability and correction behaviour', () {
    test('M25 moderate is capped by the IS 456 w/c limit', () {
      final result = MixDesignEngine.calculate(const MixDesignInput(
        grade: ConcreteGrade.m25,
        exposure: ExposureClass.moderate,
        wcMode: WcMode.auto,
        caNominalSize: 20,
      ));
      expect(result.fig1Wc, greaterThan(0.50));
      expect(result.designWc, 0.50);
      expect(result.wcBasis, contains('durability'));
    });

    test('manual w/c above the limit fails the durability check', () {
      final result = MixDesignEngine.calculate(const MixDesignInput(
        grade: ConcreteGrade.m25,
        exposure: ExposureClass.moderate,
        wcMode: WcMode.manual,
        manualWc: 0.60,
      ));
      final check = result.checks.firstWhere(
        (c) => c.title.contains('Maximum free water'),
      );
      expect(check.status, CheckStatus.fail);
      expect(result.meetsDurability, isFalse);
    });

    test('cement is raised to the adjusted durability minimum', () {
      final result = MixDesignEngine.calculate(const MixDesignInput(
        grade: ConcreteGrade.m20,
        exposure: ExposureClass.mild,
        wcMode: WcMode.manual,
        manualWc: 0.55,
        caNominalSize: 40,
        admixtureType: AdmixtureType.none,
        admixtureDosagePercent: 0,
        admixtureWaterReductionPercent: 0,
      ));
      // 165 kg water at 0.55 would need 300 kg cement; 40 mm reduces the
      // minimum from 300 to 270, so the calculated cement governs here.
      expect(result.minimumCement, 270);
      expect(result.minimumCementApplied, isFalse);
      expect(result.cementContent, greaterThan(270));
    });

    test('moist aggregates reduce added water without changing total water', () {
      final result = MixDesignEngine.calculate(const MixDesignInput(
        faMoisturePercent: 4,
        faAbsorptionPercent: 1,
        caMoisturePercent: 1.5,
        caAbsorptionPercent: 0.5,
      ));
      expect(result.moisture.fine.freeWater, greaterThan(0));
      expect(result.moisture.coarse.freeWater, greaterThan(0));
      expect(result.moisture.addedWater, lessThan(result.waterContent));
      expect(result.moisture.totalWater, closeTo(result.waterContent, 1e-6));
      expect(result.actualWc, closeTo(result.designWc, 1e-6));
    });

    test('dry aggregates increase added water', () {
      final result = MixDesignEngine.calculate(const MixDesignInput(
        faMoisturePercent: 0,
        faAbsorptionPercent: 2,
        caMoisturePercent: 0,
        caAbsorptionPercent: 1,
      ));
      expect(result.moisture.fine.freeWater, lessThan(0));
      expect(result.moisture.addedWater, greaterThan(result.waterContent));
    });

    test('input JSON round-trips', () {
      const input = MixDesignInput(
        grade: ConcreteGrade.m35,
        exposure: ExposureClass.severe,
        faZone: FineAggregateZone.zoneIII,
        cementStrengthMpa: 54,
        admixtureType: AdmixtureType.plasticizer,
      );
      final copy = MixDesignInput.fromJson(input.toJson());
      expect(copy.grade, input.grade);
      expect(copy.exposure, input.exposure);
      expect(copy.faZone, input.faZone);
      expect(copy.cementStrengthMpa, 54);
      expect(copy.admixtureType, AdmixtureType.plasticizer);
    });
  });

  group('validation', () {
    test('accepts default input', () {
      expect(MixDesignValidator.validate(const MixDesignInput()).isValid, isTrue);
    });

    test('rejects impossible slump and specific gravity', () {
      final validation = MixDesignValidator.validate(const MixDesignInput(
        slumpMm: 400,
        faSg: 0.5,
      ));
      expect(validation.isValid, isFalse);
      expect(validation.firstFor('slumpMm'), isNotNull);
      expect(validation.firstFor('faSg'), isNotNull);
    });

    test('grade below exposure minimum is a warning, not blocking', () {
      final validation = MixDesignValidator.validate(const MixDesignInput(
        grade: ConcreteGrade.m20,
        exposure: ExposureClass.moderate,
      ));
      expect(validation.isValid, isTrue);
      expect(validation.warnings.any((w) => w.field == 'grade'), isTrue);
    });
  });
}
