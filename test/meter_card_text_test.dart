// Meter-card text: not-applicable reason, raising-claim pill, and the
// prepared-lane ingredient-statement line. Mirrors iOS
// FATAppMVP2Tests/MeterCardTextTests.swift — strings must stay identical.
import 'package:flutter_test/flutter_test.dart';
import 'package:fat_app/interpreter/label_interpreter.dart';
import 'package:fat_app/interpreter/meter_card_text.dart';
import 'package:fat_app/interpreter/prepared_food.dart';
import 'package:fat_app/interpreter/seafood_interpreter.dart';
import 'package:fat_app/models/fat_models.dart';

/// Same meat-lane steps as ScanScreen: interpret → prepared transform.
({Map<FATCategory, FATCategoryResult> cats, bool prepared}) _evaluate(
    String text) {
  var cats = LabelInterpreter.interpret(text);
  final est = LabelInterpreter.extractEstablishmentNumber(text.toLowerCase());
  final ctx = PreparedFoodDetector.detect(text);
  if (ctx.isPrepared) {
    cats = PreparedFoodDetector.apply(cats, ctx,
        fsisJurisdiction:
            est != null || PreparedFoodDetector.hasFsisLegend(text));
  }
  return (cats: cats, prepared: ctx.isPrepared);
}

int _count(Map<FATCategory, FATCategoryResult> c, DisclosureStatus s) =>
    c.values.where((r) => r.status == s).length;

