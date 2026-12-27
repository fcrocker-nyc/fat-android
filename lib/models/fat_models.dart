// Models — direct port of FATCategory.swift, FATCategoryResult.swift,
// ClaimCredibility.swift, and FATResult.swift
import 'package:flutter/material.dart';

// ─────────────────────────────────────────────
// MARK: - ClaimCredibility
// ─────────────────────────────────────────────

enum ClaimCredibility {
  // Stored values — names are persisted with saved scans and MUST NOT change.
  // They are internal tiers; what the shopper sees is the TYPE of evidence
  // (see interpreter/evidence_type.dart), which is not a ranking.
  verified,        // A certifier named on the label
  usdaApproved,    // A USDA program named on the label / NPDES permit
  producerAffidavit, // Raising claim on an inspected label, no certifier named
  labelClaimOnly;  // Claim on the label, no certifier or program named

  /// Short consumer-facing label. These name the TYPE of evidence behind a
  /// claim (see EvidenceType); they are not ranks. Where the category is
  /// known, call sites use `FATCategoryResult.evidenceTypeFor` instead, which
  /// separates "Producer statement" from "Supporting evidence unknown".
  String get displayName {
    switch (this) {
      case verified:          return 'Independent certification';
      case usdaApproved:      return 'USDA program';
      case producerAffidavit: return 'Supporting evidence unknown';
      case labelClaimOnly:    return 'Producer statement';
    }
  }

  String get explanation {
    switch (this) {
      case verified:
        return 'A certifier that is not the producer audits against its own published standards. '
            'The label names the certifier. What is covered depends on that certifier’s standards.';
      case usdaApproved:
        return 'A USDA program named on the label — such as a Process Verified Program, a USDA grade or a required class name — stands behind this item.';
      case producerAffidavit:
        return 'The label makes the claim, but FAT does not know what evidence, if any, was '
            'submitted or checked for it.';
      case labelClaimOnly:
        return 'The producer says so on the label. FAT found no certifier or program named with it.';
    }
  }

  /// Seafood screens: COOL, FSIS catfish inspection and FDA HACCP are not
  /// Process Verified Programs, so the usdaApproved tier is labeled
  /// generically there. Enum name unchanged so saved scans still decode.
  String get seafoodDisplayName =>
      this == usdaApproved ? 'USDA / FDA program' : displayName;

  String get iconData {
    switch (this) {
      case verified:          return 'verified';
      case usdaApproved:      return 'approval';
      case producerAffidavit: return 'description';
      case labelClaimOnly:    return 'info';
    }
  }

  double get scoreWeight {
    switch (this) {
      case verified:          return 1.0;
      case usdaApproved:      return 0.7;
      case producerAffidavit: return 0.4;
      case labelClaimOnly:    return 0.2;
    }
  }
}

// ─────────────────────────────────────────────
// MARK: - CaptivityStatus
// ─────────────────────────────────────────────

enum CaptivityStatus {
  packerOwned,
  packerContracted,
  independent,
  undisclosed;

  String get displayName {
    switch (this) {
      case packerOwned:       return 'Packer-Owned';
      case packerContracted:  return 'Captive Supply (Contracted)';
      case independent:       return 'Independent';
      case undisclosed:       return 'Captivity Not Disclosed';
    }
  }
}

// ─────────────────────────────────────────────
// MARK: - FATCategoryResult
// ─────────────────────────────────────────────

enum DisclosureStatus { known, partial, missing, notRequired }

class FATCategoryResult {
  final DisclosureStatus status;
  final String? value;
  final ClaimCredibility? credibility;
  final String? credibilityNote;
  final CaptivityStatus? captivityStatus;

  const FATCategoryResult({
    required this.status,
    this.value,
    this.credibility,
    this.credibilityNote,
    this.captivityStatus,
  });

  static const FATCategoryResult missing = FATCategoryResult(status: DisclosureStatus.missing);

  /// Every FSIS poultry class-name value (Broiler / Fryer, Roaster, Capon,
  /// Cornish Game Hen, Stewing Hen / Fowl) ends with this citation.
  static const String fsisClassNameSuffix = '(9 CFR 381.170)';

