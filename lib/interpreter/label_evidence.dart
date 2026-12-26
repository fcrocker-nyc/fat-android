// Label evidence: ingredient & additive explanations, formed / reformed /
// reconstructed meat, binding enzymes, and the data the product-identity
// classifier uses.
//
// DISPLAY ONLY. Everything here is derived from the saved scanned text at
// display time: nothing is persisted, and nothing changes a category status,
// the "X of 16" count, or any index. A disclosed ingredient or processing
// method is explained, never penalized.
//
// Every finding is an evidence card with four parts:
//   A. What the label says   — the words exactly as the scanner read them
//                              (from the ORIGINAL OCR text; only runs of
//                              whitespace and line breaks are collapsed)
//   B. What it means
//   C. What the label cannot establish
//   D. Official source
//
// Matching only fires on words printed on the label. Nothing is inferred
// from a product's shape or appearance.
//
// Mirrors iOS LabelEvidence.swift. The rule table and sources
// (label_evidence_rules.g.dart) are generated from the Swift file so every
// string is identical; Dart strings are UTF-16 like NSString, so offsets match.

import '../models/fat_models.dart';

part 'label_evidence_rules.g.dart';

enum LabelFindingGroup {
  processing,
  waterSolution,
  additive,
  protein;

  String get heading => switch (this) {
    LabelFindingGroup.processing => 'Processing',
    LabelFindingGroup.waterSolution => 'Water & solutions',
    LabelFindingGroup.additive => 'Ingredients & additives',
    LabelFindingGroup.protein => 'Proteins',
  };
}

class LabelSource {
  final String title;
  final String url;
  const LabelSource({required this.title, required this.url});
}

class LabelFinding {
  final String id;
  final LabelFindingGroup group;
  final String title;
  final String labelQuote;
  final bool isAbsenceClaim;
  final String meaning;
  final String cannotEstablish;
  final LabelSource source;
  const LabelFinding({
    required this.id,
    required this.group,
    required this.title,
    required this.labelQuote,
    required this.isAbsenceClaim,
    required this.meaning,
    required this.cannotEstablish,
    required this.source,
  });
}

class LabelEvidenceRule {
  final String id;
  final LabelFindingGroup group;
  final String title;
  final List<String> patterns;
  final bool ingredientScopeOnly;
  final bool quotesSentence;
  final bool seafoodOnly;
  final String meaning;
  final String cannotEstablish;
  final LabelSource source;
  const LabelEvidenceRule({
    required this.id,
    required this.group,
    required this.title,
    required this.patterns,
    this.ingredientScopeOnly = false,
    this.quotesSentence = false,
    this.seafoodOnly = false,
    required this.meaning,
    required this.cannotEstablish,
    required this.source,
  });
}

/// Hyphen variants OCR produces (ASCII, Unicode hyphen, non-breaking hyphen,
/// figure dash, en dash, em dash).
const String dashes = r'\-‐‑‒–—';

/// A phrase whose words may be separated by spaces, line breaks or hyphens.
String w(String phrase) => phrase
    .split(' ')
    .where((p) => p.isNotEmpty)
    .map(RegExp.escape)
    .join('[\\s$dashes]+');

class TextRange16 {
  final int start;
  final int end;
  const TextRange16(this.start, this.end);
  int get length => end - start;
  bool overlaps(TextRange16 o) => start < o.end && o.start < end;
  bool within(TextRange16 o) => start >= o.start && end <= o.end;
}

class LabelEvidence {
  LabelEvidence._();

  static List<LabelEvidenceRule> get rules => labelEvidenceRules;

  static RegExp _re(String p) => RegExp(p, caseSensitive: false);

  static final Map<String, List<RegExp>> _compiled = {
    for (final r in labelEvidenceRules)
      r.id: [
        for (final p in r.patterns) _re('(?<![A-Za-z])(?:$p)(?![A-Za-z])'),
      ],
  };

  static final RegExp _negationBefore = _re(
    '(?:\\b(?:no|not|never|non|without|zero)|\\bfree[\\s$dashes]+(?:of|from)|(?<![0-9.,])0(?:\\.0+)?[\\s]*%)[\\s$dashes]*(?:added[\\s$dashes]+)?(?:artificial[\\s$dashes]+)?(?:or[\\s$dashes]+\\w+[\\s$dashes]+)?\$',
  );
  static final RegExp _negationAfter = _re(
    '^[\\s$dashes]*(?:free\\b|not[\\s$dashes]+added\\b)',
  );
  static final RegExp _negatedListBefore = _re(
    '\\b(?:no|without)[\\s$dashes]+(?:added[\\s$dashes]+)?(?:[a-z]+[\\s$dashes]+){0,3}(?:or|and|&)[\\s$dashes]*\$',
  );