void main() {
  // Prepared item WITH an establishment number (not a store cut).
  const smithfieldPrepared = '''
SMITHFIELD PORK FRIED RICE SKILLET MEAL
INGREDIENTS: COOKED RICE, PORK, CARROTS, PEAS, SOY SAUCE, ONION, SALT
U.S. INSPECTED AND PASSED BY DEPARTMENT OF AGRICULTURE EST. M34835+P34835+V34835
SMITHFIELD PACKAGED MEATS CORP., KANSAS CITY, MO
''';

  // Breaded chicken bites with an ingredients statement and an EST.
  const chickenBites = '''
PERDUE POWERED BREADED CHICKEN BITES
INGREDIENTS: CHICKEN BREAST WITH RIB MEAT, WATER, WHEAT FLOUR, YELLOW CORN FLOUR,
SALT, BREADING SET IN VEGETABLE OIL
INSPECTED FOR WHOLESOMENESS BY U.S. DEPARTMENT OF AGRICULTURE P-33944
''';

  // Prepared front panel only — no ingredients statement photographed.
  const stewFrontOnly = '''
BEEF STEW WITH POTATOES AND CARROTS
U.S. INSPECTED AND PASSED BY DEPARTMENT OF AGRICULTURE EST. 199
''';

  // In-store Kroger scale label.
  const krogerStoreCut = '''
KROGER
80% LEAN 20% FAT GROUND BEEF
GROUND IN STORE
PACKED ON 09/12 SELL BY 09/15
\$/LB 5.99 TOTAL PRICE 8.43
2 01234 56789 0
''';

  group('not-applicable reason', () {
    test('prepared food with an EST never says "retail exemption"', () {
      final r = _evaluate(smithfieldPrepared);
      expect(r.prepared, isTrue);
      expect(LabelInterpreter.extractEstablishmentNumber(
              smithfieldPrepared.toLowerCase()),
          isNotNull);
      final n = _count(r.cats, DisclosureStatus.notRequired);
      expect(n, greaterThan(0));
      final line = MeterCardText.notApplicableLine(r.cats)!;
      expect(line, isNot(contains('retail exemption')));
      expect(line,
          '$n not applicable — prepared / multi-ingredient food: no U.S. labeling rule requires these details for ingredient meat');
    });

    test('prepared poultry (intermediary note rides with the lane)', () {
      final r = _evaluate(chickenBites);
      expect(r.prepared, isTrue);
      final line = MeterCardText.notApplicableLine(r.cats)!;
      expect(line, isNot(contains('retail exemption')));
      expect(line, contains('prepared / multi-ingredient food'));
    });

    test('store cut keeps the retail-exemption wording', () {
      final r = _evaluate(krogerStoreCut);
      expect(r.prepared, isFalse);
      final n = _count(r.cats, DisclosureStatus.notRequired);
      expect(MeterCardText.notApplicableLine(r.cats),
          '$n not applicable — retail exemption (no establishment number is required on an in-store cut)');
    });

    test('neither lane → neutral line; none → null', () {
      final cats = LabelInterpreter.interpret(
          'PERDUE BONELESS SKINLESS CHICKEN BREAST P-33944 '
          'INSPECTED FOR WHOLESOMENESS BY U.S. DEPARTMENT OF AGRICULTURE');
      final n = _count(cats, DisclosureStatus.notRequired);
      expect(n, 1);
      expect(MeterCardText.notApplicableLine(cats),
          '1 not applicable (see each category)');
      expect(
          MeterCardText.notApplicableLine({
            FATCategory.species: const FATCategoryResult(
                status: DisclosureStatus.known, value: 'Beef'),
          }),
          isNull);
    });

    test('both lanes → neutral line', () {
      final cats = {
        FATCategory.processor: const FATCategoryResult(
            status: DisclosureStatus.notRequired,
            value: 'Cut, ground, or packed in-store under the USDA retail exemption '
                '(9 CFR 303.1(d)). A store operating within the exemption is not an '
                'official establishment and has no establishment number to display, so '
                'this disclosure is structurally unanswerable at the point of sale — a '
                'gap in the regulatory design, not a failure by the store.'),
        FATCategory.feed: const FATCategoryResult(
            status: DisclosureStatus.notRequired,
            value: PreparedFoodDetector.gapNote),
      };
      expect(MeterCardText.notApplicableLine(cats),
          '2 not applicable (see each category)');
    });
  });

  group('raising-claim pill', () {
    test('no raising claims', () {
      final cats = LabelInterpreter.interpret(
          'USDA CHOICE BEEF RIBEYE STEAK EST. 245C');
      expect(MeterCardText.claimPillText(cats),
          'No raising claims on this label (such as organic, grass-fed or no antibiotics)');
      expect(MeterCardText.strongestClaimTier(cats), isNull);
    });

    test('one PVP-backed claim names the claim and tier', () {
      final cats = LabelInterpreter.interpret(
          'PERDUE CHICKEN BREAST NO ANTIBIOTICS EVER USDA PROCESS VERIFIED P-33944');
      expect(MeterCardText.claimPillText(cats),
          '1 raising claim: "No Antibiotics Ever" — USDA AMS Process Verified');
      expect(MeterCardText.strongestClaimTier(cats),
          ClaimCredibility.usdaApproved);
    });

    test('statutory hormone statement is not a raising claim', () {
      final cats = LabelInterpreter.interpret(
          'CHICKEN BREAST FEDERAL REGULATIONS PROHIBIT THE USE OF HORMONES IN POULTRY P-33944');
      expect(MeterCardText.claimPillText(cats),
          'No raising claims on this label (such as organic, grass-fed or no antibiotics)');
    });

    test('several claims: two names, +N more, mixed verification', () {
      final cats = {
        FATCategory.feed: const FATCategoryResult(
            status: DisclosureStatus.known,
            value: 'Grass Fed (100% forage)',
            credibility: ClaimCredibility.producerAffidavit),
        FATCategory.animalWelfare: const FATCategoryResult(
            status: DisclosureStatus.known,
            value: 'Certified Humane',
            credibility: ClaimCredibility.verified),
        FATCategory.medicine: const FATCategoryResult(
            status: DisclosureStatus.known,
            value: 'No Antibiotics Ever',
            credibility: ClaimCredibility.producerAffidavit),
        FATCategory.qualityPalatability: const FATCategoryResult(
            status: DisclosureStatus.known,
            value: 'USDA Choice',
            credibility: ClaimCredibility.usdaApproved),
      };
      expect(MeterCardText.claimPillText(cats),
          '3 raising claims: "Grass Fed", "Certified Humane" +1 more — mixed evidence types');
      expect(MeterCardText.strongestClaimTier(cats), ClaimCredibility.verified);
    });

    test('two claims in one tier name the tier', () {
      final cats = {
        FATCategory.medicine: const FATCategoryResult(
            status: DisclosureStatus.known,
            value: 'No Antibiotics Ever',
            credibility: ClaimCredibility.producerAffidavit),
        FATCategory.hormones: const FATCategoryResult(
            status: DisclosureStatus.known,
            value: 'No Hormones Administered',
            credibility: ClaimCredibility.producerAffidavit),
      };
      expect(MeterCardText.claimPillText(cats),
          '2 raising claims: "No Antibiotics Ever", "No Hormones Administered" — Supporting evidence unknown');
    });
  });

  group('ingredient-statement line', () {
    test('prepared with INGREDIENTS lists the lane species; count unchanged',
        () {
      final r = _evaluate(chickenBites);
      final before = (
        _count(r.cats, DisclosureStatus.known),
        _count(r.cats, DisclosureStatus.notRequired),
      );
      expect(
          MeterCardText.ingredientStatementLine(
              isPreparedFood: r.prepared, scannedText: chickenBites),
          'Ingredient statement: on the label — lists: chicken');
      final after = _evaluate(chickenBites);
      expect((
        _count(after.cats, DisclosureStatus.known),
        _count(after.cats, DisclosureStatus.notRequired),
      ), before);
    });

    test('prepared without INGREDIENTS shows neutral not-found wording; '
        'count unchanged', () {
      final r = _evaluate(stewFrontOnly);
      expect(r.prepared, isTrue);
      final known = _count(r.cats, DisclosureStatus.known);
      final na = _count(r.cats, DisclosureStatus.notRequired);
      expect(
          MeterCardText.ingredientStatementLine(
              isPreparedFood: r.prepared, scannedText: stewFrontOnly),
          "Ingredient statement: not found in the photos (it may be on a panel you didn't photograph)");
      final again = _evaluate(stewFrontOnly);
      expect(_count(again.cats, DisclosureStatus.known), known);
      expect(_count(again.cats, DisclosureStatus.notRequired), na);
    });

    test('OCR-tolerant spelling is found; lane gate is unchanged', () {
      const ocr = 'BEEF STEW INGREDlENTS: BEEF, WATER';
      expect(PreparedFoodDetector.hasIngredientStatement(ocr), isTrue);
      expect(PreparedFoodDetector.detect(ocr).signals,
          isNot(contains('ingredient-statement')));
    });

    test('not on the prepared lane → no line', () {
      expect(
          MeterCardText.ingredientStatementLine(
              isPreparedFood: false,
              scannedText: 'INGREDIENTS: PORK, WATER, SALT'),
          isNull);
    });
  });

  group('Seafood sourcing-claim pill', () {
    const mscSalmon = '''
WILD ALASKA SOCKEYE SALMON
MSC CERTIFIED SUSTAINABLE SEAFOOD
PRODUCT OF USA
''';
    const bapShrimp = '''
FARM RAISED SHRIMP
BAP CERTIFIED
PRODUCT OF INDIA
''';
    const plainCod = '''
WILD CAUGHT COD FILLETS
PRODUCT OF USA
''';
    const mixedSalmon = '''
FARM RAISED ATLANTIC SALMON
BAP CERTIFIED
RESPONSIBLY SOURCED
NO ANTIBIOTICS
PRODUCT OF CHILE
''';

    (String, ClaimCredibility?) pill(String text) {
      final cats = SeafoodInterpreter.interpret(text).categories;
      return (
        MeterCardText.seafoodClaimPillText(cats, text),
        MeterCardText.seafoodStrongestClaimTier(cats, text)
      );
    }

    test('none', () {
      final (p, t) = pill(plainCod);
      expect(p,
          'No sourcing claims on this label (such as MSC, ASC, BAP or "sustainably caught")');
      expect(t, isNull);
    });

    test('Wild Caught / Product of USA alone is the none string', () {
      const text = 'Wild Caught / Product of USA';
      final cats = SeafoodInterpreter.interpret(text).categories;
      expect(cats[SeafoodCategory.countryOrigin]?.status, DisclosureStatus.known);
      expect(cats[SeafoodCategory.productionMethodFeed]?.status,
          DisclosureStatus.known);
      expect(pill(text).$1, MeterCardText.noSourcingClaimsLine);
    });

    test('one MSC → Third-Party Audited', () {
      final (p, t) = pill(mscSalmon);
      expect(p, '1 sourcing claim: "MSC Certified" — Independent certification');
      expect(t, ClaimCredibility.verified);
    });

    test('one BAP', () {
      final (p, t) = pill(bapShrimp);
      expect(p, '1 sourcing claim: "BAP Certified" — Independent certification');
      expect(t, ClaimCredibility.verified);
    });

    test('multiple, mixed tiers', () {
      final (p, t) = pill(mixedSalmon);
      expect(p,
          '3 sourcing claims: "Responsibly Sourced", "BAP Certified" +1 more — mixed evidence types');
      expect(t, ClaimCredibility.verified);
    });

    test('single unverified uses the seafood tier name', () {
      final (p, t) =
          pill('FARM RAISED TILAPIA NO ANTIBIOTICS PRODUCT OF ECUADOR');
      expect(p, '1 sourcing claim: "No Antibiotics" — Supporting evidence unknown');
      expect(t, ClaimCredibility.labelClaimOnly);
    });

    test('pill leaves categories unchanged; MSC is pill-only', () {
      final before = SeafoodInterpreter.interpret(mixedSalmon).categories;
      MeterCardText.seafoodClaimPillText(before, mixedSalmon);
      final after = SeafoodInterpreter.interpret(mixedSalmon).categories;
      for (final c in SeafoodCategory.values) {
        expect(after[c]?.status, before[c]?.status);
        expect(after[c]?.credibility, before[c]?.credibility);
        expect(after[c]?.value, before[c]?.value);
      }
      final msc = SeafoodInterpreter.interpret(mscSalmon).categories;
      expect(msc[SeafoodCategory.organic]?.status, DisclosureStatus.missing);
      expect(msc[SeafoodCategory.animalWelfare]?.status,
          DisclosureStatus.missing);
    });
  });


  group('Seafood pill: Dolphin Safe / Fair Trade (pill-only)', () {
    const dolphinTuna = '''
CHUNK LIGHT TUNA IN WATER
DOLPHIN SAFE / PRODUCT OF THAILAND
''';
    const fairTradeShrimp = '''
FARM RAISED SHRIMP
FAIR TRADE CERTIFIED
PRODUCT OF ECUADOR
''';
    const bareFairTradeShrimp = '''
FARM RAISED SHRIMP
fair trade
PRODUCT OF ECUADOR
''';
    const mscDolphinTuna = '''
WILD CAUGHT SKIPJACK TUNA
MSC CERTIFIED SUSTAINABLE SEAFOOD
DOLPHIN SAFE
PRODUCT OF THAILAND
''';

    (String, ClaimCredibility?) pill(String text) {
      final cats = SeafoodInterpreter.interpret(text).categories;
      return (
        MeterCardText.seafoodClaimPillText(cats, text),
        MeterCardText.seafoodStrongestClaimTier(cats, text)
      );
    }

    test('dolphin safe → government-program tier', () {
      final (p, t) = pill(dolphinTuna);
      expect(p, '1 sourcing claim: "Dolphin Safe" — NOAA program');
      expect(t, ClaimCredibility.usdaApproved);
    });

    test('dolphin safe variants, OCR-tolerant', () {
      for (final t in [
        'Dolphin-Safe',
        'dolphin safe',
        'DOLPHINSAFE',
        'Dolphin Friendly',
        'dolphin-friendly',
        'DOLPHlN SAFE',
        'Dolph1n-Safe',
      ]) {
        expect(MeterCardText.labelShowsDolphinSafe(t), isTrue, reason: t);
      }
      expect(MeterCardText.labelShowsDolphinSafe('MAHI MAHI (DOLPHINFISH)'),
          isFalse);
    });

    test('Fair Trade Certified → Third-Party Audited', () {
      final (p, t) = pill(fairTradeShrimp);
      expect(
          p, '1 sourcing claim: "Fair Trade Certified" — Independent certification');
      expect(t, ClaimCredibility.verified);
      for (final s in [
        'Fair Trade USA',
        'fairtrade certified',
        'FAIR-TRADE CERTIFIED',
      ]) {
        expect(MeterCardText.fairTradeClaim(s),
            (name: 'Fair Trade Certified', tier: ClaimCredibility.verified),
            reason: s);
      }
    });

    test('bare fair trade → Unverified Marketing', () {
      final (p, t) = pill(bareFairTradeShrimp);
      expect(p, '1 sourcing claim: "Fair Trade" — Supporting evidence unknown');
      expect(t, ClaimCredibility.labelClaimOnly);
      expect(MeterCardText.fairTradeClaim('UNFAIR TRADES'), isNull);
    });

    test('MSC + dolphin safe → 2 claims, mixed, green', () {
      final (p, t) = pill(mscDolphinTuna);
      expect(p,
          '2 sourcing claims: "MSC Certified", "Dolphin Safe" — mixed evidence types');
      expect(t, ClaimCredibility.verified);
    });

    test('dolphin safe / fair trade leave categories unchanged', () {
      for (final text in [
        dolphinTuna,
        fairTradeShrimp,
        bareFairTradeShrimp,
        mscDolphinTuna,
      ]) {
        final before = SeafoodInterpreter.interpret(text).categories;
        MeterCardText.seafoodClaimPillText(before, text);
        MeterCardText.seafoodStrongestClaimTier(before, text);
        final after = SeafoodInterpreter.interpret(text).categories;
        // Read by the pill only — no category records them.
        final stripped = text
            .replaceAll('DOLPHIN SAFE', '')
            .replaceAll('FAIR TRADE CERTIFIED', '')
            .replaceAll('fair trade', '');
        final base = SeafoodInterpreter.interpret(stripped).categories;
        for (final c in SeafoodCategory.values) {
          expect(after[c]?.status, before[c]?.status, reason: '$c');
          expect(after[c]?.credibility, before[c]?.credibility, reason: '$c');
          expect(after[c]?.value, before[c]?.value, reason: '$c');
          expect(before[c]?.status, base[c]?.status, reason: '$c');
          expect(before[c]?.credibility, base[c]?.credibility, reason: '$c');
          expect(before[c]?.value, base[c]?.value, reason: '$c');
        }
      }
    });
  });
}
