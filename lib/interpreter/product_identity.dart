// Product identity: conventional animal product, entirely plant-based meat
// alternative, animal + plant blend, alternative protein (fungal,
// fermentation, insect, algae), or cell-cultivated.
//
// Keeps a plant-based burger or sausage out of the meat lane (the word
// "burger" alone used to route it there) and tells the shopper what kind of
// product the label says it is. Herbs, spices and seasonings never count as
// plant protein. Feed claims ("vegetarian fed", "raised on a plant-based
// diet") are removed before matching so a chicken label is never read as
// plant-based.
//
// Mirrors iOS ProductIdentity.swift (strings and rules identical).

import '../models/fat_models.dart';
import 'cell_cultivated_detail.dart';
import 'label_evidence.dart';

enum ProductIdentityKind {
  conventional,
  plantBased,
  blended,
  alternativeProtein,
  cultivated;

  String get title => switch (this) {
    ProductIdentityKind.conventional => 'Animal product',
    ProductIdentityKind.plantBased => 'Plant-based meat alternative',
    ProductIdentityKind.blended => 'Blend of meat and plant protein',
    ProductIdentityKind.alternativeProtein => 'Alternative protein',
    ProductIdentityKind.cultivated => 'Cell-cultivated',
  };
}

class ProductIdentity {
  final ProductIdentityKind kind;
  final List<String> animalIngredients;
  final List<String> eggDairyIngredients;
  final List<String> plantProteins;
  final List<String> alternativeProteins;
  final String? labelQuote;

  const ProductIdentity({
    required this.kind,
    this.animalIngredients = const [],
    this.eggDairyIngredients = const [],
    this.plantProteins = const [],
    this.alternativeProteins = const [],
    this.labelQuote,
  });

  /// Plant-based and alternative-protein products are not scored against the
  /// 16 animal-production categories.
  bool get skipsAnimalScoring =>
      kind == ProductIdentityKind.plantBased ||
      kind == ProductIdentityKind.alternativeProtein;

  String get meaning => switch (kind) {
    ProductIdentityKind.conventional => '',
    ProductIdentityKind.plantBased =>
      'The label presents this as a plant-based alternative to meat or seafood, and FAT found no meat, poultry or seafood ingredient named on it. FAT’s 16 categories describe how animals were raised and processed, so they aren’t applied to this product.',
    ProductIdentityKind.blended =>
      'The label names both an animal ingredient and a plant protein used as a main ingredient — a blended product. FAT’s categories apply to the animal portion; the plant portion is described here.',
    ProductIdentityKind.alternativeProtein =>
      'The label names a protein made from fungi, fermentation, insects or algae, and no meat, poultry or seafood ingredient. FAT’s animal-production categories aren’t applied.',
    ProductIdentityKind.cultivated =>
      'The label says this product is cell-cultivated: grown from animal cells rather than from a slaughtered animal. It is an animal product, but not from a raised animal, so farm-level categories (feed, housing, welfare) describe the cell line’s source, if anything. Some states restrict its sale — see the state lookup.',
  };

  String get cannotEstablish => switch (kind) {
    ProductIdentityKind.conventional => '',
    ProductIdentityKind.plantBased || ProductIdentityKind.alternativeProtein =>
      'Whether the product was made on equipment shared with meat, or how much of each protein it contains. FAT did not test the product; a plant-based claim is the maker’s own statement.',
    ProductIdentityKind.blended =>
      'The share of meat versus plant protein, unless a percentage is printed.',
    ProductIdentityKind.cultivated =>
      'Which cell line was used, what growth medium fed the cells, or how much of the product is cultivated cells versus plant ingredients, unless printed.',
  };

  LabelSource get source => kind == ProductIdentityKind.cultivated
      ? LabelSources.fdaCultured
      : LabelSources.fdaPlantBased;
}

class ProductIdentityClassifier {
  ProductIdentityClassifier._();

  static const String _sep = '[\\s$dashes]+';

  static RegExp _re(String p) => RegExp(p, caseSensitive: false);

