// Who checks this term? One icon per kind of check, for label TERMS in general.
// It says nothing about a particular package: what stands behind a claim on a
// scanned label is EvidenceType. The four kinds are not a ranking, and a term
// may have two. Mirrors iOS WhoChecks.swift; the strings are identical.
//
// Regulations read December 22, 2026 (eCFR current to December 18, 2026).

import 'package:flutter/material.dart' show IconData, Icons;

enum WhoChecks {
  legallyDefined(
    'Legally defined',
    'A federal regulation says what the words must mean.',
    Icons.account_balance,
  ),
  governmentReviewed(
    'Government-reviewed',
    'A USDA agency reviews the claim or the product. For raising claims that means paperwork the company sends, not a farm visit.',
    Icons.find_in_page_outlined,
  ),
  independentlyAudited(
    'Independently audited',
    'A certifier outside the company audits against its own published standards.',
    Icons.workspace_premium_outlined,
  ),
  unverified(
    'Unverified',
    'FAT found no federal definition, and the words alone name nobody who checks.',
    Icons.help_outline,
  );

  const WhoChecks(this.label, this.explanation, this.icon);
  final String label;
  final String explanation;
  final IconData icon;

  static const String notARanking =
      'The icons describe the term, not any one package. They are not a ranking.';
}

class LabelTermSource {
  final String title;
  final String url;
  const LabelTermSource(this.title, this.url);
}

class LabelTerm {
  final String term;
  final List<WhoChecks> checks;
  final String meaning;
  final LabelTermSource? source;
  const LabelTerm(this.term, this.checks, this.meaning, this.source);
}

class LabelTerms {
  LabelTerms._();

  static const _specialClaims = LabelTermSource(
      '9 CFR 412.1 — Label approval (special statements and claims)',
      'https://www.ecfr.gov/current/title-9/part-412/section-412.1');
  static const _seafoodOrigin = LabelTermSource(
      '7 CFR 60.200 — Country of origin notification for fish and shellfish',
      'https://www.ecfr.gov/current/title-7/part-60/section-60.200');

  static const List<LabelTerm> meat = [
    LabelTerm(
      'Organic',
      [WhoChecks.legallyDefined, WhoChecks.independentlyAudited],
      'Farms and handlers must meet USDA’s organic rules and, with limited exemptions, be certified by a USDA-accredited certifier.',
      LabelTermSource('7 CFR 205.100 — What has to be certified',
          'https://www.ecfr.gov/current/title-7/part-205/section-205.100'),
    ),
    LabelTerm(
      'Product of USA',
      [WhoChecks.legallyDefined],
      'On a single-ingredient product, the animal was born, raised, slaughtered and processed in the United States. The company keeps the records; USDA does not have to approve the label first.',
      LabelTermSource('9 CFR 412.3 — U.S.-origin label claims',
          'https://www.ecfr.gov/current/title-9/part-412/section-412.3'),
    ),
    LabelTerm(
      'USDA Prime, Choice, Select',
      [WhoChecks.legallyDefined, WhoChecks.governmentReviewed],
      'A USDA grader assigned a quality grade to the beef. It says nothing about how the animal was raised.',
      LabelTermSource('USDA — Carcass beef grades and standards',
          'https://www.ams.usda.gov/grades-standards/carcass-beef-grades-and-standards'),
    ),
    LabelTerm(
      'Fresh (poultry)',
      [WhoChecks.legallyDefined],
      'The raw poultry has never been colder than 26 °F, with a small tolerance for single packages. It does not say how recently it was processed.',
      LabelTermSource('9 CFR 381.129 — False or misleading labeling',
          'https://www.ecfr.gov/current/title-9/part-381/section-381.129'),
    ),
    LabelTerm(
      'Natural',
      [WhoChecks.governmentReviewed],
      'No artificial ingredient or added color, and only minimally processed. It describes the processing, not how the animal lived.',
      _specialClaims,
    ),
    LabelTerm(
      'Grass-fed',
      [WhoChecks.governmentReviewed],
      'A claim about diet. USDA reviews the company’s documents before the label is used.',
      _specialClaims,
    ),
    LabelTerm(
      'Pasture-raised',
      [WhoChecks.governmentReviewed],
      'A claim about where the animal lived. USDA encourages documents showing it spent most of its life on land mostly covered in vegetation.',
      _specialClaims,
    ),
    LabelTerm(
      'Free-range (poultry)',
      [WhoChecks.governmentReviewed],
      'The company’s documents must show the birds had continuous, free access to the outdoors through their normal growing cycle.',
      _specialClaims,
    ),
    LabelTerm(
      'No antibiotics ever',
      [WhoChecks.governmentReviewed],
      'The company’s documents must explain how the animals were kept off antibiotics from birth to harvest.',
      _specialClaims,
    ),
    LabelTerm(
      'Humanely raised',
      [WhoChecks.governmentReviewed],
      'There is no single federal definition. Look for the name of a certifier to learn what standard was used.',
      _specialClaims,
    ),
    LabelTerm(
      'Animal Welfare Approved',
      [WhoChecks.independentlyAudited],
      'A Greener World audits farms against its own welfare standards.',
      LabelTermSource('A Greener World',
          'https://agreenerworld.org'),
    ),
    LabelTerm(
      'Certified Humane',
      [WhoChecks.independentlyAudited],
      'Humane Farm Animal Care’s program, with its own standards for each species.',
      LabelTermSource('Certified Humane',
          'https://certifiedhumane.org'),
    ),
    LabelTerm(
      'Global Animal Partnership (Step)',
      [WhoChecks.independentlyAudited],
      'A welfare program with several steps. The step number matters: each one has different requirements.',
      LabelTermSource('Global Animal Partnership',
          'https://globalanimalpartnership.org'),
    ),
    LabelTerm(
      'Regenerative Organic Certified',
      [WhoChecks.independentlyAudited],
      'Builds on organic certification with added standards for soil, animals and workers.',
      LabelTermSource('Regenerative Organic Alliance',
          'https://regenorganic.org'),
    ),
  ];

