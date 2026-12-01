import 'package:material_ui/material_ui.dart';

/// Characteristic grades covered by the ordinary/standard sections of
/// IS 10262:2019 (M10 to M60).
enum ConcreteGrade {
  m10(10),
  m15(15),
  m20(20),
  m25(25),
  m30(30),
  m35(35),
  m40(40),
  m45(45),
  m50(50),
  m55(55),
  m60(60);

  const ConcreteGrade(this.fck);

  final double fck;

  String get label => 'M${fck.toInt()}';

  /// Minimum margin X from IS 10262:2019 Table 1.
  double get xFactor {
    if (fck <= 15) return 5.0;
    if (fck <= 25) return 5.5;
    return 6.5;
  }

  /// Assumed standard deviation from IS 10262:2019 Table 2.
  double get assumedSigma {
    if (fck <= 15) return 3.5;
    if (fck <= 25) return 4.0;
    return 5.0;
  }

  static ConcreteGrade fromName(String? name) {
    return ConcreteGrade.values.firstWhere(
      (g) => g.name == name,
      orElse: () => ConcreteGrade.m25,
    );
  }
}

enum MemberType {
  reinforced('Reinforced concrete', 'RCC'),
  plain('Plain concrete', 'PCC');

  const MemberType(this.label, this.short);
  final String label;
  final String short;
}

enum ExposureClass {
  mild(
    'Mild',
    'Protected from weather and aggressive conditions. Condensation unlikely.',
    plainMinCement: 220,
    plainMaxWc: 0.60,
    plainMinGrade: null,
    rccMinCement: 300,
    rccMaxWc: 0.55,
    rccMinGrade: ConcreteGrade.m20,
  ),
  moderate(
    'Moderate',
    'Sheltered from rain but exposed to condensation and occasional moisture.',
    plainMinCement: 240,
    plainMaxWc: 0.60,
    plainMinGrade: ConcreteGrade.m15,
    rccMinCement: 300,
    rccMaxWc: 0.50,
    rccMinGrade: ConcreteGrade.m25,
  ),
  severe(
    'Severe',
    'Exposed to weather, alternate wetting and drying, or aggressive soil.',
    plainMinCement: 250,
    plainMaxWc: 0.50,
    plainMinGrade: ConcreteGrade.m20,
    rccMinCement: 320,
    rccMaxWc: 0.45,
    rccMinGrade: ConcreteGrade.m30,
  ),
  verySevere(
    'Very severe',
    'Sea water, corrosive liquids or aggressive marine/member exposure.',
    plainMinCement: 260,
    plainMaxWc: 0.45,
    plainMinGrade: ConcreteGrade.m20,
    rccMinCement: 340,
    rccMaxWc: 0.45,
    rccMinGrade: ConcreteGrade.m35,
  ),
  extreme(
    'Extreme',
    'Tidal zones, abrasion, high sulphate attack or very aggressive exposure.',
    plainMinCement: 280,
    plainMaxWc: 0.40,
    plainMinGrade: ConcreteGrade.m25,
    rccMinCement: 360,
    rccMaxWc: 0.40,
    rccMinGrade: ConcreteGrade.m40,
  );

  const ExposureClass(
    this.label,
    this.description, {
    required this.plainMinCement,
    required this.plainMaxWc,
    required this.plainMinGrade,
    required this.rccMinCement,
    required this.rccMaxWc,
    required this.rccMinGrade,
  });

  final String label;
  final String description;
  final double plainMinCement;
  final double plainMaxWc;
  final ConcreteGrade? plainMinGrade;
  final double rccMinCement;
  final double rccMaxWc;
  final ConcreteGrade rccMinGrade;

  double minCementFor(MemberType type) =>
      type == MemberType.reinforced ? rccMinCement : plainMinCement;

  double maxWcFor(MemberType type) =>
      type == MemberType.reinforced ? rccMaxWc : plainMaxWc;

  ConcreteGrade? minGradeFor(MemberType type) =>
      type == MemberType.reinforced ? rccMinGrade : plainMinGrade;

  static ExposureClass fromName(String? name) {
    return ExposureClass.values.firstWhere(
      (e) => e.name == name,
      orElse: () => ExposureClass.moderate,
    );
  }
}

enum SiteControl {
  good('Good', 'Weigh batching, controlled water, regular testing'),
  fair('Fair', 'Assumed sigma increased by 1 N/mm² (IS 10262 Table 2 note)');

  const SiteControl(this.label, this.description);
  final String label;
  final String description;
}

enum CementType {
  opc33('OPC 33', 'OPC 33 grade (IS 269)', 3.15, 1),
  opc43('OPC 43', 'OPC 43 grade (IS 269)', 3.15, 2),
  opc53('OPC 53', 'OPC 53 grade (IS 269)', 3.15, 3),
  ppc('PPC', 'Portland pozzolana cement (IS 1489)', 3.00, 2),
  psc('PSC', 'Portland slag cement (IS 455)', 2.95, 2);

