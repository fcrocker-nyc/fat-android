import '../models/fat_models.dart';
import 'category_meaning.dart';
import 'chicken_breed_welfare.dart';
import 'seller_questions.dart';

/// One section of the Learn page: its heading text and, by title, the
/// articles filed in it.
class LearnOutlineSection {
  /// 1 to 16 for a category section, null for the others.
  final int? number;
  final String title;
  final String? intro;
  final List<String> articles;

  /// Articles that live in another section but also cover this one.
  final List<String> related;

  const LearnOutlineSection({
    this.number,
    required this.title,
    this.intro,
    required this.articles,
    this.related = const [],
  });
}

/// How the Learn tab is organized: which articles go in which section, and in
/// what order. Categories follow [FATCategory.displayOrder], as the results
/// screens do. Articles are named by title; their text is in
/// learn_screen.dart. Mirrors iOS LearnOutline.swift.
///
/// Every article has one home (`articles`). It can also be listed under
/// "Also covers this" (`related`) in any other section it helps with.
class LearnOutline {
  LearnOutline._();

  // ─── Page text ─────────────────────────────────────────────────────────

  static const String introHeading = 'How Learn Is Organized';

  static const String intro =
      'FAT checks every meat, poultry and seafood label for 16 categories of information. Learn is arranged by those same 16 categories, with the same names and numbers you see on an evaluation. When a category on your results raises a question, look for its number here.\n\n'
      'Start with “How FAT Reads a Label” for the basics. Then come the 16 categories, in order. Prepared foods, seafood and restaurant menus touch many categories at once, so each has its own section after the 16.\n\n'
      'An article that covers more than one category is listed again under “Also covers this.”';

  static const String relatedHeading = 'Also covers this';
  static const String noArticle = 'No article about this category yet.';
  static const String noArticleButRelated =
      'No article devoted to this category yet. These articles touch on it.';

  static const String preparedFoodsTitle =
      'Prepared Foods: When Meat Is One Ingredient';

  // ─── Categories ────────────────────────────────────────────────────────

  /// What the category covers, as worded on the results screens, and the name
  /// of its seafood counterpart where that differs.
  static String introFor(FATCategory category) {
    for (final seafood in SeafoodCategory.values) {
      if (seafood.meatEquivalent == category &&
          seafood.displayName != category.displayName) {
        return '${category.meaning}\n\nOn seafood: ${seafood.displayName}.';
      }
    }
    return category.meaning;
  }

  static ({List<String> articles, List<String> related}) _placement(
    FATCategory category,
  ) {
    switch (category) {
      case FATCategory.usdaFsisRequiredLanguage:
        return (
          articles: ['The Retail Exemption', 'The Siluriformes Exception'],
          related: ['USDA Establishment Numbers'],
        );
      case FATCategory.species:
        return (
          articles: [
            'Plant-based, blended and cultivated: what kind of product is it?',
            'Is any ground beef lab-grown?',
            'Cultivated meat: state-by-state rules',
            'Service-Case Capture Schema',
          ],
          related: [
            'Species, Breed, and Genetics',
            'The Siluriformes Exception',
            'Species Notes: The “About” Chips',
          ],
        );
      case FATCategory.countryOrigin:
        return (
          articles: [
            'Country of Origin Claims',
            '“Product of USA”: What Changed in 2026',
          ],
          related: [
            'Wild-Caught vs. Farm-Raised',
            'Where the Law Reaches Menus',
          ],
        );
      case FATCategory.brand:
        return (
          articles: ['Seafood Brand Lookup'],
          related: ['Who Owns Your Meat and Seafood?'],
        );
      case FATCategory.processor:
        return (
          articles: [
            'USDA Establishment Numbers',
            'Looking Up Establishments Directly',
            'Understanding USDA Enforcement Data',
            'Product Recalls',
            'Quarterly Enforcement Reports',
            'Humane Handling Enforcement',
            'Salmonella Performance Categories',
            'Beef E. coli & Salmonella Sampling',
            'Chemical Residue Violations',
            'OSHA Worker-Safety Enforcement',
            'EPA Environmental Enforcement',
            'How Ground Beef Is Blended',
            'Air-Chilled vs. Water-Chilled Chicken',
          ],
          related: [],
        );
      case FATCategory.who:
        return (
          articles: [
            'Who Owns Your Meat and Seafood?',
            'Foreign Ownership in US Meat and Seafood',
            'Market Concentration & the HHI',
          ],
          related: ['Step 3 — Who Stands Behind the Label'],
        );
      case FATCategory.farmRanch:
        return (
          articles: [],
          related: [
            'Supply-Chain Intermediaries',
            'EPA Environmental Enforcement',
            'Chemical Residue Violations',
          ],
        );
      case FATCategory.supplyChainIntermediary:
        return (
          articles: ['Supply-Chain Intermediaries'],
          related: ['EPA Environmental Enforcement'],
        );
      case FATCategory.breed:
        return (
          articles: ['Species, Breed, and Genetics', ChickenBreedLearn.title],
          related: [],
        );
      case FATCategory.ageAtSlaughter:
        return (
          articles: [
            'Chicken Age at Slaughter: What the Label Actually Tells You',
            'Harvest Age, Grind, and Primal Names',
          ],
          related: [],
        );
      case FATCategory.feed:
        return (
          articles: [
            'Grass-Fed and Grass-Finished Claims',
            'Wild-Caught vs. Farm-Raised',
          ],
          related: [],
        );
      case FATCategory.animalWelfare:
        return (
          articles: [
            'Animal Welfare and Husbandry Claims',
            'Animal Welfare Certification Ratings',
            'ASPCA ShopKind',
          ],
          related: ['Humane Handling Enforcement', ChickenBreedLearn.title],
        );
      case FATCategory.medicine:
        return (
          articles: ['Antibiotics and Meat Labels'],
          related: ['Chemical Residue Violations'],
        );
      case FATCategory.hormones:
        return (articles: [], related: ['Antibiotics and Meat Labels']);
      case FATCategory.organic:
        return (
          articles: [],
          related: [
            'Label Terms: Who Checks Them',
            'Animal Welfare Certification Ratings',
          ],
        );
      case FATCategory.qualityPalatability:
        return (
          articles: [
            'Ingredients, additives & processing explained',
            'Formed, reformed and reconstructed meat',
            'Lean Finely Textured Beef (LFTB)',
          ],
          related: [
            'Harvest Age, Grind, and Primal Names',
            'Air-Chilled vs. Water-Chilled Chicken',
            'Wild-Caught vs. Farm-Raised',
          ],
        );
    }
  }

