// Seafood v1.1 (farmed salmon) detail lines.
//
// Every line here is a secondary line shown INSIDE an existing category row on
// the seafood results screen (and, for Cat. 5, on the share card). None of it
// changes a category status, the disclosure count, or the seafood index.
//
//   Cat. 1  Required Basics        — "Color added" line (21 CFR 73.35 / 73.75)
//   Cat. 2  Species Identity       — "wild Atlantic salmon" tripwire
//   Cat. 4  Country / Origin       — "wild Atlantic salmon" tripwire
//   Cat. 5  Farm / Vessel / Fishery — "Grown in: …" production-system line
//   Cat. 7  Processor              — SIMP coverage public-record line
//   Cat. 10 Production Method      — catch method + bycatch context
//                                    (seafood_bycatch.dart)
//
// Spec: FAT_Seafood_Spec_Addendum_v1.1_2026-09-29 (changes A, C, D, F).

import '../models/fat_models.dart';
import 'cell_cultivated_detail.dart';
import 'seafood_bycatch.dart';
import 'seafood_interpreter.dart';

/// NOAA Fisheries' Seafood Import Monitoring Program covers imports of 13
/// species groups: abalone, Atlantic cod, blue crab (Atlantic), dolphinfish
/// (mahi mahi), grouper, king crab (red), Pacific cod, red snapper, sea
/// cucumber, sharks, shrimp, swordfish and tuna.
///
/// Bare "snapper" is NOT covered (SIMP covers red snapper only), "black cod"
/// is sablefish, and rockfish / "Pacific snapper" are not red snapper.
class SIMPCoverage {
  SIMPCoverage._();

  static final RegExp _covered = RegExp(
    r'\b(tuna|albacore|skipjack|ahi|bigeye|bluefin|yellowfin|(?<!black )cod|codfish|'
    r'red snapper|grouper|mahi mahi|mahi-mahi|mahi|dolphinfish|'
    r'king crab|blue crab|abalone|sea cucumbers?|sharks?|shrimp|prawns?|'
    r'swordfish)\b',
  );

  /// Rockfish names, including West Coast rockfish sold as "Pacific
  /// (red) snapper". None of these is SIMP's red snapper.
  static final RegExp rockfishPattern =
      RegExp(r'\b(rockfish|pacific (red )?snapper)\b');

  /// The 13 SIMP species groups, as NOAA lists them.
  static const List<String> speciesGroups = [
    'abalone', 'Atlantic cod', 'blue crab (Atlantic)', 'dolphinfish (mahi mahi)', 'grouper',
    'king crab (red)', 'Pacific cod', 'red snapper', 'sea cucumber', 'sharks', 'shrimp',
    'swordfish', 'tuna',
  ];

  /// True when the detected species (e.g. "Yellowfin Tuna", "Atlantic Cod",
  /// "Shrimp") falls in one of the 13 SIMP species groups.
  static bool isCovered(String species) {
    final s = species.toLowerCase();
    if (rockfishPattern.hasMatch(s)) return false;
    return _covered.hasMatch(s);
  }
}

enum SeafoodDetailKind { info, flag }

/// Optional tappable link shown under a detail line (opens in the browser).
class SeafoodDetailLink {
  final String label;
  final String url;
  const SeafoodDetailLink(this.label, this.url);
}

class SeafoodDetailLine {
  final String text;
  final SeafoodDetailKind kind;
  final SeafoodDetailLink? link;
  const SeafoodDetailLine(this.text,
      [this.kind = SeafoodDetailKind.info, this.link]);

  @override
  String toString() => text;
}

class SeafoodDetailLines {
  SeafoodDetailLines._();

  // ── User-facing strings (kept verbatim for iOS parity) ──
  static const String grownInPrefix = 'Grown in: ';
  static const String grownInVague = 'not stated on label (marketing language only)';
  static const String certifiedFarmSuffix =
      ' — certified farm; site not identified from the label.';
  static const String colorAstaxanthin =
      'Color added (astaxanthin in feed) — declared as required by 21 CFR 73.35.';
  static const String colorCanthaxanthin =
      'Color added (canthaxanthin in feed) — declared as required by 21 CFR 73.75.';
  static const String colorGeneric =
      'Color added — declared as required by 21 CFR 73.35 / 73.75.';
  static const String colorNotFound =
      'No color-additive statement found on this label.';
  static const String simpCovered =
      "Covered by NOAA's Seafood Import Monitoring Program.";
  static String simpNotCovered(String speciesGroup) =>
      "$speciesGroup is not one of the 13 species groups covered by NOAA's Seafood Import Monitoring Program.";
  static const String wildAtlanticSalmonTripwire =
      'Label says wild Atlantic salmon; U.S. supply of Atlantic salmon is farm-raised (NOAA) — unverified.';

