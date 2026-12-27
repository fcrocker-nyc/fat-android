// ASPCA ShopKind (Appendix F, screen F.6).
//
// The App points shoppers to ShopKind as the place to start for finding
// products with certifications ASPCA has assessed. It carries ASPCA's chicken
// criteria exactly as ASPCA published them on the read date below, and always
// sends the shopper to the live page, because the criteria change.
//
// A product is described as matching a ShopKind tier only when BOTH its
// species and its certification step, as read from the label, match the
// criteria. Otherwise the App shows the criteria link and says nothing about
// the product's tier.
//
// Mirrors iOS ShopKindCriteria.swift; identical strings.

import 'label_certification.dart';

enum ShopKindTier {
  bestChoice('Best Choice'),
  secondBestChoice('Second-Best Choice');

  const ShopKindTier(this.rawValue);
  final String rawValue;
}

class ShopKindMatch {
  final ShopKindTier tier;

  /// The certification, as read from the label, that matched.
  final String certification;

  const ShopKindMatch(this.tier, this.certification);

  String get line =>
      'The label names $certification. For chicken, ASPCA ShopKind lists that under “${tier.rawValue}”.';

  @override
  bool operator ==(Object other) =>
      other is ShopKindMatch &&
      other.tier == tier &&
      other.certification == certification;

  @override
  int get hashCode => Object.hash(tier, certification);
}

class ShopKindCriteria {
  ShopKindCriteria._();

  static const String criteriaUrl = 'https://www.aspca.org/shopkind/guide/products';
  static const String criteriaUrlDisplay = 'aspca.org/shopkind/guide/products';
  static const String readDate = 'November 19, 2026';

  static const String title = 'ASPCA ShopKind';
  static const String intro =
      'ShopKind is the ASPCA’s shopping guide. It is the place to start for finding products '
      'with certifications the ASPCA has assessed.';
  static const String chickenHeading = 'ShopKind’s chicken criteria';
  static const String breedLine = 'Both listed tiers require “healthier breeds.”';
  static const List<String> bestChoice = [
    'Animal Welfare Approved',
    'Global Animal Partnership Steps 4, 5 and 5+',
    'Regenerative Organic Certified (bronze)',
  ];
  static const List<String> secondBestChoice = [
    'Global Animal Partnership Step 3 with the Better Chicken Project label',
  ];
  static const String readLine =
      'As published by the ASPCA; read by FAT on $readDate.';
  static const String checkLive =
      'These criteria change. Check the ASPCA’s current list before you rely on it.';
  static const String linkLabel = 'Open the ASPCA ShopKind criteria';
  static const String howItWorksLabel = 'How ShopKind’s criteria work';
  static const String notFAT =
      'The criteria are the ASPCA’s, not FAT’s. FAT reads the certification named on a label; '
      'it does not verify what happens on a farm.';
  static const String noMatchLine =
      'FAT could not match this label’s species and certification step to the ShopKind criteria, '
      'so it says nothing about a ShopKind tier for this product.';
  static const String matchCaveat =
      'ShopKind also requires “healthier breeds.” FAT read the certification from the label only. '
      'Check the ASPCA’s current list.';

  /// True when the label's species line names chicken and nothing else.
  static bool isChicken(String? species) {
    final s = species?.toLowerCase();
    if (s == null || !s.contains('chicken')) return false;
    const others = ['beef', 'pork', 'turkey', 'lamb', 'duck', 'veal', 'bison', 'goat'];
    return !others.any(s.contains);
  }

  /// The ShopKind chicken tier the label's species AND certification step
  /// match, or null. Null means: show the criteria link, say nothing of a tier.
  static ShopKindMatch? match({
    required String? species,
    required List<LabelCertification> certifications,
    required bool namesBetterChickenProject,
  }) {
    if (!isChicken(species)) return null;
    for (final c in certifications) {
      switch (c.program) {
        case CertificationProgram.animalWelfareApproved:
          return ShopKindMatch(ShopKindTier.bestChoice, c.display);
        case CertificationProgram.globalAnimalPartnership:
          if (const ['Step 4', 'Step 5', 'Step 5+'].contains(c.tier)) {
            return ShopKindMatch(ShopKindTier.bestChoice, c.display);
          }
          break;
        case CertificationProgram.regenerativeOrganicCertified:
          if (c.tier == 'Bronze') {
            return ShopKindMatch(ShopKindTier.bestChoice, c.display);
          }
          break;
        default:
          break;
      }
    }
    for (final c in certifications) {
      if (c.program == CertificationProgram.globalAnimalPartnership &&
          c.tier == 'Step 3' &&
          namesBetterChickenProject) {
        return ShopKindMatch(ShopKindTier.secondBestChoice,
            '${c.display} with the Better Chicken Project label');
      }
    }
    return null;
  }
}
