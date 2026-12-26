// Foods with meat, poultry or seafood as one ingredient.
//
// A pizza or a stew can name several animals. A raising claim is tied to one
// of them only where the label itself puts the two together ("organic
// chicken"). Display only; no status or count change.
//
// Mirrors iOS IngredientMeats.swift; identical strings.

import '../models/fat_models.dart';
import 'prepared_food.dart';

class IngredientMeats {
  IngredientMeats._();

  static const String noticeTitle = 'Food with meat as an ingredient';
  static const String notice =
      'Labels on foods like this do not have to say how the animals were raised. FAT counts only the categories that apply.';
  static const String seafoodNoticeTitle = 'Food with seafood as an ingredient';
  static const String seafoodNotice =
      'Labels on foods like this do not have to say where or how each kind of seafood was caught or raised. FAT counts only the categories that apply.';

  static String foldedLine(int count, {required bool others}) {
    final noun = count == 1 ? 'category doesn’t' : 'categories don’t';
    return '$count ${others ? 'other ' : ''}$noun apply to prepared foods';
  }

  static const String _claims =
      r'organic|(?:100% )?grass[- ]?fed|grass[- ]?finished|pasture[- ]?raised|free[- ]?range|free[- ]?roaming|cage[- ]?free|antibiotic[- ]?free|hormone[- ]?free|humanely[- ]raised|certified humane|angus|wagyu|berkshire|heritage';
  static const String _raisedWithout =
      r'(?:raised |grown )?without (?:any |the use of )?(?:added )?(?:antibiotics|hormones)|raised on pasture|fed (?:an? )?(?:all )?vegetarian diet';
  static const String _cuts =
      r'(?: (?:breast|thigh|leg|rib|white|dark|meat|sausage|topping))*';

  /// One line for each animal on the label, with the claim made about it.
  static List<String> lines(FATResult result) {
    if (result.isSeafood || !result.isPreparedFood) return const [];
    final text = result.scannedText.replaceAll(RegExp(r'\s+'), ' ');
    final out = <String>[];
    PreparedFoodDetector.speciesKeywords.forEach((display, keywords) {
      final animal = '(?:${keywords.join('|')})';
      if (_first('\\b$animal\\b', text) == null) return;
      final claim =
          _first('\\b(?:(?:$_claims),? (?:and )?)+$animal\\b', text) ??
              _first('\\b$animal\\b$_cuts ?[(,]? ?(?:$_raisedWithout)\\b', text);
      out.add(claim == null
          ? '$display: the label does not tie a raising claim to it.'
          : '$display: the label says “$claim”.');
    });
    return out;
  }

  static String? _first(String pattern, String text) =>
      RegExp(pattern, caseSensitive: false).firstMatch(text)?.group(0);
}
