// Names, summary line, category order and category discussion on the results
// screens, hormone rules, and foods with meat as one ingredient. Expectations
// match iOS ResultOrderTests, HormoneRulesTests and PreparedFoodResultTests.

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fat_app/data/brand_resolver.dart';
import 'package:fat_app/interpreter/category_meaning.dart';
import 'package:fat_app/interpreter/chicken_wash.dart';
import 'package:fat_app/interpreter/disclosure_status.dart';
import 'package:fat_app/interpreter/hormone_rules.dart';
import 'package:fat_app/interpreter/ingredient_meats.dart';
import 'package:fat_app/interpreter/label_certification.dart';
import 'package:fat_app/interpreter/label_interpreter.dart';
import 'package:fat_app/interpreter/required_info.dart';
import 'package:fat_app/interpreter/result_name.dart';
import 'package:fat_app/interpreter/seafood_interpreter.dart';
import 'package:fat_app/models/fat_models.dart';

import 'result_fixtures.dart';

void main() {
  group('Product name', () {
    test('read as printed', () {
      expect(
          ResultName.product(
              'SAMPLE FARMS\nBoneless Skinless Chicken Breast\nNo Antibiotics Ever\nP-98765'),
          'Boneless Skinless Chicken Breast');
      expect(
          ResultName.product(
              'SAMPLE RANCH\nGround Beef\n85% Lean 15% Fat\nGrass Fed\nProduct of USA'),
          'Ground Beef');
      expect(ResultName.product('Pasture Raised\nBeef Ribeye Steak'),
          'Beef Ribeye Steak');
      expect(ResultName.product('KEEP FROZEN\nAtlantic Salmon\nNet Wt 12 oz'),
          'Atlantic Salmon');
    });

    test('joins a name printed on two lines', () {
      expect(ResultName.product('GROUND\nBEEF\nNET WT 16 OZ'), 'GROUND BEEF');
    });

    test('never guessed', () {
      for (final text in [
        '',
        'SAMPLE FARMS\nKeep Refrigerated\nP-98765',
        'Sample Beef Company\nNet Wt 1 lb',
        'Chicken raised without antibiotics',
        'INGREDIENTS: water,\nPork\nBeef',
        'Cook ground beef to 160 degrees',
      ]) {
        expect(ResultName.product(text), isNull, reason: text);
      }
    });

    test('a saved fish counter scan uses the name on the sign', () {
      expect(
          ResultName.product(
              'FAT Service-Case Capture (loose seafood at a counter)\nVenue: Grocery store\nMarket name displayed: Red Snapper\nSubstitution risk: high'),
          'Red Snapper');
      expect(
          ResultName.product(
              'FAT Service-Case Capture (loose seafood at a counter)\nWhole-fish visual read: salmon'),
          isNull);
    });
  });

  group('Summary', () {
    DisclosureTally tally(Map<DisclosureDisplayStatus, int> counts) =>
        DisclosureTally(counts);

    test('counts all sixteen and says what was examined', () {
      final t = tally({
        DisclosureDisplayStatus.fullyDisclosed: 10,
        DisclosureDisplayStatus.partiallyDisclosed: 1,
        DisclosureDisplayStatus.notDisclosed: 1,
        DisclosureDisplayStatus.notApplicable: 1,
        DisclosureDisplayStatus.notExamined: 3,
      });
      expect(t.summaryHeadline(), '10 of 16 categories disclosed');
      expect(t.examinedLine, startsWith('10 of 12 examined'));
    });

    test('seafood uses the seafood categories', () {
      final r = FATResult(
        scannedText: '',
        categories: const {},
        productType: ProductType.seafood,
        seafoodCategories: {
          SeafoodCategory.speciesIdentity: FATCategoryResult(
              status: DisclosureStatus.known, value: 'Salmon'),
        },
      );
      expect(r.seafoodDisclosureTally.summaryHeadline(),
          '1 of 16 categories disclosed');
    });

    test('a prepared food leaves out categories that do not apply', () {
      final t = tally({
        DisclosureDisplayStatus.fullyDisclosed: 4,
        DisclosureDisplayStatus.notExamined: 4,
        DisclosureDisplayStatus.notApplicable: 8,
      });
      expect(t.summaryHeadline(preparedFood: true),
          '4 of the 8 categories that apply are disclosed');
      expect(t.summaryHeadline(), '4 of 16 categories disclosed');
      expect(IngredientMeats.foldedLine(8, others: false),
          '8 categories don’t apply to prepared foods');
      expect(IngredientMeats.foldedLine(1, others: true),
          '1 other category doesn’t apply to prepared foods');
    });
  });

  group('Categories', () {
    test('follow the chosen order', () {
      expect(FATCategory.displayOrder.map((c) => c.displayName), [
        'USDA Required Language',
        'Species',
        'Country / Origin',
        'Brand',
        'Processor',
        'Who (Owner / Parent)',
        'Farm / Ranch',
        'Supply-Chain Intermediaries',
        'Breed',
        'Age at Slaughter',
        'Feed',
        'Animal Welfare',
        'Medicine / Antibiotics',
        'Hormones',
        'Organic (USDA)',
        'Quality, Ingredients & Additives',
      ]);
      // The shortcut jumps to the first of these three.
      expect(SeafoodCategory.displayOrder.sublist(11, 14), [
        SeafoodCategory.animalWelfare,
        SeafoodCategory.medicineAntibioticsChemicals,
        SeafoodCategory.hormones,
      ]);
    });

    test('each listed once and explained', () {
      expect(FATCategory.displayOrder.length, 16);
      expect(FATCategory.displayOrder.toSet(), FATCategory.values.toSet());
      expect(SeafoodCategory.displayOrder.length, 16);
      expect(
          SeafoodCategory.displayOrder.toSet(), SeafoodCategory.values.toSet());
      for (final text in [
        ...FATCategory.values.map((c) => c.meaning),
        ...SeafoodCategory.values.map((c) => c.meaning),
      ]) {
        expect(text, isNotEmpty);
        for (final word in [
          'score', 'credit', 'penalt', 'affidavit', 'endors', 'FSIS', 'COOL', //
        ]) {
          expect(text.contains(word), isFalse, reason: '$word: $text');
        }
      }
    });

    test('the owner is never presented as label text', () {
      const full = DisclosureDisplayStatus.fullyDisclosed;
      expect(CategoryMeaning.result(full, FATCategory.who),
          CategoryMeaning.ownerMatched);
      expect(CategoryMeaning.seafoodResult(full, SeafoodCategory.who),
          CategoryMeaning.ownerMatched);
      expect(CategoryMeaning.valueSource(full, isOwner: true),
          isNot('From the label'));
      expect(CategoryMeaning.valueSource(full, isOwner: false),
          'From the label');
      expect(CategoryMeaning.result(full, FATCategory.feed), full.explanation);
    });

    // A card must not deny what it goes on to list, or give a reason that
    // differs from the one above it.
    test('the result text fits the rest of the card', () {
      const none = DisclosureDisplayStatus.notDisclosed;
      expect(CategoryMeaning.result(none, FATCategory.qualityPalatability),
          CategoryMeaning.qualityNotDisclosed);
      expect(
          CategoryMeaning.seafoodResult(none, SeafoodCategory.qualityHandling),
          CategoryMeaning.qualityNotDisclosed);
      expect(
          CategoryMeaning.seafoodResult(DisclosureDisplayStatus.notApplicable,
              SeafoodCategory.processor),
          CategoryMeaning.notApplicable);
      expect(CategoryMeaning.result(none, FATCategory.feed), none.explanation);
    });

    test('certifications sit under the category they cover', () {
      FATCategory? category(String text) =>
          LabelCertificationDetector.detect(text).firstOrNull?.category;
      expect(category('Global Animal Partnership Step 4'),
          FATCategory.animalWelfare);
      expect(category('American Grassfed Association'), FATCategory.feed);
      expect(category('USDA Organic'), FATCategory.organic);
      expect(category('Regenerative Organic Certified Gold'),
          FATCategory.organic);
    });

    test('Five Rivers is named without an owner', () {
      for (final text in [
        'beef finished at five rivers cattle feeding',
        'five rivers beef ribeye',
      ]) {
        final r = LabelInterpreter.interpret(
            text)[FATCategory.supplyChainIntermediary]!;
        expect(r.status, DisclosureStatus.known);
        expect(r.value, 'Five Rivers Cattle Feeding');
        expect(r.captivityStatus, CaptivityStatus.undisclosed);
        final note = (r.credibilityNote ?? '').toLowerCase();
        expect(note, isNot(contains('cargill')));
        expect(note, isNot(contains('packer')));
      }
    });
  });

  group('Required USDA information', () {
    RequiredInfoNotice? meat(String text, {bool whole = true}) =>
        RequiredInfoNotice.check(meatResult(text, wholeLabel: whole));

    test('red only for the whole label', () {
      const text = 'Boneless Beef Ribeye Steak\nKeep Refrigerated';
      expect(meat(text)?.isWarning, isTrue);
      expect(meat(text, whole: false)?.isWarning, isFalse);
      expect(meat(text)?.items, [
        RequiredInfoNotice.establishmentNumber,
        RequiredInfoNotice.inspectionMark,
      ]);
    });

    test('names only what is missing', () {
      expect(
          meat('Beef Ribeye Steak\nU.S. Inspected and Passed by Department of Agriculture')
              ?.items,
          [RequiredInfoNotice.establishmentNumber]);
      expect(meat('Beef Ribeye Steak\nEST. 969'), isNull);
    });

    test('respects exemptions', () {
      expect(meat('Beef Ribeye Steak\nPacked in store\nCut in store'), isNull);
      expect(meat('Prosciutto Crudo\nPork\nProduct of Italy\nIT 1937 L CE'),
          isNull);
    });

    test('for seafood, limited to U.S. catfish', () {
      RequiredInfoNotice? fish(String text) =>
          RequiredInfoNotice.check(seafoodResult(text, wholeLabel: true));
      expect(fish('Catfish Fillets\nFarm Raised\nProduct of USA')?.isWarning,
          isTrue);
      expect(fish('Swai Fillets\nFarm Raised\nProduct of Vietnam'), isNull);
      expect(fish('Catfish Fillets'), isNull);
      expect(fish('Atlantic Salmon\nProduct of USA'), isNull);
    });

    test('on a prepared food, needs a USDA mark without a number', () {
      const marked =
          'Beef Stew\nU.S. Inspected and Passed by Department of Agriculture\nIngredients: beef, potatoes, carrots, peas';
      expect(meat(marked)?.items, [RequiredInfoNotice.establishmentNumber]);
      expect(meat(marked)?.isWarning, isTrue);
      expect(meat(marked, whole: false)?.isWarning, isFalse);
      expect(meat('$marked\nEST. 969'), isNull);
      expect(meat(pizzaLabel), isNull);
    });
  });

  group('Hormone rules', () {
    List<String> lines(String text) => HormoneRules.lines(meatResult(text));

    test('shown when the label is silent', () {
      expect(lines('Chicken Breast\nP-1234'),
          ['Federal rules do not allow hormones in raising chickens.']);
      expect(lines('Whole Duck').length, 1);
      expect(lines('Goat Shoulder').length, 1);
      expect(lines('Bison Steak').length, 1);
      expect(lines('Veal Cutlets'),
          ['No hormone implant is approved for growth in veal calves.']);
    });

    test('nothing for animals that may be given growth hormones', () {
      expect(lines('Beef Ribeye Steak\nNo Added Hormones'), isEmpty);
      expect(lines('Lamb Chops'), isEmpty);
    });

    // Breeding hormones and ractopamine are allowed in pigs.
    test('pork is not described as free of hormones or growth drugs', () {
      final pork = lines('Pork Chops').join();
      expect(pork, contains('breeding'));
      expect(pork, contains('Ractopamine'));
      expect(lines('Turkey Breast').join(), contains('ractopamine'));
    });

    test('a claim does not set the product apart', () {
      for (final claim in [
        'No Hormones Added',
        'No Added Hormones',
        'Hormone Free',
        'Raised without added hormones',
      ]) {
        final found = lines('Chicken Breast\n$claim');
        expect(found.length, 2, reason: claim);
        expect(found.last, contains('does not set this product apart'));
      }
    });

    test('food with several meats', () {
      final found = lines(
          'Pizza\nIngredients: flour, beef, pork, chicken\nNo Added Hormones');
      expect(found.length, 4);
      expect(found[2], startsWith('This does not cover the beef'));
      expect(found.last, contains('more than one kind'));
    });

    FATCategoryResult hormones(String text) =>
        LabelInterpreter.interpret(text)[FATCategory.hormones] ??
        FATCategoryResult.missing;

    test('common wordings count as a claim', () {
      const cases = {
        'No Hormones Added': 'No Hormones Added',
        'NO HORMONES\nADDED': 'No Hormones Added',
        'Raised without added hormones': 'Raised Without Added Hormones',
        'No Added Growth Hormones': 'No Added Growth Hormones',
        'No antibiotics or hormones': 'No Antibiotics Or Hormones',
        'Raised without antibiotics or added hormones':
            'Raised Without Antibiotics Or Added Hormones',
        'Never given hormones': 'Never Given Hormones',
        'Hormone-free': 'Hormone-Free',
      };
      cases.forEach((text, claim) {
        final r = hormones('Beef Steak\n$text');
        expect(r.status, DisclosureStatus.known, reason: text);
        expect(r.value, claim, reason: text);
      });
    });

    test('statements of the rule and silence are not claims', () {
      expect(hormones('Chicken Breast').status, DisclosureStatus.missing);
      expect(hormones('Chicken Breast\nNo antibiotics ever').status,
          DisclosureStatus.missing);
      expect(
          hormones(
                  'Chicken\nNo hormones used in accordance with federal regulations')
              .status,
          DisclosureStatus.partial);
      expect(
          HormoneRules.noHormoneClaim(
              'There are no hormones approved for use in poultry'),
          isNull);
      expect(
          HormoneRules.noHormoneClaim(
              'Federal regulations prohibit the use of hormones in poultry'),
          isNull);
    });
  });

  group('Meat as an ingredient, and chicken wash', () {
    test('a claim is tied only to the meat it is printed with', () {
      expect(IngredientMeats.lines(meatResult(pizzaLabel)), [
        'Beef: the label does not tie a raising claim to it.',
        'Pork: the label does not tie a raising claim to it.',
        'Chicken: the label says “organic chicken”.',
      ]);
      final stew = meatResult(
          'Beef Stew\nIngredients: potatoes, carrots, beef raised without antibiotics, chicken broth');
      expect(IngredientMeats.lines(stew).first,
          'Beef: the label says “beef raised without antibiotics”.');
      expect(IngredientMeats.lines(meatResult('Grass Fed Beef Ribeye Steak')),
          isEmpty);
    });

    test('chicken wash is shown for raw chicken only', () {
      bool wash(String text) => ChickenWash.applies(meatResult(text));
      expect(wash('Boneless Chicken Breast\nCook thoroughly'), isTrue);
      expect(wash('Organic Chicken Thighs'), isTrue);
      expect(wash('Fully Cooked Chicken Strips'), isFalse);
      expect(
          wash('Chicken Pot Pie\nIngredients: chicken, flour, peas, carrots'),
          isFalse);
      expect(wash('Pork Chops'), isFalse);
      expect(wash('Turkey Breast'), isFalse);
    });
  });

  test('Mrs. Paul\'s and Van de Kamp\'s belong to High Liner Foods', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await BrandResolver.instance.init();
    for (final name in ["Mrs. Paul's", "Van de Kamp's"]) {
      final out =
          SeafoodInterpreter.interpret('$name\nFish Sticks\nAlaska Pollock');
      expect(out.categories[SeafoodCategory.who]?.value, 'High Liner Foods',
          reason: name);
    }
  });

  test('a company name shared by several brands resolves to its own brand',
      () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await BrandResolver.instance.init();
    expect(BrandResolver.instance.resolve('TYSON\nChicken Breast')?.matchedBrand,
        'Tyson');
  });
}