  static const List<LabelTerm> seafood = [
    LabelTerm(
      'Wild-caught or farm-raised',
      [WhoChecks.legallyDefined],
      'Stores covered by the rule must say which one it is, along with the country of origin. Restaurants and processed foods are exempt.',
      _seafoodOrigin,
    ),
    LabelTerm(
      'MSC certified',
      [WhoChecks.independentlyAudited],
      'The Marine Stewardship Council’s standard for wild fisheries.',
      LabelTermSource('Marine Stewardship Council',
          'https://www.msc.org'),
    ),
    LabelTerm(
      'ASC certified',
      [WhoChecks.independentlyAudited],
      'The Aquaculture Stewardship Council’s standard for farmed seafood.',
      LabelTermSource('Aquaculture Stewardship Council',
          'https://asc-aqua.org'),
    ),
    LabelTerm(
      'Best Aquaculture Practices (BAP)',
      [WhoChecks.independentlyAudited],
      'A certification for seafood farms, hatcheries, feed mills and processing plants.',
      LabelTermSource('Best Aquaculture Practices',
          'https://www.bapcertification.org'),
    ),
    LabelTerm(
      'Sustainable or responsibly sourced',
      [WhoChecks.unverified],
      'The words alone name no standard. If a certifier is named beside them, look up that certifier.',
      null,
    ),
    LabelTerm(
      'Sushi-grade',
      [WhoChecks.unverified],
      'A seller’s own description. Ask what it means at that counter.',
      null,
    ),
  ];

  static const List<LabelTerm> menus = [
    LabelTerm(
      'Local or farm-to-table',
      [WhoChecks.unverified],
      'On a menu, each restaurant decides what this means. Ask which farm.',
      null,
    ),
    LabelTerm(
      'Wagyu or heritage breed',
      [WhoChecks.unverified],
      'On a menu, nobody has to show the breed. Ask who the supplier is.',
      null,
    ),
  ];

  static const List<(String, List<LabelTerm>)> groups = [
    ('Meat and poultry labels', meat),
    ('Seafood labels', seafood),
    ('Restaurant menus', menus),
  ];
}
