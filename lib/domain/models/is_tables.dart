import 'enums.dart';

/// Tabulated values from IS 10262:2019 and IS 456:2000 used by the engine.
///
/// Values are reproduced for calculation transparency. Always verify against
/// the current BIS controlled copy before contractual use.
abstract final class Is10262 {
  Is10262._();

  /// Table 4 — water content (kg/m³) for 50 mm slump, angular aggregate.
  static const Map<int, double> waterContent = {
    10: 208,
    20: 186,
    40: 165,
  };

  /// Table 3 — approximate entrapped air (% of volume).
  static const Map<int, double> airContent = {
    10: 1.5,
    20: 1.0,
    40: 0.8,
  };

  /// Table 5 — volume of coarse aggregate per unit volume of total aggregate
  /// at w/c = 0.50, for crushed angular aggregate.
  static const Map<int, Map<FineAggregateZone, double>> coarseAggregateVolume = {
    10: {
      FineAggregateZone.zoneI: 0.48,
      FineAggregateZone.zoneII: 0.50,
      FineAggregateZone.zoneIII: 0.52,
      FineAggregateZone.zoneIV: 0.54,
    },
    20: {
      FineAggregateZone.zoneI: 0.60,
      FineAggregateZone.zoneII: 0.62,
      FineAggregateZone.zoneIII: 0.64,
      FineAggregateZone.zoneIV: 0.66,
    },
    40: {
      FineAggregateZone.zoneI: 0.69,
      FineAggregateZone.zoneII: 0.71,
      FineAggregateZone.zoneIII: 0.72,
      FineAggregateZone.zoneIV: 0.73,
    },
  };

  static const List<double> nominalAggregateSizes = [10, 20, 40];

  /// Fig. 1 — free w/c ratio points digitised from the standard.
  static const List<double> fig1WcPoints = [
    0.25, 0.30, 0.35, 0.40, 0.45, 0.50, 0.55, 0.60, 0.65,
  ];

  /// Curve 1: expected 28-day cement strength 33 to <43 N/mm² (OPC 33).
  static const List<double> fig1Curve1 = [
    59.0, 50.5, 42.8, 36.0, 30.0, 25.0, 20.8, 17.5, 15.1,
  ];

  /// Curve 2: expected 28-day cement strength 43 to <53 N/mm² (OPC 43, PPC/PSC).
  static const List<double> fig1Curve2 = [
    64.8, 56.2, 48.4, 41.4, 35.3, 30.1, 25.6, 22.0, 19.3,
  ];

  /// Curve 3: expected 28-day cement strength 53 N/mm² and above (OPC 53).
  static const List<double> fig1Curve3 = [
    73.4, 64.5, 56.4, 49.1, 42.7, 37.1, 32.3, 28.4, 25.3,
  ];

  static List<double> fig1CurveValues(int curve) => switch (curve) {
    1 => fig1Curve1,
    2 => fig1Curve2,
    _ => fig1Curve3,
  };

  static String fig1CurveLabel(int curve) => switch (curve) {
    1 => 'Curve 1 · cement strength 33–<43 N/mm²',
    2 => 'Curve 2 · cement strength 43–<53 N/mm²',
    _ => 'Curve 3 · cement strength ≥53 N/mm²',
  };

  static int curveForCement(CementType type, {double? cementStrengthMpa}) {
    if (cementStrengthMpa != null && cementStrengthMpa > 0) {
      if (cementStrengthMpa < 43) return 1;
      if (cementStrengthMpa < 53) return 2;
      return 3;
    }
    return type.fig1Curve;
  }

  /// Reads the free w/c ratio for a target 28-day strength from Fig. 1.
  /// Linear interpolation is used between the digitised 0.05 steps.
  static double estimateWc({required int curve, required double strength}) {
    final values = fig1CurveValues(curve);
    if (strength >= values.first) return fig1WcPoints.first;
    if (strength <= values.last) return fig1WcPoints.last;

    for (var i = 0; i < values.length - 1; i++) {
      final high = values[i];
      final low = values[i + 1];
      if (strength <= high && strength >= low) {
        final t = (high - strength) / (high - low);
        return fig1WcPoints[i] + t * 0.05;
      }
    }
    return 0.50;
  }

  static double waterContentFor(int nominalSize) =>
      waterContent[nominalSize] ?? waterContent[20]!;

  static double airContentFor(int nominalSize) =>
      airContent[nominalSize] ?? airContent[20]!;

  static double coarseAggregateFraction({
    required int nominalSize,
    required FineAggregateZone zone,
  }) {
    final row = coarseAggregateVolume[nominalSize] ??
        coarseAggregateVolume[20]!;
    return row[zone] ?? row[FineAggregateZone.zoneII]!;
  }

  static String zoneLabel(FineAggregateZone zone) => zone.label;

  /// IS 456:2000 Table 6 — adjustment to minimum cement content for
  /// nominal maximum aggregate sizes other than 20 mm.
  static double minimumCementAdjustment(int nominalSize) => switch (nominalSize) {
    10 => 40,
    40 => -30,
    _ => 0,
  };

  /// Table 1 — minimum margin X.
  static double xFactorFor(ConcreteGrade grade) => grade.xFactor;

  /// Table 2 — assumed standard deviation.
  static double sigmaFor(ConcreteGrade grade) => grade.assumedSigma;
}

/// Reference data and limits from IS 456:2000.
abstract final class Is456 {
  Is456._();

  /// Clause 8.2.4.2 — maximum cement content in a mix.
  static const double maximumCementContent = 450;

  /// Table 5 — minimum grade of concrete for reinforced concrete.
  static ConcreteGrade? minimumGrade(ExposureClass exposure, MemberType type) =>
      exposure.minGradeFor(type);

  /// Table 5 — minimum cement content (kg/m³) for 20 mm aggregate.
  static double minimumCement(ExposureClass exposure, MemberType type) =>
      exposure.minCementFor(type);

  /// Table 5 — maximum free w/c ratio.
  static double maximumWc(ExposureClass exposure, MemberType type) =>
      exposure.maxWcFor(type);

  /// IS 456 Table 6 — adjustment of minimum cement content with aggregate size.
  static double adjustedMinimumCement({
    required ExposureClass exposure,
    required MemberType memberType,
    required int nominalSize,
  }) {
    final base = minimumCement(exposure, memberType);
    final adjusted = base + Is10262.minimumCementAdjustment(nominalSize);
    return adjusted < 0 ? 0 : adjusted;
  }
}