  /// Neutral line shown in place of a credibility tier chip for a
  /// class-name-only Age at Slaughter disclosure. Mirrors iOS.
  static const String fsisClassNameLine =
      'USDA class name (9 CFR 381.170) — a required naming standard that implies an age range, not a verified claim.';

  /// True for an FSIS poultry class-name disclosure (9 CFR 381.170). A class
  /// name is an FSIS-defined naming standard, not an audited program, so it is
  /// shown like the other required label basics: no credibility tier chip.
  /// Derived from the stored value, so saved scans need no migration.
  bool get isFsisClassName =>
      credibility == ClaimCredibility.usdaApproved &&
      (value?.endsWith(fsisClassNameSuffix) ?? false);

  /// The tier to DISPLAY (chips, tier counts, share text). Null for an FSIS
  /// class name. The behind-the-scenes index keeps reading [credibility], so
  /// the stored usdaApproved weight — and the index — do not move.
  ClaimCredibility? get displayCredibility =>
      isFsisClassName ? null : credibility;
}

// ─────────────────────────────────────────────
// MARK: - FATCategory
// ─────────────────────────────────────────────

enum FATCategory {
  // The 16 canonical categories (website order 1–16), identical to iOS.
  usdaFsisRequiredLanguage, // 1
  species,                  // 2
  breed,                    // 3
  countryOrigin,            // 4
  farmRanch,                // 5
  ageAtSlaughter,           // 6
  processor,                // 7
  who,                      // 8  Owner / corporate parent
  brand,                    // 9  Consumer-facing brand
  feed,                     // 10 grass-fed, grain-fed, pasture, regenerative as sub-claims
  animalWelfare,            // 11
  medicine,                 // 12
  hormones,                 // 13
  qualityPalatability,      // 14
  organic,                  // 15
  supplyChainIntermediary;  // 16

  /// Order and numbering of the category cards: what the product is, who is
  /// behind it, then the animal and how it was raised. Animal welfare,
  /// medicine and hormones stay together: the shortcut on the results screen
  /// jumps to the first of them. Must list all 16.
  static const List<FATCategory> displayOrder = [
    usdaFsisRequiredLanguage,
    species,
    countryOrigin,
    brand,
    processor,
    who,
    farmRanch,
    supplyChainIntermediary,
    breed,
    ageAtSlaughter,
    feed,
    animalWelfare,
    medicine,
    hormones,
    organic,
    qualityPalatability,
  ];

  String get displayName {
    switch (this) {
      case usdaFsisRequiredLanguage: return 'USDA Required Language';
      case species:                  return 'Species';
      case breed:                    return 'Breed';
      case countryOrigin:            return 'Country / Origin';
      case farmRanch:                return 'Farm / Ranch';
      case ageAtSlaughter:           return 'Age at Slaughter';
      case processor:                return 'Processor';
      case who:                      return 'Who (Owner / Parent)';
      case brand:                    return 'Brand';
      case feed:                     return 'Feed';
      case animalWelfare:            return 'Animal Welfare';
      case medicine:                 return 'Medicine / Antibiotics';
      case hormones:                 return 'Hormones';
      case qualityPalatability:      return 'Quality, Ingredients & Additives';
      case organic:                  return 'Organic (USDA)';
      case supplyChainIntermediary:  return 'Supply-Chain Intermediaries';
    }
  }
}

// ─────────────────────────────────────────────
// MARK: - Seafood — product type, production method, categories
// ─────────────────────────────────────────────

enum ProductType { meat, seafood }

enum SeafoodProductionMethod {
  wildCaught,
  farmRaised;

  String get displayName {
    switch (this) {
      case wildCaught: return 'Wild-Caught';
      case farmRaised: return 'Farm-Raised';
    }
  }
}

/// How a farmed fish was grown (Seafood Spec Addendum v1.1, change A).
/// A U.S. "farm-raised" label does not say whether the fish came from a sea
/// cage or a land-based tank; this records what the label says, as a detail
/// line inside Cat. 5 (Farm / Vessel / Fishery). It never changes a category
/// status or the seafood index. Persisted by `name`; do not rename cases.
enum SeafoodProductionSystem {
  openNetPen,
  semiClosedSea,
  landBasedRAS,
  landBasedFlowThrough,
  pond,
  notApplicableWild,
  undisclosed;

