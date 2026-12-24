// Appendix F: disclosure statuses, evidence types, certification named on the
// label, ASPCA ShopKind criteria, the pasture / feed split and establishment
// wording. Pure-logic tests for the files under lib/interpreter/ that mirror
// iOS DisclosureStatus / EvidenceType / LabelCertification / ShopKindCriteria /
// PastureFeedSplit / EstablishmentWording.

import 'package:flutter_test/flutter_test.dart';
import 'package:fat_app/interpreter/disclosure_status.dart';
import 'package:fat_app/interpreter/establishment_wording.dart';
import 'package:fat_app/interpreter/evidence_type.dart';
import 'package:fat_app/interpreter/label_certification.dart';
import 'package:fat_app/interpreter/label_interpreter.dart';
import 'package:fat_app/interpreter/pasture_feed_split.dart';
import 'package:fat_app/interpreter/shopkind_criteria.dart';
import 'package:fat_app/models/fat_models.dart';
import 'package:fat_app/services/processor_service.dart';
import 'package:fat_app/services/scan_store.dart';

FATResult _meat(String text, {bool whole = false, String? est}) => FATResult(
      scannedText: text,
      categories: LabelInterpreter.interpret(text),
      detectedEstablishmentNumber: est,
      wholeLabelPhotographed: whole,
    );