  static const List<String> animalWords = [
    'beef',
    'pork',
    'chicken',
    'turkey',
    'lamb',
    'veal',
    'bison',
    'venison',
    'duck',
    'goose',
    'goat',
    'mutton',
    'bacon',
    'ham',
    'prosciutto',
    'pepperoni',
    'salami',
    'anchovy',
    'anchovies',
    'salmon',
    'tuna',
    'shrimp',
    'prawn',
    'prawns',
    'fish',
    'crab',
    'lobster',
    'cod',
    'pollock',
    'tilapia',
    'catfish',
    'clam',
    'clams',
    'oyster',
    'oysters',
    'scallop',
    'scallops',
    'squid',
    'sardine',
    'sardines',
    'mackerel',
    'trout',
    'halibut',
    'haddock',
    'lard',
    'tallow',
    'gelatin',
    'collagen',
  ];

  static const List<String> eggDairyWords = [
    'egg',
    'eggs',
    'egg whites',
    'milk',
    'cheese',
    'whey',
    'casein',
    'butter',
    'cream',
    'yogurt',
  ];

  static const String _plantMarkerPattern =
      '(?<![A-Za-z])(?:plant${_sep}based|plant${_sep}powered|made${_sep}from${_sep}plants|meatless|meat${_sep}free|meat${_sep}alternative|vegan|veggie|vegetarian|contains${_sep}no${_sep}meat|no${_sep}meat|plant${_sep}protein)(?![A-Za-z])';
  static final RegExp _plantMarker = _re(_plantMarkerPattern);

  static final RegExp _feedClaim = _re(
    '(?<![A-Za-z])(?:(?:fed|raised${_sep}on)$_sep(?:an?$_sep)?(?:100\\s*%$_sep)?(?:all$_sep)?(?:vegetarian|plant${_sep}based|veggie|vegetable|grain)(?:$_sep)?(?:diet|feed|ration)?|(?:100\\s*%$_sep)?(?:all$_sep)?(?:vegetarian|plant${_sep}based|veggie|vegetable)(?:$_sep)?(?:fed|diet|feed|ration|grains?))(?![A-Za-z])',
  );

  static final RegExp _nonAnimalSpeciesUse = () {
    final species = animalWords.join('|');
    return _re(
      "(?<![A-Za-z])(?:beyond${_sep}meat|chick'?n|(?:$species)(?:$_sep)?(?:style|flavou?red|flavou?ring|flavou?r|free|less|substitute|alternative|analog(?:ue)?)|(?:no|not)$_sep(?:$species))(?![A-Za-z])",
    );
  }();

  static final RegExp _blendWord = _re(
    '(?<![A-Za-z])(?:blend|blended|made${_sep}with${_sep}plants?|\\d+\\s*%${_sep}plants?)(?![A-Za-z])',
  );
  static final RegExp _blendVegetable = _re(
    '(?<![A-Za-z])(?:mushrooms?|vegetables?|veggies?|plants?)(?![A-Za-z])',
  );

  static RegExp _wordRe(List<String> words) {
    final sorted = [...words]..sort((a, b) => b.length.compareTo(a.length));
    return _re('(?<![A-Za-z])(?:${sorted.map(w).join('|')})(?![A-Za-z])');
  }

  static final RegExp _animalRe = _wordRe(animalWords);
  static final RegExp _eggDairyRe = _wordRe(eggDairyWords);

  static final RegExp _markerWithObject = _re(
    "$_plantMarkerPattern(?:[\\s$dashes]+[A-Za-z']+){0,3}",
  );

  static List<String> _found(RegExp rx, String text) {
    final seen = <String>[];
    for (final m in rx.allMatches(text)) {
      final s = LabelEvidence.collapse(m.group(0)!).toLowerCase();
      if (!seen.contains(s)) seen.add(s);
    }
    return seen;
  }

  /// Blank out matched ranges (keeps UTF-16 offsets stable).
  static String _blank(RegExp rx, String text) =>
      text.replaceAllMapped(rx, (m) => ' ' * m.group(0)!.length);

  static String? _ingredientText(String text) {
    final ranges = LabelEvidence.ingredientRanges(text);
    if (ranges.isEmpty) return null;
    return ranges.map((r) => text.substring(r.start, r.end)).join(' , ');
  }