  /// Text after "Grown in: " on the results screen and share card.
  String get grownInLabel {
    switch (this) {
      case openNetPen:           return 'open net pens (sea)';
      case semiClosedSea:        return 'semi-closed containment (sea)';
      case landBasedRAS:         return 'land-based tanks (recirculating)';
      case landBasedFlowThrough: return 'land-based raceways (flow-through)';
      case pond:                 return 'ponds';
      case notApplicableWild:    return 'not applicable (wild-caught)';
      case undisclosed:          return 'not stated on label';
    }
  }
}

/// 16 FAT seafood transparency categories (port of iOS SeafoodCategory).
enum SeafoodCategory {
  // The 16 canonical seafood categories (website order 1–16), identical to iOS.
  regulatoryRequiredLanguage,   // 1
  speciesIdentity,              // 2
  strainVariety,                // 3
  countryOrigin,                // 4
  farmVesselFishery,            // 5
  ageAtHarvest,                 // 6  Harvest Timing / Age
  processor,                    // 7
  who,                          // 8  Owner / corporate parent
  brand,                        // 9  Consumer-facing brand
  productionMethodFeed,         // 10 Feed / Production Method
  animalWelfare,                // 11 Fish Welfare
  medicineAntibioticsChemicals, // 12
  hormones,                     // 13
  qualityHandling,              // 14
  organic,                      // 15 Organic / Certification
  supplyChainIntermediary;      // 16

  /// Same order as [FATCategory.displayOrder], using the seafood counterpart
  /// of each category. Must list all 16.
  static const List<SeafoodCategory> displayOrder = [
    regulatoryRequiredLanguage,
    speciesIdentity,
    countryOrigin,
    brand,
    processor,
    who,
    farmVesselFishery,
    supplyChainIntermediary,
    strainVariety,
    ageAtHarvest,
    productionMethodFeed,
    animalWelfare,
    medicineAntibioticsChemicals,
    hormones,
    organic,
    qualityHandling,
  ];

  /// The meat category at the same place in the order.
  FATCategory get meatEquivalent =>
      FATCategory.displayOrder[displayOrder.indexOf(this)];

  String get displayName {
    switch (this) {
      case regulatoryRequiredLanguage:   return 'Regulatory Required Language';
      case speciesIdentity:              return 'Species Identity';
      case strainVariety:                return 'Strain / Variety';
      case countryOrigin:                return 'Country / Origin';
      case farmVesselFishery:            return 'Farm / Vessel / Fishery';
      case ageAtHarvest:                 return 'Harvest Timing / Age';
      case processor:                    return 'Processor';
      case who:                          return 'Who (Owner / Parent)';
      case brand:                        return 'Brand';
      case productionMethodFeed:         return 'Feed / Production Method';
      case animalWelfare:                return 'Fish Welfare';
      case medicineAntibioticsChemicals: return 'Medicine / Antibiotics / Chemicals';
      case hormones:                     return 'Hormones';
      case qualityHandling:              return 'Quality, Handling & Additives';
      case organic:                      return 'Organic / Certification';
      case supplyChainIntermediary:      return 'Supply-Chain Intermediaries';
    }
  }

  /// All 16 seafood categories are app-scored, mirroring meat.
  bool get isAppSupported => true;
}

// ─────────────────────────────────────────────
// MARK: - FATResult
// ─────────────────────────────────────────────

class FATResult {
  final String id;
  final String scannedText;
  final DateTime scannedAt;
  final Map<FATCategory, FATCategoryResult> categories;
  final String? detectedEstablishmentNumber;
  final bool estMissing;

  /// True when the product falls under the USDA retail store exemption
  /// (9 CFR 303.1(d)) — cut, ground, or packed in-store, so no establishment
  /// number is required on the package. When true, [estMissing] is false and the
  /// EST-dependent categories (Processor, FSIS required language, Supply-Chain
  /// Intermediary) are reported `notRequired` rather than `missing`.
  final bool retailExempt;

  /// Recognized retailer name, when detected. Null when the exemption was inferred
  /// from in-store preparation language without a named store.
  final String? retailExemptStoreName;

  final bool estSpeciesMismatch;
  final String? estSpeciesMismatchNote;
  final String? speciesClaimMisuseNote;