void main() {
  // ── Six disclosure statuses ────────────────────────────────────────────
  group('Disclosure status', () {
    test('six statuses with the exact labels', () {
      expect(DisclosureDisplayStatus.values.map((s) => s.label).toList(), [
        'Fully disclosed',
        'Partially disclosed',
        'Not disclosed in the sources examined',
        'Not applicable',
        'Not examined',
        'Conflicting evidence',
      ]);
      expect(DisclosureWording.notVisible, 'Not visible in submitted image');
      expect(DisclosureWording.ratingDisclaimer,
          'Disclosure completeness — not a quality, safety or welfare rating.');
      expect(DisclosureWording.wholeLabelToggle,
          'These photos show the whole label');
    });

    test('missing → Not examined unless the whole label was photographed', () {
      DisclosureDisplayStatus of(DisclosureStatus? s,
              {bool whole = false, bool conflict = false}) =>
          DisclosureStatusResolver.status(
              stored: s, wholeLabelPhotographed: whole, conflicting: conflict);
      expect(of(DisclosureStatus.missing), DisclosureDisplayStatus.notExamined);
      expect(of(null), DisclosureDisplayStatus.notExamined);
      expect(of(DisclosureStatus.missing, whole: true),
          DisclosureDisplayStatus.notDisclosed);
      expect(of(null, whole: true), DisclosureDisplayStatus.notDisclosed);
      expect(of(DisclosureStatus.known), DisclosureDisplayStatus.fullyDisclosed);
      expect(of(DisclosureStatus.partial),
          DisclosureDisplayStatus.partiallyDisclosed);
      expect(of(DisclosureStatus.notRequired),
          DisclosureDisplayStatus.notApplicable);
      expect(of(DisclosureStatus.known, conflict: true),
          DisclosureDisplayStatus.conflictingEvidence);
    });

    test('absent line keeps "not visible" apart from "not on the package"', () {
      expect(
          DisclosureStatusResolver.absentLine(DisclosureDisplayStatus.notExamined),
          'Not visible in submitted image');
      expect(
          DisclosureStatusResolver.absentLine(
              DisclosureDisplayStatus.notDisclosed),
          'Not disclosed in the sources examined');
    });

    test('a result with missing categories and the flag off: Not examined', () {
      final r = _meat('Ground Beef Product of USA EST. 45029', est: '45029');
      expect(r.wholeLabelPhotographed, isFalse);
      final missing = FATCategory.values
          .where((c) =>
              (r.categories[c]?.status ?? DisclosureStatus.missing) ==
              DisclosureStatus.missing)
          .toList();
      expect(missing, isNotEmpty);
      for (final c in missing) {
        final s = r.disclosureStatusFor(c);
        expect(s, DisclosureDisplayStatus.notExamined, reason: '$c');
        expect(s.label, 'Not examined');
        expect(DisclosureStatusResolver.absentLine(s),
            'Not visible in submitted image');
      }
      expect(r.absentText, 'Not visible in submitted image');
      expect(r.disclosureTally.count(DisclosureDisplayStatus.notDisclosed), 0);
    });

    test('the same result with the flag on: Not disclosed in the sources', () {
      const text = 'Ground Beef Product of USA EST. 45029';
      final off = _meat(text, est: '45029');
      final on = _meat(text, est: '45029', whole: true);
      expect(on.absentText, 'Not disclosed in the sources examined');
      expect(on.disclosureTally.count(DisclosureDisplayStatus.notExamined), 0);
      expect(on.disclosureTally.count(DisclosureDisplayStatus.notDisclosed),
          off.disclosureTally.count(DisclosureDisplayStatus.notExamined));
      // The stored statuses and counts do not move.
      expect(on.knownCount, off.knownCount);
      expect(on.missingCount, off.missingCount);
      expect(on.fatScore, off.fatScore);
    });

    test('headline counts fully disclosed, caption never says "of 16"', () {
      const text = 'Ground Beef Product of USA EST. 45029';
      final off = _meat(text, est: '45029');
      final on = _meat(text, est: '45029', whole: true);
      final t = off.disclosureTally;
      expect(t.fullyDisclosed, off.knownCount);
      expect(t.examined, off.knownCount + off.partialCount);
      expect(t.headline, DisclosureWording.headline(off.knownCount));
      expect(t.caption, DisclosureWording.caption(t.examined));
      expect(t.summaryLine.contains('of 16'), isFalse);
      // Whole label photographed: the missing categories were examined too.
      expect(on.disclosureTally.examined,
          on.knownCount + on.partialCount + on.missingCount);
      expect(on.disclosureTally.caption, endsWith('that apply to this product'));
      // Not-applicable categories never count as examined.
      final tally = DisclosureStatusResolver.tally(const [
        DisclosureDisplayStatus.fullyDisclosed,
        DisclosureDisplayStatus.notApplicable,
        DisclosureDisplayStatus.notExamined,
        DisclosureDisplayStatus.partiallyDisclosed,
        DisclosureDisplayStatus.conflictingEvidence,
        DisclosureDisplayStatus.notDisclosed,
      ]);
      expect(tally.headline, '1 category fully disclosed');
      expect(tally.caption, 'of the 4 categories that apply to this product');
      expect(tally.accessibilitySummary,
          contains(DisclosureWording.ratingDisclaimer));
    });

    test('conflicting evidence: label vs public record', () {
      const text = 'Ground Beef EST. 45029';
      final cats = LabelInterpreter.interpret(text);
      final r = FATResult(
          scannedText: text,
          categories: cats,
          detectedEstablishmentNumber: '45029',
          estSpeciesMismatch: true,
          estSpeciesMismatchNote: 'x');
      expect(r.conflictingCategories, {FATCategory.processor});
      expect(r.disclosureStatusFor(FATCategory.processor),
          DisclosureDisplayStatus.conflictingEvidence);
      expect(r.disclosureTally.count(DisclosureDisplayStatus.conflictingEvidence),
          1);
    });

    test('whole-label flag survives a save and defaults to false on old records',
        () {
      final store = ScanStore.instance;
      final on = _meat('Ground Beef EST. 45029', est: '45029', whole: true);
      final map = store.debugResultToMap(on);
      expect(map['wholeLabelPhotographed'], isTrue);
      expect(store.debugResultFromMap(map).wholeLabelPhotographed, isTrue);
      // A record saved before the field existed.
      final old = Map<String, dynamic>.from(map)..remove('wholeLabelPhotographed');
      final decoded = store.debugResultFromMap(old);
      expect(decoded.wholeLabelPhotographed, isFalse);
      expect(decoded.knownCount, on.knownCount);
      // A malformed value does not break decoding.
      final odd = Map<String, dynamic>.from(map)
        ..['wholeLabelPhotographed'] = 'yes';
      expect(store.debugResultFromMap(odd).wholeLabelPhotographed, isFalse);
    });

    test('stored status and credibility names are unchanged', () {
      expect(DisclosureStatus.values.map((s) => s.name).toList(),
          ['known', 'partial', 'missing', 'notRequired']);
      expect(ClaimCredibility.values.map((s) => s.name).toList(),
          ['verified', 'usdaApproved', 'producerAffidavit', 'labelClaimOnly']);
    });
  });

  // ── Five evidence types ────────────────────────────────────────────────
  group('Evidence type', () {
    test('five types with the exact labels, and no ranking', () {
      expect(EvidenceType.values.map((t) => t.label).toList(), [
        'Independent certification against identified standards',
        'USDA AMS Process Verified, against specified process points',
        'FSIS label approval based on submitted documentation',
        'Producer statement',
        'Supporting evidence unknown',
      ]);
      expect(EvidenceType.notARanking,
          'These are types of evidence, not a ranking. FAT does not verify what happens on a farm.');
    });

    test('"FSIS label approval" is never assigned automatically', () {
      for (final cred in ClaimCredibility.values) {
        for (final raising in [true, false]) {
          for (final text in [
            '',
            'USDA Process Verified',
            'USDA approved label',
            'FSIS label approval',
            'Certified Humane',
          ]) {
            expect(
                EvidenceType.from(
                    credibility: cred, raisingClaim: raising, text: text),
                isNot(EvidenceType.fsisLabelApproval),
                reason: '$cred $raising "$text"');
          }
        }
      }
      // …and no label text the interpreter reads produces it either.
      for (final text in [
        'Ground Beef Pasture Raised Raised Without Antibiotics EST. 45029',
        'Chicken Breast No Antibiotics Ever USDA Process Verified P-7091',
        'Grass Fed Ground Beef EST. 45029 No Hormones Administered',
        'Free Range Chicken Certified Humane P-20540 USDA Organic',
      ]) {
        final c = LabelInterpreter.interpret(text);
        for (final cat in FATCategory.values) {
          expect(c[cat]?.evidenceTypeFor(cat),
              isNot(EvidenceType.fsisLabelApproval), reason: '$text / $cat');
        }
      }
    });

    test('mapping from the stored tier', () {
      EvidenceType? of(ClaimCredibility? c, bool raising, [String t = '']) =>
          EvidenceType.from(credibility: c, raisingClaim: raising, text: t);
      expect(of(null, true), isNull);
      expect(of(ClaimCredibility.verified, true, 'Certified Humane'),
          EvidenceType.independentCertification);
      // A USDA quality grade is not a certification of how the animal was raised.
      expect(of(ClaimCredibility.verified, false, 'USDA Prime'), isNull);
      expect(
          of(ClaimCredibility.usdaApproved, true,
              'No Antibiotics Ever USDA Process Verified'),
          EvidenceType.usdaProcessVerified);
      expect(of(ClaimCredibility.usdaApproved, true, 'USDA graded'), isNull);
      // A producer document is never inferred from an approved label.
      expect(of(ClaimCredibility.producerAffidavit, true), EvidenceType.unknown);
      expect(of(ClaimCredibility.producerAffidavit, false), EvidenceType.unknown);
      expect(of(ClaimCredibility.labelClaimOnly, true), EvidenceType.unknown);
      expect(of(ClaimCredibility.labelClaimOnly, false),
          EvidenceType.producerStatement);
    });

    test('"humanely raised" with no certifier: Supporting evidence unknown', () {
      final c = LabelInterpreter.interpret('Humanely Raised Chicken Breast P-7091');
      final w = c[FATCategory.animalWelfare]!;
      expect(w.status, DisclosureStatus.partial);
      expect(w.value, 'Humanely Raised');
      expect(w.credibility, ClaimCredibility.labelClaimOnly);
      final e = w.evidenceTypeFor(FATCategory.animalWelfare);
      expect(e, EvidenceType.unknown);
      expect(e!.label, 'Supporting evidence unknown');
      expect(e.shortLabel, 'Supporting evidence unknown');
      expect(w.credibilityNote!.toLowerCase().contains('affidavit'), isFalse);
    });

    test('a category with nothing found shows no evidence type', () {
      final c = LabelInterpreter.interpret('Ground Beef');
      expect(
          (c[FATCategory.feed] ?? FATCategoryResult.missing)
              .evidenceTypeFor(FATCategory.feed),
          isNull);
    });

    test('tier names no longer say verified / audited / affidavit', () {
      final strings = <String>[
        for (final c in ClaimCredibility.values) ...[
          c.displayName,
          c.seafoodDisplayName,
          c.explanation,
        ],
        for (final t in EvidenceType.values) ...[
          t.label,
          t.shortLabel,
          t.explanation,
        ],
        for (final s in DisclosureDisplayStatus.values) ...[
          s.label,
          s.explanation,
        ],
        EvidenceType.notARanking,
        DisclosureWording.wholeLabelHelp,
      ];
      for (final s in strings) {
        final t = s.toLowerCase();
        expect(t.contains('affidavit'), isFalse, reason: s);
        expect(t.contains('endors'), isFalse, reason: s);
        expect(t.contains('verified by fat'), isFalse, reason: s);
        expect(t.contains('certified by fat'), isFalse, reason: s);
        expect(t.contains('confirmed'), isFalse, reason: s);
      }
      expect(ClaimCredibility.verified.displayName, 'Independent certification');
      expect(ClaimCredibility.usdaApproved.displayName, 'USDA program');
      expect(ClaimCredibility.producerAffidavit.displayName,
          'Supporting evidence unknown');
      expect(ClaimCredibility.labelClaimOnly.displayName, 'Producer statement');
    });
  });

  // ── Certification named on the label ───────────────────────────────────
  group('Label certification', () {
    List<LabelCertification> detect(String t) =>
        LabelCertificationDetector.detect(t);

    test('names, tiers and steps are read from the label', () {
      expect(detect('Animal Welfare Approved chicken'),
          [const LabelCertification(CertificationProgram.animalWelfareApproved)]);
      expect(detect('Global Animal Partnership Step 4'), [
        const LabelCertification(CertificationProgram.globalAnimalPartnership,
            tier: 'Step 4')
      ]);
      expect(detect('G.A.P. Animal Welfare Certified STEP 5+').single.tier,
          'Step 5+');
      expect(detect('Global Animal Partnership').single.tier, isNull);
      expect(detect('Certified Humane Pasture-Raised').single.tier,
          'Pasture Raised');
      expect(detect('Certified Humane Free Range').single.tier, 'Free Range');
      expect(detect('Certified Humane').single.tier, isNull);
      expect(detect('Regenerative Organic Certified Bronze').single.tier, 'Bronze');
      expect(detect('Regenerative Organic Certified').single.tier, isNull);
      expect(detect('American Humane Certified').single.program,
          CertificationProgram.americanHumaneCertified);
      expect(detect('Ground Beef Product of USA'), isEmpty);
    });

    test('display, tier flag and evidence source', () {
      const gap = LabelCertification(
          CertificationProgram.globalAnimalPartnership,
          tier: 'Step 4');
      expect(gap.display, 'Global Animal Partnership — Step 4');
      expect(gap.hasTiers, isTrue);
      expect(gap.source.line, 'Evidence source: Label');
      expect(EvidenceSource.publicRecord.line, 'Evidence source: Public record');
      expect(
          const LabelCertification(CertificationProgram.animalWelfareApproved)
              .hasTiers,
          isFalse);
      expect(LabelCertificationDetector.sourceNote.contains('has not checked'),
          isTrue);
    });
  });

  // ── ASPCA ShopKind ─────────────────────────────────────────────────────
  group('ShopKind', () {
    ShopKindMatch? match(String species, String label) => ShopKindCriteria.match(
          species: species,
          certifications: LabelCertificationDetector.detect(label),
          namesBetterChickenProject:
              LabelCertificationDetector.namesBetterChickenProject(label),
        );

    test('Best Choice: chicken + AWA / GAP Step 4, 5, 5+ / ROC bronze', () {
      for (final label in [
        'Animal Welfare Approved',
        'Global Animal Partnership Step 4',
        'Global Animal Partnership Step 5',
        'Global Animal Partnership Step 5+',
        'Regenerative Organic Certified Bronze',
      ]) {
        expect(match('Chicken', label)?.tier, ShopKindTier.bestChoice,
            reason: label);
      }
      expect(ShopKindTier.bestChoice.rawValue, 'Best Choice');
    });

    test('Second-Best Choice: chicken + GAP Step 3 + Better Chicken Project', () {
      final m = match('Chicken',
          'Global Animal Partnership Step 3 Better Chicken Project');
      expect(m?.tier, ShopKindTier.secondBestChoice);
      expect(ShopKindTier.secondBestChoice.rawValue, 'Second-Best Choice');
      expect(m!.line,
          'The label names Global Animal Partnership — Step 3 with the Better Chicken Project label. For chicken, ASPCA ShopKind lists that under “Second-Best Choice”.');
    });

    test('otherwise no tier is stated', () {
      // Right certification, wrong species.
      for (final species in ['Beef', 'Pork', 'Turkey', 'Chicken, Pork']) {
        expect(match(species, 'Animal Welfare Approved'), isNull,
            reason: species);
        expect(match(species, 'Global Animal Partnership Step 5+'), isNull,
            reason: species);
      }
      expect(
          ShopKindCriteria.match(
              species: null,
              certifications:
                  LabelCertificationDetector.detect('Animal Welfare Approved'),
              namesBetterChickenProject: false),
          isNull);
      // Chicken, but no matching certification or step.
      for (final label in [
        '',
        'Global Animal Partnership',
        'Global Animal Partnership Step 1',
        'Global Animal Partnership Step 2',
        'Global Animal Partnership Step 3', // no Better Chicken Project label
        'Better Chicken Project', // no GAP step
        'Global Animal Partnership Step 2 Better Chicken Project',
        'Certified Humane',
        'Certified Humane Pasture Raised',
        'USDA Organic',
        'American Humane Certified',
        'Regenerative Organic Certified',
        'Regenerative Organic Certified Silver',
        'Regenerative Organic Certified Gold',
        'Humanely Raised Free Range',
      ]) {
        expect(match('Chicken', label), isNull, reason: label);
      }
    });

    test('criteria wording, link and read date', () {
      expect(ShopKindCriteria.criteriaUrl,
          'https://www.aspca.org/shopkind/guide/products');
      expect(ShopKindCriteria.readLine,
          'As published by the ASPCA; read by FAT on November 19, 2026.');
      expect(ShopKindCriteria.bestChoice, [
        'Animal Welfare Approved',
        'Global Animal Partnership Steps 4, 5 and 5+',
        'Regenerative Organic Certified (bronze)',
      ]);
      expect(ShopKindCriteria.secondBestChoice, [
        'Global Animal Partnership Step 3 with the Better Chicken Project label',
      ]);
      for (final s in [
        ShopKindCriteria.intro,
        ShopKindCriteria.notFAT,
        ShopKindCriteria.noMatchLine,
        ShopKindCriteria.matchCaveat,
        ShopKindCriteria.checkLive,
        ...ShopKindCriteria.bestChoice,
        ...ShopKindCriteria.secondBestChoice,
      ]) {
        expect(s.toLowerCase().contains('endors'), isFalse, reason: s);
      }
    });
  });

  // ── Pasture and feed ───────────────────────────────────────────────────
  group('Pasture and feed split', () {
    test('where the animal lived is kept apart from what it ate', () {
      final s = PastureFeedSplit.detect(
          'Pasture-Raised Chicken\nFree Range\nVegetarian Fed');
      expect(s.raisingEnvironment, ['Pasture-raised', 'Free-range']);
      expect(s.diet, ['Vegetarian-fed']);
      expect(s.hasFindings, isTrue);
      expect(PastureFeedSplit.detect('Ground Beef').hasFindings, isFalse);
      final grass = PastureFeedSplit.detect('100% Grass-Fed Beef');
      expect(grass.raisingEnvironment, isEmpty);
      expect(grass.diet, ['Grass-fed']);
    });

    test('environment vs diet wording', () {
      expect(PastureFeedSplit.isRaisingEnvironmentClaim('Pasture Raised'), isTrue);
      expect(PastureFeedSplit.isRaisingEnvironmentClaim('Free-Range'), isTrue);
      expect(PastureFeedSplit.isRaisingEnvironmentClaim('Grass Fed'), isFalse);
      expect(LabelInterpreter.isDietClaim('pasture fed'), isTrue);
      expect(LabelInterpreter.isDietClaim('Grassfed'), isTrue);
      expect(LabelInterpreter.isDietClaim('grass fed'), isTrue);
      expect(LabelInterpreter.isDietClaim('pasture raised'), isFalse);
    });

    test('raising-environment claims are credited only under Animal Welfare', () {
      for (final text in [
        'Pasture Raised Chicken P-7091',
        'Free Range Chicken Breast P-20540',
        'Pork Chops Pasture Raised EST. 45029',
      ]) {
        final c = LabelInterpreter.interpret(text);
        expect(c[FATCategory.feed]?.status ?? DisclosureStatus.missing,
            DisclosureStatus.missing, reason: text);
        expect(c[FATCategory.animalWelfare]?.status, DisclosureStatus.known,
            reason: text);
      }
      // A diet claim still reaches Feed.
      final grass = LabelInterpreter.interpret('Grass Fed Ground Beef EST. 45029');
      expect(grass[FATCategory.feed]?.status, DisclosureStatus.known);
    });
  });

  // ── Establishment wording ──────────────────────────────────────────────
  group('Establishment wording', () {
    test('what the number means, link wording', () {
      expect(EstablishmentWording.whatTheNumberMeans,
          'Identifies the plant that produced this package. That may be a further-processing or packing plant, not the slaughter plant.');
      expect(EstablishmentWording.recordsLink,
          'Public records FAT has matched to this plant');
    });

    test('data-refresh date line', () {
      expect(EstablishmentWording.refreshedLine('December 8, 2026'),
          'Data last refreshed: December 8, 2026');
      expect(EstablishmentWording.refreshedLine(null),
          EstablishmentWording.refreshUnknown);
      expect(EstablishmentWording.refreshedLine(''),
          EstablishmentWording.refreshUnknown);
      expect(
          EstablishmentWording.refreshDate(
              json: {'last_updated': '2026-12-08T10:00:00Z'}),
          'December 8, 2026');
      expect(
          EstablishmentWording.refreshDate(json: {
            'meta': {'as_of': '2026-01-31'}
          }),
          'January 31, 2026');
      // No date in the record: the file's HTTP Last-Modified date.
      expect(
          EstablishmentWording.refreshDate(
              json: const {},
              lastModifiedHeader: 'Tue, 08 Dec 2026 16:53:29 GMT'),
          'December 8, 2026');
      expect(EstablishmentWording.refreshDate(json: const {}), isNull);
      expect(EstablishmentWording.displayDateFromIsoPrefix('2026-02-30'), isNull);
      expect(EstablishmentWording.displayDateFromIsoPrefix('soon'), isNull);
      expect(EstablishmentWording.displayDateFromHttpDate('yesterday'), isNull);
    });

    test('the processor record carries the refresh date', () {
      final rec = ProcessorRecord.fromJson(
          {'name': 'Example Packing', 'last_updated': '2026-11-02'},
          digits: '45029');
      expect(rec.dataRefreshed, 'November 2, 2026');
      final viaHeader = ProcessorRecord.fromJson({'name': 'Example Packing'},
          digits: '45029',
          lastModifiedHeader: 'Mon, 02 Nov 2026 08:00:00 GMT');
      expect(viaHeader.dataRefreshed, 'November 2, 2026');
      expect(
          ProcessorRecord.fromJson({'name': 'Example Packing'}, digits: '45029')
              .dataRefreshed,
          isNull);
    });
  });
}
