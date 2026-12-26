// Brand and product name at the top of a result.
//
// The brand comes from FAT's brand list (BrandResolver). The product name is a
// line quoted from the scanned text, never composed or completed by FAT. When
// nothing on the label reads like a product name, the screen says so.
//
// Mirrors iOS ResultName.swift; identical strings.

class ResultName {
  ResultName._();

  static const String brandMissing =
      'Brand not recognized';
  static const String brandMissingNote =
      'FAT could not match the words in the photo to a brand on its list. The brand may still be on the package.';
  static const String brandNote =
      'Matched to FAT’s brand list from words on the label.';
  static const String productMissing =
      'Product name not read';
  static const String productMissingNote =
      'FAT could not pick out a product name in the photo.';
  static const String productNote =
      'As read from the photo. Check it against the package.';

  /// A saved fish-counter scan stores FAT's own summary, not label text.
  static const String _counterHeader = 'FAT Service-Case Capture';
  static const String _counterName = 'Market name displayed: ';

  static const String _species =
      r'beef|pork|chicken|turkey|lamb|veal|bison|venison|duck|goat|salmon|tuna|shrimp|prawns?|lobster|crab|scallops?|oysters?|mussels?|clams?|cod|halibut|tilapia|catfish|swai|basa|mahi|swordfish|snapper|grouper|trout|pollock|flounder|sole|perch|walleye|sardines?|anchov(?:y|ies)|mackerel|herring|squid|calamari|octopus|branzino|barramundi|haddock|rockfish|surimi';

  static const String _product =
      r'ground|steaks?|breasts?|thighs?|wings?|drumsticks?|tenders?|tenderloins?|chops?|ribs?|ribeyes?|rib eye|roasts?|loins?|sirloin|brisket|chuck|flank|shanks?|strips?|cutlets?|fillets?|filets?|portions?|patt(?:y|ies)|burgers?|hamburger|meatballs?|sausages?|bacon|ham|hot dogs?|franks?|frankfurters?|bratwurst|kielbasa|salami|pepperoni|bologna|pastrami|jerky|nuggets?|stew|soup|chowder|pizza|pot pie|burritos?|lasagna|ravioli|dumplings?|sticks|cakes?|whole';

  /// Lines that are label boilerplate or claims, not a name.
  static const String _notAName =
      r'ingredients?|contains?|inspected|department|agriculture|keep|refrigerat\w*|freeze|thaw|cook\w*|wash|temperature|handling|serving|servings|calories|net wt|net weight|distributed|manufactured|packed|product of|sell by|use by|best (?:by|before)|raised|fed|never|no|without|antibiotics?|hormones?|certified|process verified|minimally|may|not|www|https?|established|est|recipe|instructions';

  static const String _companyWord =
      r'farms?|ranch|foods|company|co|inc|llc|corp|packing|seafoods|brands';

  static final Map<String, RegExp> _patterns = {};

  static bool _has(String words, String line) => _patterns
      .putIfAbsent(
          words,
          () => RegExp(
              '(?<![\\p{L}\\p{N}])(?:$words)(?![\\p{L}\\p{N}])',
              caseSensitive: false,
              unicode: true))
      .hasMatch(line);

  /// The product name as printed, or null when no line reads like one.
  static String? product(String scannedText) {
    final lines = scannedText
        .split(RegExp(r'[\r\n\u2028\u2029]'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    if (lines.isNotEmpty && lines.first.startsWith(_counterHeader)) {
      for (final l in lines) {
        if (l.startsWith(_counterName)) return l.substring(_counterName.length);
      }
      return null;
    }

    // An ingredients list names meats that are not the product.
    final candidates = <String?>[];
    var skip = 0;
    for (final line in lines) {
      if (_has(r'ingredients?', line)) skip = 7;
      candidates.add(skip == 0 && _couldBeName(line) ? line : null);
      if (skip > 0) skip--;
    }

    // Best: one line, or two short neighboring lines, naming both the animal
    // and the cut or product.
    int words(String s) => s.split(' ').where((w) => w.isNotEmpty).length;
    for (var i = 0; i < candidates.length; i++) {
      final line = candidates[i];
      if (line == null) continue;
      if (_has(_species, line) && _has(_product, line)) return line;
      final next = i + 1 < candidates.length ? candidates[i + 1] : null;
      if (next != null &&
          !_has(_companyWord, line) &&
          !_has(_companyWord, next) &&
          words(line) <= 3 &&
          words(next) <= 3 &&
          !(_has(_species, next) && _has(_product, next)) &&
          ((_has(_product, line) && _has(_species, next)) ||
              (_has(_species, line) && _has(_product, next)))) {
        return '$line $next';
      }
    }
    // Otherwise a line naming the cut or product ("Ribeye Steak"), then one
    // naming only the animal ("Atlantic Salmon").
    for (final kind in const [_product, _species]) {
      for (final line in candidates) {
        if (line != null && _has(kind, line) && !_has(_companyWord, line)) {
          return line;
        }
      }
    }
    return null;
  }

  static bool _couldBeName(String line) =>
      line.length <= 60 &&
      ','.allMatches(line).length < 2 &&
      !line.endsWith('.') &&
      !_has(_notAName, line);
}
