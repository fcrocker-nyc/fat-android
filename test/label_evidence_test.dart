// Label evidence, product identity, seafood additive hookup and the state
// cultivated-meat data. Mirrors iOS FATAppMVP2Tests/LabelEvidenceTests.swift.

import 'dart:io';

import 'package:fat_app/data/cultivated_meat_states.dart';
import 'package:fat_app/interpreter/label_evidence.dart';
import 'package:fat_app/interpreter/prepared_food.dart';
import 'package:fat_app/interpreter/product_identity.dart';
import 'package:fat_app/interpreter/seafood_detail_lines.dart';
import 'package:fat_app/models/fat_models.dart';
import 'package:flutter_test/flutter_test.dart';

List<String> ids(String text, [ProductType type = ProductType.meat]) =>
    LabelEvidence.findings(text, type).map((f) => f.id).toList();

LabelFinding? finding(String id, String text, [ProductType type = ProductType.meat]) =>
    LabelEvidence.findings(text, type).where((f) => f.id == id).firstOrNull;

ProductIdentityKind kind(String t) => ProductIdentityClassifier.classify(t).kind;

void main() {
  group('Ingredients & additives', () {
    test('added solution quotes the sentence verbatim', () {
      const text =
          'BONELESS PORK LOIN\nCONTAINS UP TO 12% OF A SOLUTION OF WATER,\nSALT, SODIUM PHOSPHATE. KEEP REFRIGERATED';
      final f = finding('addedSolution', text);
      expect(f?.labelQuote,
          'CONTAINS UP TO 12% OF A SOLUTION OF WATER, SALT, SODIUM PHOSPHATE');
      expect(f?.isAbsenceClaim, false);
      final all = ids(text);
      expect(all, containsAll(['waterIngredient', 'salt', 'phosphates']));
    });

    test('item quotes stay on their line or in their ingredient statement', () {
      const text =
          'BONELESS PORK LOIN\nCONTAINS UP TO 12% OF A SOLUTION OF\nWATER, SALT, SODIUM PHOSPHATE.\nINGREDIENTS: PORK, WATER, SALT,\nSODIUM PHOSPHATE, SODIUM ERYTHORBATE.\nCHOPPED AND FORMED\nUSDA INSPECTED EST. 85B';
      expect(finding('formed', text)?.labelQuote, 'CHOPPED AND FORMED');
      expect(finding('waterIngredient', text)?.labelQuote, 'WATER');
      expect(finding('cureAccelerator', text)?.labelQuote, 'SODIUM ERYTHORBATE');
    });

    test('STPP is not double-reported as phosphates', () {
      const text =
          'Ingredients: Shrimp, water, salt, sodium tripolyphosphate (to retain moisture).';
      final all = ids(text, ProductType.seafood);
      expect(all, contains('stpp'));
      expect(all, isNot(contains('phosphates')));
      expect(finding('stpp', text, ProductType.seafood)?.labelQuote,
          'sodium tripolyphosphate');
    });

    test('absence claim is distinct from a disclosure', () {
      final f = finding('addedWater', 'WHOLE CHICKEN. NO ADDED WATER. ALL NATURAL');
      expect(f?.isAbsenceClaim, true);
      expect(f!.title, 'Label says: no added water');
      expect(finding('addedWater', 'WHOLE CHICKEN. ALL NATURAL'), isNull);
    });

    test('a quote stops at a footnote mark', () {
      final f = finding('retainedWater',
          'FRESH CHICKEN BREAST\nNO Retained Water **Federal regulations prohibit the use of hormones in poultry KEEP REFRIGERATED');
      expect(f?.labelQuote, 'NO Retained Water');
      expect(f?.title, 'Label says: no retained water');
    });

    test('a retained-water quote stops at the line break', () {
      expect(
          finding('retainedWater',
                  'WHOLE CHICKEN\nNo Retained Water\nNo Artificial Ingredients\nNo Added Hormones')
              ?.labelQuote,
          'No Retained Water');
      expect(
          finding('retainedWater',
                  'WHOLE CHICKEN\nContains up to 6% retained water\nNET WT 4 LB')
              ?.labelQuote,
          'Contains up to 6% retained water');
    });

    // The 0 in "10%" or "5.0%" is not a claim of 0%.
    test('a retained-water percentage is read whole', () {
      const cases = {
        '0%': true, '0 %': true, '0.0%': true, //
        '10%': false, '20%': false, '10 %': false,
        '0.5%': false, '5.0%': false, '.5%': false,
      };
      cases.forEach((percent, isAbsence) {
        expect(
            finding('retainedWater', 'WHOLE CHICKEN\n$percent retained water')
                ?.isAbsenceClaim,
            isAbsence,
            reason: percent);
      });
    });

    test('uncured bacon cure findings', () {
      const text =
          'UNCURED BACON. NO NITRATES OR NITRITES ADDED EXCEPT THOSE NATURALLY OCCURRING IN CELERY POWDER. Ingredients: pork, water, salt, sugar, celery powder.';
      expect(finding('nitrite', text)?.isAbsenceClaim, true);
      expect(finding('naturalCure', text)?.isAbsenceClaim, false);
    });

    test('salt only counts inside an ingredient statement', () {
      expect(finding('salt', 'SALT & PEPPER SEASONING SUGGESTION ON BACK'), isNull);
      expect(finding('salt', 'Ingredients: beef, salt, pepper.'), isNotNull);
    });

    test('water chestnut is not water', () {
      expect(finding('waterIngredient', 'Ingredients: chicken, water chestnuts, soy sauce.'),
          isNull);
    });

    test('ice glaze is seafood only', () {
      const text = 'Net Wt. excludes glaze. Shrimp with protective ice glaze.';
      expect(finding('iceGlaze', text, ProductType.seafood), isNotNull);
      expect(finding('iceGlaze', text, ProductType.meat), isNull);
    });
  });

  group('Formed / reformed / binders', () {
    test('formed, reformed and enzyme', () {
      final a = ids('Turkey breast, chopped and formed. Ingredients: turkey breast, water, salt.');
      expect(a, contains('formed'));
      expect(a, isNot(contains('reformed')));
      final b = ids('Beef tenderloin, reformed. Ingredients: beef, transglutaminase (TG enzyme).');
      expect(b, contains('reformed'));
      expect(b, isNot(contains('formed')));
      expect(b, contains('transglutaminase'));
      expect(ids('RESTRUCTURED BEEF STEAK'), contains('reconstructed'));
    });

    test('no forming inferred without the words', () {
      final a = ids('ROUND BEEF PATTIES 80% LEAN. Ingredients: ground beef.');
      expect(a, isNot(contains('formed')));
      expect(a, isNot(contains('reformed')));
      expect(ids('Transformed by our informed farmers'), isNot(contains('formed')));
    });
  });

  group('Product identity', () {
    test('plant-based burger routes out of the meat lane', () {
      const text =
          'PLANT-BASED BURGER\nIngredients: Water, Pea Protein, Expeller-Pressed Canola Oil, Refined Coconut Oil, Rice Protein, Natural Flavors, Methylcellulose, Potato Starch, Salt.';
      final id = ProductIdentityClassifier.classify(text);
      expect(id.kind, ProductIdentityKind.plantBased);
      expect(id.plantProteins, contains('pea protein'));
      expect(LabelLaneRouter.lane(text), LabelLane.plantBased);
      expect(id.labelQuote, 'PLANT-BASED BURGER');
    });

    test('plant-based chicken nuggets stay plant-based', () {
      expect(
          kind('Plant-based chicken nuggets. Ingredients: water, soy protein concentrate, wheat flour, sunflower oil, salt, spices.'),
          ProductIdentityKind.plantBased);
    });

    test('vegetarian-fed chicken stays meat', () {
      const text =
          'WHOLE CHICKEN. RAISED ON A 100% VEGETARIAN DIET. NO ANTIBIOTICS EVER. USDA INSPECTED P-1234';
      expect(kind(text), ProductIdentityKind.conventional);
      expect(LabelLaneRouter.lane(text), isNot(LabelLane.plantBased));
      expect(kind('Vegetarian fed turkey breast'), isNot(ProductIdentityKind.plantBased));
    });

    test('blended burger', () {
      const text =
          'BLENDED BURGER — beef and plant protein. Ingredients: beef, pea protein, mushrooms, salt.';
      final id = ProductIdentityClassifier.classify(text);
      expect(id.kind, ProductIdentityKind.blended);
      expect(id.animalIngredients, contains('beef'));
      expect(LabelLaneRouter.lane(text), isNot(LabelLane.plantBased));
    });

    test('soy binder in a hot dog is not a blend', () {
      expect(
          kind('BEEF FRANKS. Ingredients: beef, water, salt, contains 2% or less of corn syrup, soy protein concentrate, sodium nitrite.'),
          ProductIdentityKind.conventional);
    });

    test('spices are not plant protein', () {
      expect(
          ProductIdentityClassifier.classify(
                  'Ingredients: chicken, rosemary, thyme, garlic, paprika, salt.')
              .plantProteins,
          isEmpty);
    });

    test('cultivated', () {
      final id = ProductIdentityClassifier.classify(
          'CELL-CULTIVATED CHICKEN. Ingredients: cultivated chicken cells, pea protein.');
      expect(id.kind, ProductIdentityKind.cultivated);
      expect(id.skipsAnimalScoring, false);
      expect(kind('NOT LAB-GROWN. 100% beef'), ProductIdentityKind.conventional);
    });

    test('mycoprotein is an alternative protein', () {
      final id = ProductIdentityClassifier.classify(
          'Ingredients: mycoprotein (52%), rehydrated free range egg white, natural flavouring.');
      expect(id.kind, ProductIdentityKind.alternativeProtein);
      expect(id.eggDairyIngredients, contains('egg'));
    });
  });

  group('Seafood additive hookup', () {
    test('additives become Quality & Handling lines', () {
      final r = FATResult(
        scannedText:
            'Farm raised shrimp. Ingredients: shrimp, water, salt, sodium tripolyphosphate (STPP), sodium metabisulfite.',
        categories: const {},
        productType: ProductType.seafood,
        productionMethod: SeafoodProductionMethod.farmRaised,
      );
      final lines = (SeafoodDetailLines.forResult(r)[SeafoodCategory.qualityHandling] ?? [])
          .map((l) => l.text)
          .toList();
      expect(lines.where((l) => l.contains('Sodium tripolyphosphate (STPP)')).length, 1);
      expect(lines.any((l) => l.contains('Sodium metabisulfite')), true);
      expect(lines.any((l) => l.contains('Phosphate treatment')), false);
    });

    test('negated additives are ignored', () {
      expect(SeafoodAdditiveDetector.detect('Wild salmon. No added water. Phosphate free.'),
          isEmpty);
    });
  });

  group('State data', () {
    test('covers all 51 jurisdictions and matches iOS', () {
      final raw = File('assets/data/cultivated_meat_states.json').readAsStringSync();
      final db = CultivatedStateDatabase.fromJsonString(raw);
      expect(db.states.length, 51);
      expect(db.states.map((s) => s.code).toSet().length, 51);
      expect(db.rule('DC'), isNotNull);
      expect(db.rule('FL')!.restricts, true);
      for (final s in db.states.where((s) => s.status != 'none_identified')) {
        expect(s.sourceURL, isNotNull, reason: s.code);
      }
      final ios = File('../FATAppMVP2/FATAppMVP2/cultivated_meat_states.json');
      if (ios.existsSync()) expect(ios.readAsStringSync(), raw);
    });
  });
}