  static final RegExp _ingredientsHeader = _re(
    '(?:^|\\n)[ \\t]*ingredients?\\b[ \\t]*:?|\\bingredients?[ \\t]*:',
  );
  static final RegExp _stopRe = _re(
    '\\b(?:contains(?![\\s]+(?:less[\\s]+than[\\s]+)?\\d)|allergens?|keep[\\s]+refrigerated|keep[\\s]+frozen|safe[\\s]+handling|distributed[\\s]+by|packed[\\s]+by|packed[\\s]+for|manufactured[\\s]+(?:by|for)|produced[\\s]+by|net[\\s]+wt|net[\\s]+weight|inspected[\\s]+and[\\s]+passed|u\\.s\\.[\\s]+inspected|nutrition[\\s]+facts|product[\\s]+of|sell[\\s]+by|use[\\s]+by|best[\\s]+by)\\b',
  );
  static final RegExp _continuation = _re(
    '\\.[\\s]*(?:contains[\\s]+(?:less[\\s]+than[\\s]+)?\\d|\\d+(?:\\.\\d+)?[\\s]*%[\\s]+or[\\s]+less)',
  );
  static final RegExp _solutionStatement = _re(
    '\\bsolution[\\s]+(?:of|containing|made[\\s]+(?:of|from|with))[\\s:]',
  );

  static bool _isDigit(int c) => c >= 0x30 && c <= 0x39;

  /// UTF-16 ranges holding an ingredient statement or the ingredient list of
  /// an added-solution statement.
  static List<TextRange16> ingredientRanges(String text) {
    final out = <TextRange16>[];
    TextRange16 runToStop(int start, bool sentenceStop) {
      var end = text.length;
      final m = _stopRe.firstMatch(text.substring(start));
      if (m != null) end = start + m.start;
      // A period that ends a sentence (not a decimal point) ends the
      // statement — unless an ingredient statement continues with
      // "Contains 2% or less of …".
      for (var i = start; i < end; i++) {
        if (text.codeUnitAt(i) == 0x2E) {
          final next = i + 1 < text.length ? text.codeUnitAt(i + 1) : 0x20;
          if (!_isDigit(next)) {
            if (sentenceStop || _continuation.matchAsPrefix(text, i) == null) {
              end = i;
              break;
            }
          }
        }
      }
      return TextRange16(start, end < start ? start : end);
    }

    for (final m in _ingredientsHeader.allMatches(text)) {
      out.add(runToStop(m.end, false));
    }
    for (final m in _solutionStatement.allMatches(text)) {
      out.add(runToStop(m.end, true));
    }
    return out;
  }

  static const Set<int> _itemDelims = {
    0x2C,
    0x3B,
    0x28,
    0x29,
    0x5B,
    0x5D,
    0x3A,
  };
  static const int _maxSide = 70;

  /// Footnote and bullet marks (* † ‡ •). One after a claim starts a
  /// different statement, so a quote never runs past it.
  static const Set<int> _footnoteMarks = {0x2A, 0x2020, 0x2021, 0x2022};

  /// Collapse whitespace runs (incl. line breaks) to one space.
  static String collapse(String s) => s.replaceAll(RegExp(r'\s+'), ' ').trim();

  static bool _isSentencePeriod(String t, int i) {
    if (t.codeUnitAt(i) != 0x2E) return false;
    final prev = i > 0 ? t.codeUnitAt(i - 1) : 0x20;
    final next = i + 1 < t.length ? t.codeUnitAt(i + 1) : 0x20;
    if (_isDigit(prev) && _isDigit(next)) return false;
    if (next != 0x20 && next != 0x0A && next != 0x0D && i + 1 < t.length) {
      return false;
    }
    return true;
  }

  /// The enclosing ingredient item (or sentence) of a match, verbatim from
  /// the original OCR text with whitespace collapsed.
  static String quote(
    String text,
    TextRange16 range, {
    required bool sentence,
    bool lineOnly = false,
    bool endAtLine = false,
    TextRange16? clip,
  }) {
    final clipLo = clip?.start ?? 0;
    final clipHi = clip?.end ?? text.length;
    final lo = (range.start - _maxSide).clamp(clipLo, text.length);
    final hi = (range.end + _maxSide).clamp(0, clipHi);
    var s = range.start;
    while (s > lo) {
      final c = text.codeUnitAt(s - 1);
      if (!sentence && _itemDelims.contains(c)) break;
      // A sentence quote never reaches back across a line break: the line
      // above is usually the product name, not the same sentence.
      if (sentence && (c == 0x3B || c == 0x0A || c == 0x0D)) break;
      if (lineOnly && (c == 0x0A || c == 0x0D)) break;
      if (_isSentencePeriod(text, s - 1)) break;
      s--;
    }
    var e = range.end;
    while (e < hi) {
      final c = text.codeUnitAt(e);
      if (_footnoteMarks.contains(c)) break;
      if (!sentence && _itemDelims.contains(c)) break;
      if (sentence && c == 0x3B) break;
      if ((lineOnly || endAtLine) && (c == 0x0A || c == 0x0D)) break;
      if (_isSentencePeriod(text, e)) break;
      e++;
    }
    bool isBoundary(int i) {
      final c = text.codeUnitAt(i);
      return c == 0x3B ||
          c == 0x0A ||
          c == 0x0D ||
          _footnoteMarks.contains(c) ||
          _isSentencePeriod(text, i) ||
          (!sentence && _itemDelims.contains(c));
    }

    final cutLeft = s == lo && lo > clipLo && !isBoundary(lo - 1);
    final cutRight = e == hi && hi < clipHi && !isBoundary(hi);
    var q = collapse(text.substring(s, e));
    if (cutLeft) q = '…$q';
    if (cutRight) q = '$q…';
    return q;
  }

