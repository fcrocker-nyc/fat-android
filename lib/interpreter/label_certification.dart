// Certification named on the label (Appendix F, screen F.1).
//
// Reads the certification NAMED on the label, its tier or step where the label
// gives one, and what that certification covers. The evidence source is the
// label: FAT reads the name printed there. FAT does not check the product
// against the certifier's own listing, and says so.
//
// Mirrors iOS LabelCertification.swift; identical strings.

import '../models/fat_models.dart';

/// Where a fact on the scan-result card came from.
enum EvidenceSource {
  label('Label'),
  certifierListing('Certifier listing'),
  publicRecord('Public record');

  const EvidenceSource(this.rawValue);
  final String rawValue;

  String get line => 'Evidence source: $rawValue';
}

enum CertificationProgram {
  animalWelfareApproved,
  certifiedHumane,
  globalAnimalPartnership,
  regenerativeOrganicCertified,
  americanHumaneCertified,
  americanGrassfed,
  usdaOrganic,
}

class LabelCertification {
  final CertificationProgram program;

  /// Tier, step or level as the label gives it ("Step 4", "Bronze",
  /// "Pasture Raised"). Null when the label gives none that FAT could read.
  final String? tier;

  const LabelCertification(this.program, {this.tier});

  String get name {
    switch (program) {
      case CertificationProgram.animalWelfareApproved:        return 'Animal Welfare Approved';
      case CertificationProgram.certifiedHumane:              return 'Certified Humane';
      case CertificationProgram.globalAnimalPartnership:      return 'Global Animal Partnership';
      case CertificationProgram.regenerativeOrganicCertified: return 'Regenerative Organic Certified';
      case CertificationProgram.americanHumaneCertified:      return 'American Humane Certified';
      case CertificationProgram.americanGrassfed:             return 'American Grassfed Association';
      case CertificationProgram.usdaOrganic:                  return 'USDA Organic';
    }
  }

  /// True for programs that publish tiers, steps or levels.
  bool get hasTiers =>
      program == CertificationProgram.globalAnimalPartnership ||
      program == CertificationProgram.regenerativeOrganicCertified ||
      program == CertificationProgram.certifiedHumane;

  /// What the certification covers, in one plain line.
  String get scope {
    switch (program) {
      case CertificationProgram.animalWelfareApproved:
        return 'Covers how the animal was raised, transported and slaughtered, under A Greener World’s standards.';
      case CertificationProgram.certifiedHumane:
        return 'Covers how the animal was raised, handled and slaughtered, under Humane Farm Animal Care’s standards.';
      case CertificationProgram.globalAnimalPartnership:
        return 'Covers how the animal was raised on the farm. The step (1 to 5+) says which level of the standard the farm met.';
      case CertificationProgram.regenerativeOrganicCertified:
        return 'Covers soil health, animal welfare and farm-worker fairness, on top of USDA Organic. The level is bronze, silver or gold.';
      case CertificationProgram.americanHumaneCertified:
        return 'Covers how the animal was raised, under American Humane’s standards.';
      case CertificationProgram.americanGrassfed:
        return 'Covers diet (grass and forage only) and raising on pasture, under American Grassfed Association standards.';
      case CertificationProgram.usdaOrganic:
        return 'Covers organic feed and production practices under the USDA National Organic Program (7 CFR Part 205).';
    }
  }

  EvidenceSource get source => EvidenceSource.label;

  /// The category whose card shows this certification.
  FATCategory get category {
    switch (program) {
      case CertificationProgram.animalWelfareApproved:
      case CertificationProgram.certifiedHumane:
      case CertificationProgram.globalAnimalPartnership:
      case CertificationProgram.americanHumaneCertified:
        return FATCategory.animalWelfare;
      case CertificationProgram.americanGrassfed:
        return FATCategory.feed;
      case CertificationProgram.regenerativeOrganicCertified:
      case CertificationProgram.usdaOrganic:
        return FATCategory.organic;
    }
  }

  /// "Global Animal Partnership — Step 4"
  String get display => tier == null ? name : '$name — $tier';

  @override
  bool operator ==(Object other) =>
      other is LabelCertification && other.program == program && other.tier == tier;

  @override
  int get hashCode => Object.hash(program, tier);

  @override
  String toString() => 'LabelCertification($display)';
}

class LabelCertificationDetector {
  LabelCertificationDetector._();

  static const String sourceNote =
      'FAT read these names from the label. It has not checked the product against the certifier’s listing.';

  static List<LabelCertification> detect(String raw) {
    final text = normalize(raw);
    final out = <LabelCertification>[];

    if (text.contains('animal welfare approved') || text.contains('certified awa')) {
      out.add(const LabelCertification(CertificationProgram.animalWelfareApproved));
    }
    if (text.contains('certified humane')) {
      String? tier;
      if (text.contains('pasture raised')) {
        tier = 'Pasture Raised';
      } else if (text.contains('free range')) {
        tier = 'Free Range';
      }
      out.add(LabelCertification(CertificationProgram.certifiedHumane, tier: tier));
    }
    if (hasGAP(text)) {
      out.add(LabelCertification(CertificationProgram.globalAnimalPartnership,
          tier: gapStep(text)));
    }
    if (text.contains('regenerative organic certified')) {
      String? tier;
      for (final level in const ['bronze', 'silver', 'gold']) {
        if (RegExp('\\b$level\\b').hasMatch(text)) {
          tier = level[0].toUpperCase() + level.substring(1);
          break;
        }
      }
      out.add(LabelCertification(CertificationProgram.regenerativeOrganicCertified,
          tier: tier));
    }
    if (text.contains('american humane') ||
        (text.contains('humane certified') && !text.contains('certified humane'))) {
      out.add(const LabelCertification(CertificationProgram.americanHumaneCertified));
    }
    if (text.contains('american grassfed') || text.contains('american grass fed')) {
      out.add(const LabelCertification(CertificationProgram.americanGrassfed));
    }
    if (text.contains('usda organic') || text.contains('certified organic')) {
      out.add(const LabelCertification(CertificationProgram.usdaOrganic));
    }
    return out;
  }

  /// The Better Chicken Project label named on the package.
  static bool namesBetterChickenProject(String raw) =>
      normalize(raw).contains('better chicken project');

  static bool hasGAP(String text) =>
      text.contains('global animal partnership') ||
      text.contains('gap certified') ||
      text.contains('g.a.p.') ||
      text.contains('animal welfare certified');

  static final RegExp _step = RegExp(r'step\s*([1-5])\s*(\+)?');

  /// "Step 4", "Step 5+" — only read next to the word "step".
  static String? gapStep(String text) {
    final m = _step.firstMatch(text);
    if (m == null) return null;
    final d = m.group(1)!;
    final plus = m.group(2) != null && d == '5';
    return 'Step $d${plus ? '+' : ''}';
  }

  static String normalize(String raw) => raw
      .toLowerCase()
      .replaceAll('-', ' ')
      .replaceAll('\n', ' ')
      .replaceAll('  ', ' ');
}