  // ─── Sections, in page order ───────────────────────────────────────────

  static final List<LearnOutlineSection> sections = [
    _basics,
    ..._categorySections(),
    _preparedFoods,
    _seafood,
    _menus,
  ];

  static const LearnOutlineSection _basics = LearnOutlineSection(
    title: 'How FAT Reads a Label',
    intro:
        'Every FAT read is the result of a three-step analysis: (1) what categories of information are disclosed on the label, (2) how credible those disclosures are, and (3) what the public record says about the entities behind the product — processors, parent companies, enforcement history, market concentration. FAT reports how many of 16 categories a label discloses — a count of what it tells you, not a grade of the food. Meat and seafood both go through these three steps; what differs is the category list and the entity-facts that apply.',
    articles: [
      'The Three Steps of a FAT Read',
      'Step 1 — What Is Disclosed',
      'Step 2 — Evidence Supporting a Claim',
      'Step 3 — Who Stands Behind the Label',
      'Label Terms: Who Checks Them',
      SellerQuestions.title,
    ],
  );

  static List<LearnOutlineSection> _categorySections() {
    final order = FATCategory.displayOrder;
    return [
      for (var i = 0; i < order.length; i++)
        LearnOutlineSection(
          number: i + 1,
          title: order[i].displayName,
          intro: introFor(order[i]),
          articles: _placement(order[i]).articles,
          related: _placement(order[i]).related,
        ),
    ];
  }

  static const LearnOutlineSection _preparedFoods = LearnOutlineSection(
    title: preparedFoodsTitle,
    articles: [
      'Prepared & Multi-Ingredient Foods',
      'What a prepared-food scan shows you',
    ],
  );

  static const LearnOutlineSection _seafood = LearnOutlineSection(
    title: 'Seafood: Where to Start',
    intro:
        'Seafood goes through the same three steps as meat (disclosure → credibility → entity facts). Some categories are shared with meat (species, country of origin, processor analog). Others are seafood-specific: wild-caught vs. farm-raised, the FDA/USDA regulatory fork (catfish and other Siluriformes are regulated by USDA, every other seafood by FDA), and seafood brand lookup in place of an establishment number. Grass-fed, pasture-raised, and regenerative claims do NOT apply to seafood — those concepts are for terrestrial farming. Seafood also has its own Step 3 entity-facts surface — HHI and economic concentration in seafood supply chains, FDA food-safety plan enforcement, and parent-company ownership (covered alongside meat in category 6, since most leading seafood brands sit inside the same multinational corporate structure).',
    articles: [
      'How FAT Reads Seafood Labels',
      'How FAT Evaluates Seafood Labels',
    ],
    related: [
      'The Siluriformes Exception',
      'Service-Case Capture Schema',
      'Seafood Brand Lookup',
      'Who Owns Your Meat and Seafood?',
      'Foreign Ownership in US Meat and Seafood',
      'Wild-Caught vs. Farm-Raised',
      'Seafood Words on Menus',
      'Where the Law Reaches Menus',
    ],
  );

  static const LearnOutlineSection _menus = LearnOutlineSection(
    title: 'Restaurant Menus: Sourcing Words and What to Ask',
    intro:
        'The menu reader is a separate track from package scanning. A restaurant menu carries no inspection mark and no country-of-origin statement, so FAT can’t look anything up or count disclosure categories. Instead it finds the meat and seafood dishes, explains the menu words on each one, and suggests two questions worth asking your server. FAT doesn’t score or grade restaurants — the kitchen’s answers are the disclosure. Learn about your food.',
    articles: [
      'How FAT Reads a Restaurant Menu',
      'What a Menu Can and Can’t Tell You',
      'Meat Words on Menus',
      'Seafood Words on Menus',
      'Species Notes: The “About” Chips',
      'Where the Law Reaches Menus',
      'How to Ask Your Server or Chef',
    ],
  );
}