  /// Findings for a label, one per rule, in rule order. Rules consume the
  /// text they match so a later, more general rule ("phosphates") does not
  /// re-report what an earlier, specific one ("STPP") already explained.
  static List<LabelFinding> findings(
    String scannedText,
    ProductType productType,
  ) {
    final text = scannedText.replaceAll('­', '');
    final scopes = ingredientRanges(text);
    final consumed = <TextRange16>[];
    final out = <LabelFinding>[];

    bool isNegated(TextRange16 r) {
      var s = r.start;
      final lo = (s - 60).clamp(0, text.length);
      while (s > lo) {
        final c = text.codeUnitAt(s - 1);
        if (c == 0x2C ||
            c == 0x3B ||
            c == 0x28 ||
            c == 0x3A ||
            _isSentencePeriod(text, s - 1)) {
          break;
        }
        s--;
      }
      final before = text.substring(s, r.start);
      if (_negationBefore.hasMatch(before)) return true;
      if (_negatedListBefore.hasMatch(before)) return true;
      final afterEnd = (r.end + 20).clamp(0, text.length);
      return _negationAfter.hasMatch(text.substring(r.end, afterEnd));
    }

    TextRange16? scopeOf(TextRange16 r) =>
        scopes.where((sc) => r.within(sc)).firstOrNull;
    // Sentence rules quote the whole statement across line breaks. Item
    // quotes stay inside their ingredient statement, or on their own line
    // when outside one (OCR lines are separate label lines).
    String q(TextRange16 r, LabelEvidenceRule rule) {
      if (rule.quotesSentence) {
        // "Retained water" ends its statement, and labels rarely print a
        // period after it, so the next line is another claim.
        return quote(text, r,
            sentence: true, endAtLine: rule.id == 'retainedWater');
      }
      final sc = scopeOf(r);
      if (sc != null) return quote(text, r, sentence: false, clip: sc);
      return quote(text, r, sentence: false, lineOnly: true);
    }

    for (final rule in labelEvidenceRules) {
      if (rule.seafoodOnly && productType != ProductType.seafood) continue;
      String? positive;
      String? absence;
      final matched = <TextRange16>[];
      for (final rx in _compiled[rule.id] ?? const <RegExp>[]) {
        for (final m in rx.allMatches(text)) {
          final r = TextRange16(m.start, m.end);
          if (r.length == 0) continue;
          if (consumed.any((c) => c.overlaps(r))) continue;
          if (rule.ingredientScopeOnly && !scopes.any((sc) => r.within(sc)))
            continue;
          matched.add(r);
          if (isNegated(r)) {
            absence ??= q(r, rule);
          } else {
            positive ??= q(r, rule);
          }
        }
      }
      consumed.addAll(matched);
      if (positive != null) {
        out.add(
          LabelFinding(
            id: rule.id,
            group: rule.group,
            title: rule.title,
            labelQuote: positive,
            isAbsenceClaim: false,
            meaning: rule.meaning,
            cannotEstablish: rule.cannotEstablish,
            source: rule.source,
          ),
        );
      } else if (absence != null) {
        out.add(
          LabelFinding(
            id: rule.id,
            group: rule.group,
            title: absenceTitle(rule),
            labelQuote: absence,
            isAbsenceClaim: true,
            meaning: absenceMeaning(rule),
            cannotEstablish:
                'Whether the claim is true. This is the processor’s own statement; FAT did not test the product, and the label names no independent check.',
            source: rule.source,
          ),
        );
      }
    }
    return out;
  }

  /// "Label says: no retained water". The rule title's first letter is
  /// lowered unless the title opens with an acronym.
  static String absenceTitle(LabelEvidenceRule rule) {
    final t = rule.title;
    final acronym = RegExp(r'^.\p{Lu}', unicode: true).hasMatch(t);
    final lowered =
        acronym ? t : '${t.substring(0, 1).toLowerCase()}${t.substring(1)}';
    return 'Label says: no $lowered';
  }

  static String absenceMeaning(LabelEvidenceRule rule) =>
      'The label states this is not in the product. That is an affirmative claim of absence — different from a label that simply doesn’t mention it. About the ingredient: ${rule.meaning}';
}