  /// Research link under each bycatch context line (never on the plain
  /// catch-method line). FAT Seafood Research Series Paper No. 7.
  static const SeafoodDetailLink researchLink = SeafoodDetailLink(
      SeafoodBycatch.researchLinkLabel, SeafoodBycatch.researchUrl);

  /// Header line of a service-case (placard) capture saved to History. Those
  /// records carry a summary, not label text, so no v1.1 label lines apply.
  static const String serviceCaseHeader =
      'FAT Service-Case Capture (loose seafood at a counter)';

  static const String baselineCaveat =
      'A photo cannot confirm that they were met.';

  /// Federal-baseline line for the seafood at-a-glance card. Most seafood is
  /// FDA-regulated; only catfish / Siluriformes are FSIS-inspected; loose fish
  /// at a service case is held to the AMS retail placard.
  static String baselineLine(FATResult r) {
    if (r.scannedText.startsWith(serviceCaseHeader)) {
      return 'USDA retail placard rules apply, as they do to loose seafood. $baselineCaveat';
    }
    if (r.isSiluriformes) {
      return 'USDA labeling rules apply, as they do to all catfish sold in the United States. $baselineCaveat';
    }
    return 'FDA labeling rules apply, as they do to most seafood sold in the United States. $baselineCaveat';
  }