  const CementType(this.label, this.description, this.defaultSg, this.fig1Curve);

  final String label;
  final String description;
  final double defaultSg;

  /// IS 10262:2019 Fig. 1 curve used when the actual 28-day cement strength
  /// is not available. PPC/PSC default to curve 2 as permitted by the note.
  final int fig1Curve;

  static CementType fromName(String? name) {
    return CementType.values.firstWhere(
      (c) => c.name == name,
      orElse: () => CementType.opc53,
    );
  }
}

enum FineAggregateZone {
  zoneI('Zone I', 'Coarse sand — lower fines content'),
  zoneII('Zone II', 'Most natural river sand falls in this zone'),
  zoneIII('Zone III', 'Medium-fine sand'),
  zoneIV('Zone IV', 'Fine sand — avoid in RCC without trials');

  const FineAggregateZone(this.label, this.description);
  final String label;
  final String description;

  static FineAggregateZone fromName(String? name) {
    return FineAggregateZone.values.firstWhere(
      (z) => z.name == name,
      orElse: () => FineAggregateZone.zoneII,
    );
  }
}

enum FineAggregateType {
  naturalSand('Natural sand', 'River or pit sand'),
  crushedSand('Crushed sand', 'Manufactured from rock'),
  manufacturedSand('M-sand', 'Manufactured sand, IS 383'),
  mixedSand('Mixed sand', 'Blend of natural and crushed sand');

  const FineAggregateType(this.label, this.description);
  final String label;
  final String description;

  static FineAggregateType fromName(String? name) {
    return FineAggregateType.values.firstWhere(
      (t) => t.name == name,
      orElse: () => FineAggregateType.naturalSand,
    );
  }
}

enum CoarseAggregateShape {
  angular('Crushed angular', 'Standard basis of IS 10262 Table 4', 0),
  subAngular('Sub-angular', 'Partially rounded particles', -10),
  gravelCrushed('Gravel with crushed particles', 'Blend of gravel and crushed stone', -15),
  rounded('Rounded gravel', 'River gravel, smooth surface', -20);

  const CoarseAggregateShape(this.label, this.description, this.waterAdjustmentKg);

  final String label;
  final String description;

  /// Reduction in water content (kg/m³) permitted by IS 10262 Cl. 5.3.
  final double waterAdjustmentKg;

  static CoarseAggregateShape fromName(String? name) {
    return CoarseAggregateShape.values.firstWhere(
      (s) => s.name == name,
      orElse: () => CoarseAggregateShape.angular,
    );
  }
}

enum PlacementMethod {
  normal('Normal placing', 'Chute, bucket or manual placement'),
  pumped('Pumped', 'Coarse aggregate volume may be reduced up to 10%');

  const PlacementMethod(this.label, this.description);
  final String label;
  final String description;
}

enum AdmixtureType {
  none('No admixture', 'Plain concrete mix', 0, 0, 1.00),
  plasticizer('Plasticiser', 'Water reducing admixture, IS 9103', 8, 0.6, 1.10),
  superplasticizer(
    'Superplasticiser',
    'High-range water reducer, IS 9103',
    22,
    1.0,
    1.08,
  );

  const AdmixtureType(
    this.label,
    this.description,
    this.defaultWaterReductionPercent,
    this.defaultDosagePercent,
    this.defaultSg,
  );

  final String label;
  final String description;
  final double defaultWaterReductionPercent;
  final double defaultDosagePercent;
  final double defaultSg;

  static AdmixtureType fromName(String? name) {
    return AdmixtureType.values.firstWhere(
      (a) => a.name == name,
      orElse: () => AdmixtureType.none,
    );
  }
}

enum WcMode {
  auto('Auto from Fig. 1', 'Estimate from IS 10262 Fig. 1, capped by durability'),
  manual('Manual', 'Enter a w/c ratio and check it against IS 456');

  const WcMode(this.label, this.description);
  final String label;
  final String description;
}

enum CheckStatus { pass, warn, fail, info }

enum MaterialCategory {
  cement('Cement'),
  fineAggregate('Fine aggregate'),
  coarseAggregate('Coarse aggregate'),
  admixture('Admixture');

  const MaterialCategory(this.label);
  final String label;

  IconData get icon => switch (this) {
    MaterialCategory.cement => Icons.inventory_2_outlined,
    MaterialCategory.fineAggregate => Icons.grain,
    MaterialCategory.coarseAggregate => Icons.landscape_outlined,
    MaterialCategory.admixture => Icons.science_outlined,
  };

  static MaterialCategory fromName(String? name) {
    return MaterialCategory.values.firstWhere(
      (c) => c.name == name,
      orElse: () => MaterialCategory.cement,
    );
  }
}