  /// Foreign (imported) establishment mark read off the label, e.g.
  /// "IT 1937 L" — an imported product carries the producing country's mark
  /// instead of a USDA establishment number. When set, [estMissing] is false:
  /// no USDA number is required on the retail package.
  final String? foreignEstablishment;

  /// Normalized foreign identifier used for the recall lookup ("IT1937L").
  final String? foreignEstablishmentToken;

  /// Country of the foreign establishment, e.g. "Italy".
  final String? foreignCountry;

  /// Keys to try against FSIS's eligible-foreign-establishment dataset, most
  /// specific first (the regional form before the region-free one).
  final List<String> foreignLookupKeys;

  /// True when the scan routed through the Prepared / Multi-Ingredient lane
  /// (stew, pizza, soup…). Per-animal categories are `.notRequired` and the
  /// results screen shows the prepared-food context banner.
  final bool isPreparedFood;

  /// Prepared lane only: true when a USDA legend or EST places the product
  /// under FSIS jurisdiction (the EST names the final assembler). False =
  /// FDA-jurisdiction presumption — no legend or EST is legally required.
  final bool preparedFsisJurisdiction;

  // ── Seafood (populated when productType == seafood) ──
  final ProductType productType;
  final Map<SeafoodCategory, FATCategoryResult> seafoodCategories;
  final bool isSiluriformes;
  final SeafoodProductionMethod? productionMethod;

  /// Seafood v1.1 production-system detail (Cat. 5 line). Null for meat, for
  /// catfish, for scans saved before v1.1, and when nothing on the label says
  /// the fish was farmed or wild.
  final SeafoodProductionSystem? productionSystem;

  /// True when this evaluation superseded an earlier one in the same session —
  /// the user went back (e.g. after finding the EST number on the package)
  /// and added another scan. History marks such records "Revised".
  final bool isRevised;

  /// True when the shopper confirmed, before evaluating, that the photos
  /// show the whole label. Only then is a category with nothing found
  /// reported as "Not disclosed in the sources examined"; otherwise it is
  /// "Not examined" ("Not visible in submitted image"). False for scans
  /// saved before this field existed.
  final bool wholeLabelPhotographed;

  /// Persisted file paths of the photographed label panels (app documents dir),
  /// so a scan re-opened from History still shows its images. Empty when none.
  final List<String> imagePaths;

  FATResult({
    String? id,
    required this.scannedText,
    DateTime? scannedAt,
    required this.categories,
    this.detectedEstablishmentNumber,
    this.estMissing = false,
    this.retailExempt = false,
    this.retailExemptStoreName,
    this.estSpeciesMismatch = false,
    this.estSpeciesMismatchNote,
    this.speciesClaimMisuseNote,
    this.foreignEstablishment,
    this.foreignEstablishmentToken,
    this.foreignCountry,
    this.foreignLookupKeys = const [],
    this.isPreparedFood = false,
    this.preparedFsisJurisdiction = false,
    this.productType = ProductType.meat,
    this.seafoodCategories = const {},
    this.isSiluriformes = false,
    this.productionMethod,
    this.productionSystem,
    this.isRevised = false,
    this.wholeLabelPhotographed = false,
    this.imagePaths = const [],
  })  : id = id ?? DateTime.now().millisecondsSinceEpoch.toString(),
        scannedAt = scannedAt ?? DateTime.now();

  bool get isSeafood => productType == ProductType.seafood;

  /// True when the label carries a foreign establishment mark — an imported
  /// FSIS-regulated product rather than a domestically inspected one.
  bool get isImported => foreignEstablishmentToken != null;

  /// The identifier to run a recall check against: the domestic establishment
  /// number when there is one, otherwise the foreign mark.
  String? get recallLookupToken =>
      detectedEstablishmentNumber ?? foreignEstablishmentToken;

  Iterable<FATCategoryResult> get _activeValues =>
      isSeafood ? seafoodCategories.values : categories.values;

  int get knownCount   => _activeValues.where((r) => r.status == DisclosureStatus.known).length;
  int get partialCount => _activeValues.where((r) => r.status == DisclosureStatus.partial).length;
  int get missingCount => _activeValues.where((r) => r.status == DisclosureStatus.missing).length;

  bool get regulatoryPassed =>
      categories[FATCategory.usdaFsisRequiredLanguage]?.status == DisclosureStatus.known;

