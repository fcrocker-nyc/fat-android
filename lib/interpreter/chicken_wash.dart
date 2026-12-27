// Antimicrobial wash on raw chicken.
//
// Shown under Processor on every raw chicken scan. Never says a wash was used
// on this package: washes are processing aids (listed in USDA Directive
// 7120.1), and labels do not have to name them.
//
// Mirrors iOS ChickenWash.swift; identical strings.

import '../models/fat_models.dart';

class ChickenWash {
  ChickenWash._();

  static const String title = 'Antimicrobial wash';
  static const String body =
      'Raw chicken is often treated with an antimicrobial wash, such as peracetic acid or chlorine, to reduce bacteria. This is not an antibiotic given to the bird. USDA does not require the label to mention these washes, so FAT can’t tell whether one was used on this chicken.';

  static final RegExp _cooked = RegExp(
      r'\b(?<!not )(?:fully cooked|pre-?cooked|ready[- ]to[- ]eat|rotisserie|smoked|jerky|canned|heat (?:and|&) (?:serve|eat)|lunch ?meat)\b',
      caseSensitive: false);

  static bool applies(FATResult result) {
    if (result.isSeafood ||
        result.isPreparedFood ||
        result.categories[FATCategory.species]?.value != 'Chicken') {
      return false;
    }
    return !_cooked
        .hasMatch(result.scannedText.replaceAll(RegExp(r'\s+'), ' '));
  }
}
