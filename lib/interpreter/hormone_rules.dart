// Animals that federal rules do not allow to be given growth hormones.
//
// Detail lines for the Hormones category, shown whether or not the label
// mentions hormones. The lines are display only; [HormoneRules.noHormoneClaim]
// is also what LabelInterpreter uses to read the claim.
//
// Sources, checked December 2026:
// - FDA, "Steroid Hormone Implants Used for Growth in Food-Producing Animals":
//   approved for beef cattle and sheep; none approved for growth in dairy
//   cows, veal calves, pigs or poultry.
// - USDA labeling terms: hormones are not allowed in raising poultry.
// - USDA animal-raising claims slides (2021): federal law permits some
//   hormones in swine, such as for gestation, so pork labels no longer need
//   the "Federal regulations prohibit" statement. Do not write that all
//   hormones are banned in pigs.
// - 21 CFR 558.500: ractopamine is approved for swine, cattle and turkeys. It
//   is not a hormone, so pork and turkey must not read as free of growth drugs.
//
// Beef and lamb get no line of their own: growth hormones are allowed there.
// In a food that mixes them with another animal they do, so that the rule for
// that animal is not read as covering the whole food.
//
// Mirrors iOS HormoneRules.swift; identical strings.

import '../models/fat_models.dart';

class HormoneRules {
  HormoneRules._();

  static const String sourceTitle =
      'FDA: hormones used for growth in food animals';
  static const String sourceUrl =
      'https://www.fda.gov/AnimalVeterinary/SafetyHealth/ProductSafetyInformation/ucm055436.htm';

  static const String _poultry =
      'Federal rules do not allow hormones in raising';

  static List<String> lines(FATResult result) {
    if (result.isSeafood) return const [];
    final animals = _animals(result);
    final lines = animals.map(_rule).whereType<String>().toList();
    if (lines.isEmpty) return const [];
    final allowed = animals.where((a) => a == 'Beef' || a == 'Lamb');
    if (allowed.isNotEmpty) {
      lines.add(
          'This does not cover the ${allowed.join(' or ').toLowerCase()} in this product: FDA has approved growth hormone implants for beef cattle and sheep.');
    }
    if (noHormoneClaim(result.scannedText) != null) {
      lines.add(animals.every((a) => _rule(a) != null)
          ? 'The label’s “no hormones” claim does not set this product apart: growth hormones are not allowed for this kind of animal under any brand.'
          : 'This product contains more than one kind of animal. A “no hormones” claim means little for the animals those rules cover, because growth hormones are not allowed for them under any brand.');
    }
    return lines;
  }

  static String? _rule(String animal) {
    switch (animal) {
      case 'Chicken':
        return '$_poultry chickens.';
      case 'Duck':
        return '$_poultry ducks.';
      case 'Goose':
        return '$_poultry geese.';
      case 'Turkey':
        return '$_poultry turkeys. This does not mean no growth drug was used: ractopamine, which is not a hormone, is allowed in turkeys.';
      case 'Pork':
        return 'Federal rules do not allow hormones to be used to make pigs grow. Some hormones are allowed for managing breeding in female pigs. Ractopamine, a growth drug that is not a hormone, is also allowed in pigs.';
      case 'Veal':
        return 'No hormone implant is approved for growth in veal calves.';
      case 'Bison':
      case 'Goat':
        return 'FDA has approved growth hormone implants only for beef cattle and sheep, not for ${animal == 'Goat' ? 'goats' : 'bison'}.';
      default:
        return null;
    }
  }

  /// The animals FAT read on the label. Veal is stored as Beef, and the
  /// scanner has no species value for duck, goose, goat or bison.
  static List<String> _animals(FATResult result) {
    final value = result.categories[FATCategory.species]?.value;
    const contains = 'Contains: ';
    if (value != null && value.startsWith(contains)) {
      return value.substring(contains.length).split(', ');
    }
    final text = result.scannedText;
    if (value == 'Beef') {
      return _has('veal', text) && !_has('beef', text)
          ? const ['Veal']
          : const ['Beef'];
    }
    if (value != null) return [value];
    return const ['Duck', 'Goose', 'Goat', 'Bison']
        .where((a) => _has(a, text))
        .toList();
  }

  static const String _kind =
      r'(?:(?:added|artificial|synthetic|growth) ){0,2}';

  static final RegExp _claim = RegExp(
      r'\b(?:'
              r'no (?:antibiotics?(?:,| or| and|, or|, and) (?:no )?)?KINDhormones?(?: (?:added|administered|given|ever))?(?! (?:used in accordance|(?:are |is )?approved))'
              r'|(?:raised |grown )?without (?:the use of )?(?:any )?(?:antibiotics?(?:,| or| and|, or|, and) )?KINDhormones?'
              r'|never (?:ever )?(?:given |administered |fed )?(?:any )?KINDhormones?'
              r'|hormone[- ]free)\b'
          .replaceAll('KIND', _kind),
      caseSensitive: false);

  /// A "no hormones" claim as printed, or null. Statements of the rule itself
  /// ("no hormones used in accordance with federal regulations", "no hormones
  /// approved for use in poultry") are not claims.
  static String? noHormoneClaim(String text) =>
      _claim.firstMatch(_oneLine(text))?.group(0);

  static String _oneLine(String text) => text.replaceAll(RegExp(r'\s+'), ' ');

  static bool _has(String word, String text) =>
      RegExp('\\b(?:$word)\\b', caseSensitive: false).hasMatch(_oneLine(text));
}