  static bool _plantProteinLeads(String ingredients) {
    final head = ingredients.split(RegExp(r'[,;]')).take(3).join(',');
    return LabelEvidence.findings(
      'Ingredients: $head',
      ProductType.meat,
    ).any((f) => f.id == 'plantProtein' && !f.isAbsenceClaim);
  }

  static List<String> _proteinWords(String text, String ruleId) {
    final rule = LabelEvidence.rules.where((r) => r.id == ruleId).firstOrNull;
    if (rule == null) return const [];
    return _found(
      _re('(?<![A-Za-z])(?:${rule.patterns.join('|')})(?![A-Za-z])'),
      text,
    );
  }

  static final RegExp _cultivatedPhrase = _re(
    '(?<![A-Za-z])(?:cell[\\s$dashes]*(?:cultivated|cultured)|lab[\\s$dashes]*grown|(?:cultivated|cultured)$_sep(?:chicken|poultry|pork|beef|meat|salmon|seafood|fish|turkey|duck|lamb)s?)(?![A-Za-z])',
  );

  static String? _cultivatedQuote(String text) {
    final m = _cultivatedPhrase.firstMatch(text);
    if (m == null) return null;
    return LabelEvidence.quote(
      text,
      TextRange16(m.start, m.end),
      sentence: false,
      lineOnly: true,
    );
  }

  static ProductIdentity classify(String scannedText) {
    final text = scannedText.replaceAll('­', '');
    final noFeed = _blank(_feedClaim, text);

    final marker = _plantMarker.firstMatch(noFeed);
    final hasMarker = marker != null;

    var animalText = _ingredientText(noFeed) ?? noFeed;
    animalText = _blank(_markerWithObject, animalText);
    animalText = _blank(_nonAnimalSpeciesUse, animalText);
    final animals = _found(_animalRe, animalText);
    final eggDairy = _found(_eggDairyRe, _ingredientText(noFeed) ?? '');

    final plantProteins = _proteinWords(noFeed, 'plantProtein');
    final altProteins = _proteinWords(noFeed, 'alternativeProtein');

    final quote = marker == null
        ? null
        : LabelEvidence.quote(
            noFeed,
            TextRange16(marker.start, marker.end),
            sentence: false,
            lineOnly: true,
          );

    ProductIdentity make(ProductIdentityKind k, {String? q, List<String>? a}) =>
        ProductIdentity(
          kind: k,
          animalIngredients: a ?? animals,
          eggDairyIngredients: eggDairy,
          plantProteins: plantProteins,
          alternativeProteins: altProteins,
          labelQuote: q,
        );

    if (CellCultivatedDetail.detect(text)) {
      return make(ProductIdentityKind.cultivated, q: _cultivatedQuote(text));
    }

    if (animals.isEmpty) {
      if (hasMarker)
        return make(ProductIdentityKind.plantBased, q: quote, a: const []);
      if (altProteins.isNotEmpty) {
        return make(ProductIdentityKind.alternativeProtein, a: const []);
      }
      final ing = _ingredientText(noFeed);
      if (ing != null && plantProteins.isNotEmpty && _plantProteinLeads(ing)) {
        return make(ProductIdentityKind.plantBased, a: const []);
      }
      return make(ProductIdentityKind.conventional);
    }

    final blendSaid = _blendWord.firstMatch(noFeed);
    final ing = _ingredientText(noFeed);
    final plantLeads = ing != null && _plantProteinLeads(ing);
    if (plantProteins.isNotEmpty &&
        (blendSaid != null || hasMarker || plantLeads)) {
      final q = blendSaid != null
          ? LabelEvidence.quote(
              noFeed,
              TextRange16(blendSaid.start, blendSaid.end),
              sentence: false,
              lineOnly: true,
            )
          : quote;
      return make(ProductIdentityKind.blended, q: q);
    }
    if (blendSaid != null &&
        _blendVegetable.hasMatch(noFeed) &&
        blendSaid.group(0)!.toLowerCase().startsWith('blend')) {
      return make(
        ProductIdentityKind.blended,
        q: LabelEvidence.quote(
          noFeed,
          TextRange16(blendSaid.start, blendSaid.end),
          sentence: false,
          lineOnly: true,
        ),
      );
    }
    return make(ProductIdentityKind.conventional);
  }
}