  /// 0–100 FAT Score: 70% Disclosure + 30% Credibility.
  /// Cat 1 (Required Basics), Cat 2 (Species — mandatory common/usual name), and
  /// the Processor identifier are scored pass/fail (present = full credit,
  /// absent = 0; no partial). `oshaViolation` /
  /// `epaViolation` apply Cat 7 enforcement penalties against the disclosure
  /// pillar, stacking: EPA −3, OSHA −2. EPA is data-pending at the call site.
  double fatScoreWith({bool oshaViolation = false, bool epaViolation = false}) {
    final allCats = FATCategory.values;
    // Absolute points; the 16 canonical weights sum to exactly 70 (the disclosure
    // pillar). Credibility is the other 30 → 100. Identical to iOS.
    double weightOf(FATCategory c) =>
        c == FATCategory.animalWelfare ? 8.0
        : (c == FATCategory.feed || c == FATCategory.organic) ? 6.0
        : (c == FATCategory.farmRanch || c == FATCategory.medicine) ? 5.0
        : (c == FATCategory.breed || c == FATCategory.brand) ? 3.0
        : c == FATCategory.supplyChainIntermediary ? 2.0
        : 4.0; // Required, Species, Country, Age, Processor, Who, Hormones, Quality
    // All-or-nothing (present-or-absent, no partial credit): the three mandatory
    // disclosures (Required Basics, Species, Processor) plus Breed, Country of
    // Origin, Farm/Ranch, and Age at Slaughter — full credit only for a specific
    // disclosure; vague marketing terms ("family farm", "young") earn 0.
    bool allOrNothing(FATCategory c) =>
        c == FATCategory.usdaFsisRequiredLanguage ||
        c == FATCategory.species ||
        c == FATCategory.processor ||
        c == FATCategory.breed ||
        c == FATCategory.countryOrigin ||
        c == FATCategory.farmRanch ||
        c == FATCategory.ageAtSlaughter ||
        c == FATCategory.who ||
        c == FATCategory.brand;
    // Pillar 1 — Disclosure (70 pts)
    double disclosurePoints = 0;
    double maxDisclosure = 0;
    for (final cat in allCats) {
      final w = weightOf(cat);
      final r = categories[cat];
      // `notRequired` (e.g. a category made structurally unanswerable by the
      // retail exemption) is excluded from BOTH numerator and denominator — the
      // information was never required to travel to the label, so its absence is
      // not a failure. Mirrors seafood scoring and iOS.
      if (r != null && r.status == DisclosureStatus.notRequired) continue;
      maxDisclosure += w;
      if (r == null) continue;
      switch (r.status) {
        case DisclosureStatus.known:    disclosurePoints += w; break;
        case DisclosureStatus.partial:  disclosurePoints += allOrNothing(cat) ? 0 : w * 0.4; break;
        default: break;
      }
    }
    double disclosurePillar =
        maxDisclosure > 0 ? (disclosurePoints / maxDisclosure) * 70 : 0;
    final penalty = (epaViolation ? 3.0 : 0) + (oshaViolation ? 2.0 : 0);
    disclosurePillar = (disclosurePillar - penalty).clamp(0, 70).toDouble();

    // Pillar 2 — Credibility (30 pts)
    final credWeights = categories.values
        .where((r) => r.credibility != null)
        .map((r) => r.credibility!.scoreWeight)
        .toList();
    double credPillar = 0;
    if (credWeights.isNotEmpty) {
      final avg = credWeights.reduce((a, b) => a + b) / credWeights.length;
      credPillar = avg * 30;
    }

    return (disclosurePillar + credPillar).clamp(0, 100).toDouble();
  }

  double get fatScore => fatScoreWith();

  // A–F letter-grade helpers were removed 2026-09: FAT reports a disclosure
  // COUNT ("X of 16"), never a letter grade — iOS dropped grades long ago and
  // nothing in the Android UI called these.

  // ── Seafood FAT Score (mirrors iOS SeafoodScore) ──
  // 70 pts disclosure + 30 pts credibility, scored ONLY over app-supported
  // seafood categories. `.notRequired` excluded from both numerator and
  // denominator. strainVariety capped at 2 pts (mirrors meat breed).

  double get seafoodDisclosurePercent => _seafoodPillars().$1;
  double get seafoodCredibilityPercent => _seafoodPillars().$2;