  static String _norm(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();

  static final RegExp _ascOrBap = RegExp(r'\b(asc|bap)\b');

  // ── Cat. 5 — production system ──

  /// "Grown in: …" line, or null (wild fish, catfish, or nothing to say).
  static String? grownInLine(SeafoodProductionSystem? system, String scannedText) {
    if (system == null || system == SeafoodProductionSystem.notApplicableWild) {
      return null;
    }
    final t = _norm(scannedText);
    final status = SeafoodInterpreter.productionSystemStatus(system, t);
    final label = status == DisclosureStatus.partial
        ? grownInVague
        : system.grownInLabel;
    var line = '$grownInPrefix$label';
    if (_ascOrBap.hasMatch(t)) line += certifiedFarmSuffix;
    return line;
  }

  // ── Cat. 1 — color added ──

  static bool _isSalmonid(String species, String t) {
    final s = species.toLowerCase();
    return s.contains('salmon') ||
        s.contains('trout') ||
        t.contains('steelhead') ||
        t.contains('arctic char') ||
        RegExp(r'\bchar\b').hasMatch(t);
  }

  /// Color-additive line for farmed salmonids, or null when the rule does not
  /// apply (wild fish, non-salmonids, unknown method on anything but Atlantic
  /// salmon).
  static String? colorLine({
    required String? species,
    required SeafoodProductionMethod? method,
    required String scannedText,
  }) {
    if (species == null) return null;
    final t = _norm(scannedText);
    if (!_isSalmonid(species, t)) return null;
    final applies = method == SeafoodProductionMethod.farmRaised ||
        (method == null && species.toLowerCase().contains('atlantic salmon'));
    if (!applies) return null;
    if (t.contains('astaxanthin')) return colorAstaxanthin;
    if (t.contains('canthaxanthin')) return colorCanthaxanthin;
    if (t.contains('color added') ||
        t.contains('colour added') ||
        t.contains('artificial color')) {
      return colorGeneric;
    }
    return colorNotFound;
  }

  // ── Cat. 7 — SIMP ──

  static const _domesticMarkers = [
    'usa', 'u.s', 'united states', 'alaska', 'america',
  ];

  static final RegExp _productOf = RegExp(r'\bproduct of (?:the )?');

  /// Imported = a country of origin is stated and it is not the USA. Uses the
  /// Cat. 4 value when Known, otherwise a "product of …" statement in the text.
  static bool? _isImported(FATCategoryResult? origin, String t) {
    if (origin != null &&
        origin.status == DisclosureStatus.known &&
        origin.value != null) {
      final v = origin.value!.toLowerCase();
      return !_domesticMarkers.any(v.contains);
    }
    final m = _productOf.firstMatch(t);
    if (m != null) {
      final rest = t.substring(m.end);
      if (rest.trim().isEmpty) return null;
      return !_domesticMarkers.any(rest.startsWith);
    }
    return null;
  }

  /// Species group named in the "not covered" line ("Salmon", "Trout",
  /// otherwise the detected species name).
  static String speciesGroup(String species) {
    final s = species.toLowerCase();
    if (s.contains('salmon')) return 'Salmon';
    if (s.contains('trout')) return 'Trout';
    return species;
  }

  static String? simpLine({
    required String? species,
    required FATCategoryResult? origin,
    required String scannedText,
  }) {
    if (species == null) return null;
    final t = _norm(scannedText);
    if (_isImported(origin, t) != true) return null;
    // A generic "Crab" is covered only as king crab or blue crab; when the
    // label doesn't say which, stay silent rather than guess.
    if (species.toLowerCase() == 'crab') {
      if (t.contains('king crab') || t.contains('blue crab')) return simpCovered;
      return null;
    }
    // Same for snapper: SIMP covers red snapper only. A bare "Snapper" is
    // covered only when the label says "red snapper"; rockfish sold as
    // "Pacific (red) snapper" is never SIMP's red snapper. Stay silent
    // rather than guess.
    if (species.toLowerCase().contains('snapper')) {
      if (SIMPCoverage.rockfishPattern.hasMatch(t)) return null;
      if (species.toLowerCase() == 'snapper') {
        return t.contains('red snapper') ? simpCovered : null;
      }
    }
    return SIMPCoverage.isCovered(species)
        ? simpCovered
        : simpNotCovered(speciesGroup(species));
  }

  // ── Cat. 2 / Cat. 4 — wild Atlantic salmon tripwire ──

  static bool wildAtlanticSalmon({
    required String? species,
    required SeafoodProductionMethod? method,
  }) =>
      species != null &&
      species.toLowerCase() == 'atlantic salmon' &&
      method == SeafoodProductionMethod.wildCaught;

  // ── All lines for a result ──

  /// Detail lines per category for a seafood result. Empty for meat, for
  /// catfish / Siluriformes (fork unchanged), and for service-case captures.
  static Map<SeafoodCategory, List<SeafoodDetailLine>> forResult(FATResult r) {
    final out = <SeafoodCategory, List<SeafoodDetailLine>>{};
    if (!r.isSeafood) return out;
    if (r.scannedText.startsWith(serviceCaseHeader)) return out;

    void add(SeafoodCategory c, SeafoodDetailLine l) =>
        (out[c] ??= []).add(l);

    // Cell-cultivated awareness (cell_cultivated_detail.dart) — Cat. 10,
    // every seafood label incl. Siluriformes. Display only.
    void addCellCultivated() {
      if (CellCultivatedDetail.detect(r.scannedText)) {
        add(SeafoodCategory.productionMethodFeed,
            const SeafoodDetailLine(CellCultivatedDetail.line));
      }
    }

    if (r.isSiluriformes) {
      addCellCultivated();
      return out;
    }

    final speciesResult = r.seafoodCategories[SeafoodCategory.speciesIdentity];
    final species = speciesResult?.status == DisclosureStatus.known
        ? speciesResult?.value
        : null;

    final color = colorLine(
        species: species,
        method: r.productionMethod,
        scannedText: r.scannedText);
    if (color != null) {
      add(SeafoodCategory.regulatoryRequiredLanguage, SeafoodDetailLine(color));
    }

    if (wildAtlanticSalmon(species: species, method: r.productionMethod)) {
      const flag = SeafoodDetailLine(
          wildAtlanticSalmonTripwire, SeafoodDetailKind.flag);
      add(SeafoodCategory.speciesIdentity, flag);
      add(SeafoodCategory.countryOrigin, flag);
    }

    final grown = grownInLine(r.productionSystem, r.scannedText);
    if (grown != null) {
      add(SeafoodCategory.farmVesselFishery, SeafoodDetailLine(grown));
    }

    final simp = simpLine(
        species: species,
        origin: r.seafoodCategories[SeafoodCategory.countryOrigin],
        scannedText: r.scannedText);
    if (simp != null) {
      add(SeafoodCategory.processor, SeafoodDetailLine(simp));
    }

    // Cat. 10 — catch method, then bycatch context (seafood_bycatch.dart).
    final t = _norm(r.scannedText);
    final method = SeafoodBycatch.catchMethodLine(r.productionMethod, t);
    if (method != null) {
      add(SeafoodCategory.productionMethodFeed, SeafoodDetailLine(method));
    }
    for (final line in SeafoodBycatch.contextLines(
        species: species,
        method: r.productionMethod,
        origin: r.seafoodCategories[SeafoodCategory.countryOrigin],
        text: t)) {
      add(SeafoodCategory.productionMethodFeed,
          SeafoodDetailLine(line, SeafoodDetailKind.info, researchLink));
    }
    // Cat. 14 Quality & Handling — additives the label discloses.
    for (final a in SeafoodAdditiveDetector.detect(r.scannedText)) {
      add(
        SeafoodCategory.qualityHandling,
        SeafoodDetailLine(SeafoodAdditiveDetector.line(a)),
      );
    }
    addCellCultivated();
    return out;
  }
}

/// Seafood additive detection. Display only (Cat. 14 detail lines) — no new
/// category, no status or count change. Ordered most-specific first; matched
/// text is consumed so "sodium tripolyphosphate" is not re-reported as
/// "phosphate". Variants of one additive share a name and are reported once.
/// Keyword list kept identical to iOS SeafoodCredibilityInfo.additiveKeywords.
class SeafoodAdditiveHit {
  final String name;
  final String concern;
  const SeafoodAdditiveHit(this.name, this.concern);
}

class SeafoodAdditiveDetector {
  SeafoodAdditiveDetector._();

