// Evidence supporting a claim (Appendix F, screen F.3).
//
// Five TYPES of evidence. They describe what stands behind a claim; they are
// not a ranking, a ladder or a score, and no weight is shown for them.
//
// The App never infers what a producer submitted to FSIS. A raising claim with
// no certifier named on the label is "Supporting evidence unknown". "FSIS label
// approval based on submitted documentation" is assigned only when a source the
// App examined says so — the mapping below never assigns it.
//
// Mirrors iOS EvidenceType.swift; identical strings.

import '../models/fat_models.dart';
import 'meter_card_text.dart';

enum EvidenceType {
  independentCertification,
  usdaProcessVerified,
  fsisLabelApproval,
  producerStatement,
  unknown;

  String get label {
    switch (this) {
      case independentCertification: return 'Independent certification against identified standards';
      case usdaProcessVerified:      return 'USDA AMS Process Verified, against specified process points';
      case fsisLabelApproval:        return 'FSIS label approval based on submitted documentation';
      case producerStatement:        return 'Producer statement';
      case unknown:                  return 'Supporting evidence unknown';
    }
  }

  /// Short form for pills and share text.
  String get shortLabel {
    switch (this) {
      case independentCertification: return 'Independent certification';
      case usdaProcessVerified:      return 'USDA AMS Process Verified';
      case fsisLabelApproval:        return 'FSIS label approval';
      case producerStatement:        return 'Producer statement';
      case unknown:                  return 'Supporting evidence unknown';
    }
  }

  String get explanation {
    switch (this) {
      case independentCertification:
        return 'A certifier that is not the producer audits against its own published standards. '
            'The label names the certifier. What is covered depends on that certifier’s standards.';
      case usdaProcessVerified:
        return 'USDA’s Agricultural Marketing Service audits the company against process points the '
            'company itself specified. The points differ from company to company.';
      case fsisLabelApproval:
        return 'USDA’s Food Safety and Inspection Service approved the label wording after reviewing '
            'documents the producer submitted. FSIS reviews documents; it does not visit the farm.';
      case producerStatement:
        return 'The producer says so on the label. FAT found no certifier or program named with it.';
      case unknown:
        return 'The label makes the claim, but FAT does not know what evidence, if any, was '
            'submitted or checked for it.';
    }
  }

  static const String processVerifiedUrl =
      'https://www.ams.usda.gov/services/auditing/process-verified-program';

  static const String notARanking =
      'These are types of evidence, not a ranking. FAT does not verify what happens on a farm.';

  /// Stored tier → evidence type.
  ///
  /// - [raisingClaim]: the category carries a how-the-animal-was-raised claim
  ///   (feed, welfare, antibiotics, hormones, organic). For those, a claim with
  ///   no certifier is "unknown" — FAT does not know what was submitted to
  ///   FSIS. For other categories (a farm name, a brand statement) it is a
  ///   producer statement.
  /// - Returns null when none of the five types describes the item (a USDA
  ///   grade, a required class name, a permit number); the row then shows its
  ///   note without an evidence chip.
  static EvidenceType? from({
    required ClaimCredibility? credibility,
    required bool raisingClaim,
    required String text,
  }) {
    if (credibility == null) return null;
    final t = text.toLowerCase();
    switch (credibility) {
      case ClaimCredibility.verified:
        // A USDA quality grade is assigned by USDA graders; it is not a
        // certification of how the animal was raised.
        if (t.startsWith('usda prime') ||
            t.startsWith('usda choice') ||
            t.startsWith('usda select')) {
          return null;
        }
        return EvidenceType.independentCertification;
      case ClaimCredibility.usdaApproved:
        return t.contains('process verified')
            ? EvidenceType.usdaProcessVerified
            : null;
      case ClaimCredibility.producerAffidavit:
        return EvidenceType.unknown;
      case ClaimCredibility.labelClaimOnly:
        return raisingClaim ? EvidenceType.unknown : EvidenceType.producerStatement;
    }
  }
}

/// Meat categories that carry how-the-animal-was-raised claims.
const Set<FATCategory> raisingClaimCategories = {
  FATCategory.feed,
  FATCategory.animalWelfare,
  FATCategory.medicine,
  FATCategory.hormones,
  FATCategory.organic,
};

extension FATCategoryResultEvidence on FATCategoryResult {
  bool get _disclosed =>
      status == DisclosureStatus.known || status == DisclosureStatus.partial;

  String get _evidenceText =>
      [value, credibilityNote].whereType<String>().join(' ');

  EvidenceType? evidenceTypeFor(FATCategory category) {
    if (!_disclosed) return null;
    return EvidenceType.from(
      credibility: displayCredibility,
      raisingClaim: raisingClaimCategories.contains(category),
      text: _evidenceText,
    );
  }

  EvidenceType? seafoodEvidenceTypeFor(SeafoodCategory category) {
    if (!_disclosed) return null;
    return EvidenceType.from(
      credibility: credibility,
      raisingClaim: MeterCardText.sourcingCategories.contains(category),
      text: _evidenceText,
    );
  }
}
