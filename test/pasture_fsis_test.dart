import 'package:flutter_test/flutter_test.dart';
import 'package:fat_app/interpreter/evidence_type.dart';
import 'package:fat_app/interpreter/label_interpreter.dart';
import 'package:fat_app/models/fat_models.dart';

/// "Pasture raised" family (pasture raised / grown, meadow raised, free range,
/// free roaming) on FSIS-inspected labels.
///
/// A raising-environment claim is credited once, under Animal Welfare. It is
/// not also credited under Feed: where the animal lived does not say what it
/// ate. Only a diet claim ("pasture fed", "grassfed") reaches Feed.
///
/// The stored tier still records whether the label is FSIS-inspected
/// (producerAffidavit) or not (labelClaimOnly), so saved scans and the
/// behind-the-scenes index are unchanged — but what is DISPLAYED for either is
/// "Supporting evidence unknown": the App never infers what a producer
/// submitted to FSIS. Mirrors PastureFSISTests.swift.
void main() {
  Map<FATCategory, FATCategoryResult> interp(String t) =>
      LabelInterpreter.interpret(t);

  EvidenceType? evidence(
          Map<FATCategory, FATCategoryResult> c, FATCategory cat) =>
      c[cat]?.evidenceTypeFor(cat);

  const fsisBeef = 'Ground Beef\nPasture Raised\nRaised Without Antibiotics\n'
      'EST. 45029\nProduct of USA';

  test('USDA pasture raised is credited once, under Animal Welfare', () {
    final c = interp(fsisBeef);

    expect(c[FATCategory.feed]?.status, DisclosureStatus.missing);

    expect(c[FATCategory.animalWelfare]?.status, DisclosureStatus.known);
    expect(c[FATCategory.animalWelfare]?.value, 'Raised Outdoors / Pasture Access');
    expect(c[FATCategory.animalWelfare]?.credibility,
        ClaimCredibility.producerAffidavit);
    expect(c[FATCategory.animalWelfare]?.credibilityNote,
        LabelInterpreter.outdoorWelfareFsisNote);
    // No certifier named, so the evidence is unknown; a producer document is
    // never inferred.
    expect(evidence(c, FATCategory.animalWelfare), EvidenceType.unknown);

    expect(c[FATCategory.medicine]?.credibility, ClaimCredibility.producerAffidavit);
    expect(c[FATCategory.medicine]?.credibilityNote,
        LabelInterpreter.fsisLabelApprovalNote);
    expect(evidence(c, FATCategory.medicine), EvidenceType.unknown);
  });

  test('USDA gating changes tier only, not status', () {
    final withEst = interp(fsisBeef);
    final noEst = interp(fsisBeef.replaceAll('EST. 45029', ''));
    for (final cat in FATCategory.values) {
      if (cat == FATCategory.usdaFsisRequiredLanguage ||
          cat == FATCategory.processor) {
        continue;
      }
      expect(withEst[cat]?.status, noEst[cat]?.status, reason: '$cat');
    }
    expect(noEst[FATCategory.feed]?.status, DisclosureStatus.missing);
    expect(noEst[FATCategory.animalWelfare]?.credibility,
        ClaimCredibility.labelClaimOnly);
  });

  test('No EST pasture raised is evidence unknown', () {
    final c = interp('Ground Beef Pasture Raised Product of USA');
    expect(c[FATCategory.feed]?.status, DisclosureStatus.missing);
    expect(c[FATCategory.animalWelfare]?.status, DisclosureStatus.known);
    expect(c[FATCategory.animalWelfare]?.credibility,
        ClaimCredibility.labelClaimOnly);
    expect(evidence(c, FATCategory.animalWelfare), EvidenceType.unknown);
    final alert = LabelInterpreter.pastureAlertNoInspectionMark('pasture raised');
    expect(alert, contains('FAT does not know what evidence was submitted'));
    expect(alert.toLowerCase().contains('affidavit'), isFalse);
  });

  test('Third-party seal keeps third-party tier', () {
    final c = interp('Chicken Breast Pasture Raised Certified Humane P-20540');
    expect(c[FATCategory.feed]?.status, DisclosureStatus.missing);
    expect(c[FATCategory.animalWelfare]?.credibility, ClaimCredibility.verified);
    expect(evidence(c, FATCategory.animalWelfare),
        EvidenceType.independentCertification);
  });

  test('Free range chicken with P-number is credited under welfare only', () {
    final c = interp('Free Range Chicken Breast P-20540');
    expect(c[FATCategory.feed]?.status, DisclosureStatus.missing);
    expect(c[FATCategory.animalWelfare]?.status, DisclosureStatus.known);
    expect(c[FATCategory.animalWelfare]?.credibility,
        ClaimCredibility.producerAffidavit);
    expect(evidence(c, FATCategory.animalWelfare), EvidenceType.unknown);
  });

  test('Inspection legend alone counts as USDA-inspected', () {
    final c = interp(
        'Pork Chops Pasture Raised Inspected and Passed by Department of Agriculture');
    expect(c[FATCategory.feed]?.status, DisclosureStatus.missing);
    expect(c[FATCategory.animalWelfare]?.credibility,
        ClaimCredibility.producerAffidavit);
  });

  test('Uncertified grass fed on inspected label: stored tier unchanged', () {
    final withEst = interp('Grass Fed Ground Beef EST. 45029');
    expect(withEst[FATCategory.feed]?.status, DisclosureStatus.known);
    expect(withEst[FATCategory.feed]?.credibility,
        ClaimCredibility.producerAffidavit);
    expect(evidence(withEst, FATCategory.feed), EvidenceType.unknown);
    final noEst = interp('Grass Fed Ground Beef');
    expect(noEst[FATCategory.feed]?.status, DisclosureStatus.known);
    expect(noEst[FATCategory.feed]?.credibility, ClaimCredibility.labelClaimOnly);
    expect(evidence(noEst, FATCategory.feed), EvidenceType.unknown);
  });

  test('Hormone/antibiotic claims: evidence unknown unless Process Verified', () {
    final plain = interp(
        'Beef Steak No Hormones Administered No Antibiotics Ever EST. 45029');
    expect(plain[FATCategory.hormones]?.status, DisclosureStatus.known);
    expect(plain[FATCategory.hormones]?.credibility,
        ClaimCredibility.producerAffidavit);
    expect(plain[FATCategory.hormones]?.credibilityNote,
        LabelInterpreter.fsisLabelApprovalNote);
    expect(plain[FATCategory.medicine]?.credibility,
        ClaimCredibility.producerAffidavit);
    final pvp = interp('Beef Steak No Hormones Administered USDA Process Verified '
        'Non-Hormone Treated Cattle EST. 45029');
    expect(pvp[FATCategory.hormones]?.status, DisclosureStatus.known);
    expect(pvp[FATCategory.hormones]?.credibility, ClaimCredibility.usdaApproved);
  });

  test('Process Verified pasture claim is credited under Animal Welfare', () {
    final c = interp('Ground Beef Pasture Raised USDA Process Verified EST. 45029');
    expect(c[FATCategory.feed]?.status, DisclosureStatus.missing);
    expect(c[FATCategory.animalWelfare]?.credibility,
        ClaimCredibility.usdaApproved);
    expect(c[FATCategory.animalWelfare]?.credibilityNote,
        LabelInterpreter.pvpBackedClaimNote);
    expect(evidence(c, FATCategory.animalWelfare),
        EvidenceType.usdaProcessVerified);
  });

  test('Pasture fed is a diet claim credited under Feed', () {
    expect(LabelInterpreter.isDietClaim('Pasture Fed'), isTrue);
    expect(LabelInterpreter.isDietClaim('Pasture Raised'), isFalse);
    expect(LabelInterpreter.isDietClaim('Free Range'), isFalse);
    final c = interp('Pasture Fed Ground Beef EST. 45029');
    expect(c[FATCategory.feed]?.status, isNot(DisclosureStatus.missing));
  });

  test('Humanely raised with no certifier: partial, evidence unknown', () {
    final c = interp('Humanely Raised Ground Beef EST. 45029');
    final w = c[FATCategory.animalWelfare]!;
    expect(w.status, DisclosureStatus.partial);
    expect(w.value, 'Humanely Raised');
    expect(w.credibility, ClaimCredibility.labelClaimOnly);
    expect(w.credibilityNote, LabelInterpreter.humanelyRaisedNote);
    expect(evidence(c, FATCategory.animalWelfare), EvidenceType.unknown);
    expect(evidence(c, FATCategory.animalWelfare)!.label,
        'Supporting evidence unknown');
  });

  test('Tier display names: meat vs seafood', () {
    expect(ClaimCredibility.usdaApproved.displayName, 'USDA program');
    expect(ClaimCredibility.usdaApproved.seafoodDisplayName, 'USDA / FDA program');
    expect(ClaimCredibility.producerAffidavit.seafoodDisplayName,
        'Supporting evidence unknown');
    // Stored raw values are unchanged, so saved scans still decode.
    expect(ClaimCredibility.values.map((c) => c.name).toList(),
        ['verified', 'usdaApproved', 'producerAffidavit', 'labelClaimOnly']);
  });

  test('New strings stay neutral and never say "affidavit"', () {
    const banned = ['score', 'grade', 'avoid', 'fails', 'poor', 'hides',
        'conceals', 'refuses', 'unsafe', 'unhealthy', 'affidavit',
        'verified by fat', 'certified by fat', 'endorse'];
    final strings = [
      LabelInterpreter.pastureAlertFsisLabelApproved('pasture raised'),
      LabelInterpreter.pastureAlertNoInspectionMark('pasture raised'),
      LabelInterpreter.outdoorWelfareFsisNote,
      LabelInterpreter.humanelyRaisedNote,
      LabelInterpreter.pvpBackedClaimNote,
      LabelInterpreter.fsisLabelApprovalNote,
    ];
    for (final s in strings) {
      for (final w in banned) {
        expect(RegExp('\\b$w\\b').hasMatch(s.toLowerCase()), isFalse,
            reason: '"$w" in: $s');
      }
    }
  });
}
