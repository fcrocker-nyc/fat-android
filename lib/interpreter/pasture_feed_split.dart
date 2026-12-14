// Pasture and feed (Appendix F, screen F.4).
//
// Two different things, kept apart on screen:
//   • Raising environment — where the animal lived: pasture-raised, outdoor
//     access, free-range.
//   • Diet — what it ate: grass-fed, grass-finished, grain-finished.
// One does not prove the other. Each claim earns disclosure credit once:
// raising-environment claims under Animal Welfare, diet claims under Feed.
//
// Mirrors iOS PastureFeedSplit.swift; identical strings.

class PastureFeedSplit {
  /// Claims found, in a fixed order, as short display names.
  final List<String> raisingEnvironment;
  final List<String> diet;

  const PastureFeedSplit({required this.raisingEnvironment, required this.diet});

  bool get hasFindings => raisingEnvironment.isNotEmpty || diet.isNotEmpty;

  static const String title = 'Pasture and feed';
  static const String environmentHeading = 'Raising environment';
  static const String environmentSub = 'Where the animal lived';
  static const String dietHeading = 'Diet';
  static const String dietSub = 'What the animal ate';
  static const String explainer =
      '“Pasture-raised” is about where the animal lived. “Grass-fed” and “grass-finished” are '
      'about what it ate. One does not prove the other.';
  static const String creditLine =
      'Each claim counts once: raising-environment claims under Animal Welfare, diet claims under Feed.';
  static const String noneOnLabel =
      'No claim of this kind was visible in the submitted image';

  static const List<(String, String)> _environmentTerms = [
    ('pasture raised', 'Pasture-raised'),
    ('raised on pasture', 'Pasture-raised'),
    ('pastured', 'Pasture-raised'),
    ('free range', 'Free-range'),
    ('free roaming', 'Free-range'),
    ('outdoor access', 'Outdoor access'),
    ('access to the outdoors', 'Outdoor access'),
    ('pasture access', 'Outdoor access'),
    ('raised outdoors', 'Outdoor access'),
    ('raised outside', 'Outdoor access'),
  ];

  static const List<(String, String)> _dietTerms = [
    ('grass finished', 'Grass-finished'),
    ('grass fed and finished', 'Grass-finished'),
    ('grain finished', 'Grain-finished'),
    ('grass fed', 'Grass-fed'),
    ('grassfed', 'Grass-fed'),
    ('pasture fed', 'Grass-fed'),
    ('grain fed', 'Grain-fed'),
    ('corn fed', 'Grain-fed'),
    ('vegetarian fed', 'Vegetarian-fed'),
  ];

  /// Raising-environment wording. Used so that these claims are credited under
  /// Animal Welfare only, never under Feed too.
  static bool isRaisingEnvironmentClaim(String claim) {
    final t = _normalize(claim);
    return _environmentTerms.any((e) => t.contains(e.$1));
  }

  static PastureFeedSplit detect(String raw) {
    final t = _normalize(raw);
    List<String> collect(List<(String, String)> terms) {
      final out = <String>[];
      for (final (needle, name) in terms) {
        if (t.contains(needle) && !out.contains(name)) out.add(name);
      }
      return out;
    }

    return PastureFeedSplit(
      raisingEnvironment: collect(_environmentTerms),
      diet: collect(_dietTerms),
    );
  }

  static String _normalize(String raw) => raw
      .toLowerCase()
      .replaceAll('-', ' ')
      .replaceAll('\n', ' ')
      .replaceAll('  ', ' ');
}