  static const List<(String, String, String)> additiveKeywords = [
    (
      'sodium tripolyphosphate',
      'Sodium tripolyphosphate (STPP)',
      'Phosphate soak that helps seafood hold water; it must be declared as an ingredient.',
    ),
    (
      'tripolyphosphate',
      'Sodium tripolyphosphate (STPP)',
      'Phosphate soak that helps seafood hold water; it must be declared as an ingredient.',
    ),
    (
      'stpp',
      'Sodium tripolyphosphate (STPP)',
      'Phosphate soak that helps seafood hold water; it must be declared as an ingredient.',
    ),
    (
      'phosphate',
      'Phosphate treatment',
      'Phosphate treatments help seafood retain moisture, which can add water weight.',
    ),
    (
      'sodium bisulfite',
      'Sodium bisulfite',
      'Sulfite used on shrimp to prevent black spot (melanosis); declared when 10 ppm or more.',
    ),
    (
      'sodium metabisulfite',
      'Sodium metabisulfite',
      'Sulfite used on shrimp to prevent black spot (melanosis); declared when 10 ppm or more.',
    ),
    (
      'sulfite',
      'Sulfite preservative',
      'Sulfites prevent discoloration; declared when 10 ppm or more.',
    ),
    (
      'carbon monoxide',
      'Carbon monoxide (CO) treatment',
      'Keeps fish red or pink; color then no longer shows how fresh it is.',
    ),
    (
      'treated with co',
      'Carbon monoxide (CO) treatment',
      'Keeps fish red or pink; color then no longer shows how fresh it is.',
    ),
    (
      'tasteless smoke',
      'Carbon monoxide (CO) treatment',
      'Keeps fish red or pink; color then no longer shows how fresh it is.',
    ),
    (
      'added water',
      'Added water',
      'Water added during processing is part of the weight you pay for.',
    ),
    (
      'contains water',
      'Added water',
      'Water added during processing is part of the weight you pay for.',
    ),
    ('salt added', 'Salt added', 'Salt added during processing.'),
    (
      'sodium solution',
      'Sodium solution',
      'A salt or sodium-based solution was injected or soaked into the product.',
    ),
  ];

  static const String prefix = 'Additive disclosed: ';
  static String line(SeafoodAdditiveHit h) => '$prefix${h.name} — ${h.concern}';

  static final RegExp _negation = RegExp(
    r'(?:\b(?:no|not|never|without|zero)|\bfree\s+(?:of|from))\s+(?:added\s+)?(?:[a-z]+\s+(?:or|and)\s+)?$',
  );

  static List<SeafoodAdditiveHit> detect(String scannedText) {
    final t = scannedText
        .toLowerCase()
        .replaceAll(RegExp(r'[\-\u2010\u2011\u2012\u2013\u2014]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ');
    final consumed = <(int, int)>[];
    final out = <SeafoodAdditiveHit>[];
    for (final (pattern, name, concern) in additiveKeywords) {
      final rx = RegExp('\\b${RegExp.escape(pattern)}s?\\b');
      for (final m in rx.allMatches(t)) {
        if (consumed.any((c) => m.start < c.$2 && c.$1 < m.end)) continue;
        consumed.add((m.start, m.end));
        final start = m.start - 30 < 0 ? 0 : m.start - 30;
        final before = t.substring(start, m.start);
        final after = t.substring(m.end);
        final negated = _negation.hasMatch(before);
        final freeAfter = after.startsWith(' free') || after.startsWith('free');
        if (negated || freeAfter) continue;
        if (!out.any((h) => h.name == name)) {
          out.add(SeafoodAdditiveHit(name, concern));
        }
      }
    }
    return out;
  }
}