  (double, double, double) _seafoodPillars(
      {bool oshaViolation = false, bool epaViolation = false}) {
    final scored =
        SeafoodCategory.values.where((c) => c.isAppSupported).toList();
    double maxPossible = 0, earned = 0;
    for (final cat in scored) {
      // Absolute points; the 16 seafood weights sum to exactly 70 (the disclosure
      // pillar), identical to iOS and to the meat model.
      final w = cat == SeafoodCategory.animalWelfare ? 8.0
          : (cat == SeafoodCategory.productionMethodFeed ||
                  cat == SeafoodCategory.organic)
              ? 6.0
          : (cat == SeafoodCategory.farmVesselFishery ||
                  cat == SeafoodCategory.medicineAntibioticsChemicals)
              ? 5.0
          : (cat == SeafoodCategory.strainVariety ||
                  cat == SeafoodCategory.brand)
              ? 3.0
          : cat == SeafoodCategory.supplyChainIntermediary ? 2.0
          : 4.0;
      // All-or-nothing (present-or-absent, no partial credit): the mandatory
      // disclosures (Required Basics, Species Identity, Processor) plus Strain/
      // Variety, Country of Origin, Farm/Vessel/Fishery, and Age/Grow-Out.
      final allOrNothing = cat == SeafoodCategory.regulatoryRequiredLanguage ||
          cat == SeafoodCategory.speciesIdentity ||
          cat == SeafoodCategory.processor ||
          cat == SeafoodCategory.strainVariety ||
          cat == SeafoodCategory.countryOrigin ||
          cat == SeafoodCategory.farmVesselFishery ||
          cat == SeafoodCategory.ageAtHarvest ||
          cat == SeafoodCategory.who ||
          cat == SeafoodCategory.brand;
      switch (seafoodCategories[cat]?.status ?? DisclosureStatus.missing) {
        case DisclosureStatus.known:    maxPossible += w; earned += w; break;
        case DisclosureStatus.partial:  maxPossible += w; earned += allOrNothing ? 0 : w * 0.4; break;
        case DisclosureStatus.missing:  maxPossible += w; break;
        case DisclosureStatus.notRequired: break;
      }
    }
    final disclosurePct = maxPossible > 0 ? (earned / maxPossible).clamp(0, 1).toDouble() : 0.0;

    final disclosed = scored
        .map((c) => seafoodCategories[c])
        .whereType<FATCategoryResult>()
        .where((r) => r.status == DisclosureStatus.known || r.status == DisclosureStatus.partial)
        .toList();
    double credPct = 0;
    if (disclosed.isNotEmpty) {
      double sum = 0;
      for (final d in disclosed) {
        sum += d.credibility?.scoreWeight ?? 0.5;
      }
      credPct = (sum / disclosed.length).clamp(0, 1).toDouble();
    }
    // Enforcement penalties against the Processor disclosure score, stacking:
    // EPA −3, OSHA −2. Floored at 0. (disclosurePct stays raw for the bar.)
    final penalty = (epaViolation ? 3.0 : 0) + (oshaViolation ? 2.0 : 0);
    final disclosurePillarPts = (disclosurePct * 70 - penalty).clamp(0, 70).toDouble();
    final total = (disclosurePillarPts + credPct * 30).clamp(0, 100).toDouble();
    return (disclosurePct, credPct, total);
  }

  int get seafoodFatScore => _seafoodPillars().$3.round();
  int seafoodFatScoreWith({bool oshaViolation = false, bool epaViolation = false}) =>
      _seafoodPillars(oshaViolation: oshaViolation, epaViolation: epaViolation).$3.round();

  String get seafoodGrade {
    final s = seafoodFatScore;
    if (s >= 80) return 'A';
    if (s >= 65) return 'B';
    if (s >= 50) return 'C';
    if (s >= 35) return 'D';
    return 'F';
  }

  Color get seafoodGradeColor {
    switch (seafoodGrade) {
      case 'A': return const Color(0xFF34A853);
      case 'B': return const Color(0xFF64B446);
      case 'C': return const Color(0xFFFBC02D);
      case 'D': return const Color(0xFFEA8600);
      default:  return const Color(0xFFDC2626);
    }
  }
}
