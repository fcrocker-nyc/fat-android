// Ask the brand: after a scan leaves gaps, the shopper can send the producer a
// short, neutral, pre-written question. Pure text building: nothing is sent by
// FAT, no address is guessed, and nothing here changes a category status or the
// count. Mirrors iOS AskTheBrand.swift; the strings are identical.
//
// The message says the label leaves something out only when the shopper
// confirmed the photos show the whole label. Otherwise it says the shopper
// could not find it.

import '../models/fat_models.dart';
import 'disclosure_status.dart';

class BrandQuestion {
  /// The category's enum name.
  final String id;

  /// Short name on the picker row, e.g. "Farm / Ranch".
  final String topic;

  /// The question as it appears in the message.
  final String text;
  const BrandQuestion(this.id, this.topic, this.text);
}

class AskTheBrand {
  AskTheBrand._();

  static const String cardTitle = 'Ask the brand';
  static const String cardBody =
      'This scan left some questions open. Send the producer a short, polite question — it is already written.';
  static const String button = 'Write to the brand';
  static const String whereToSend =
      'FAT does not send this or see it. Look for the producer’s email, website or phone number on the package.';

  /// How many questions start switched on. A short message gets answered.
  static const int preselected = 2;

  // In the order shoppers are most likely to care about.
  static const List<(FATCategory, String)> _meat = [
    (FATCategory.countryOrigin, 'Where was the animal born, raised and processed?'),
    (FATCategory.farmRanch, 'Which farm, ranch or group of farms did it come from?'),
    (FATCategory.feed, 'What was the animal fed, and was that the same for its whole life?'),
    (FATCategory.animalWelfare, 'How was the animal housed, and does anyone outside your company check that?'),
    (FATCategory.medicine, 'Were antibiotics used, and if so, what for?'),
    (FATCategory.hormones, 'Were added hormones used?'),
    (FATCategory.ageAtSlaughter, 'How old was the animal at slaughter?'),
    (FATCategory.breed, 'What breed was it?'),
    (FATCategory.processor, 'Which plant processed this package?'),
  ];

  static const List<(SeafoodCategory, String)> _seafood = [
    (SeafoodCategory.countryOrigin, 'Which country was this seafood caught or farmed in?'),
    (SeafoodCategory.productionMethodFeed, 'Was it wild-caught or farmed, and by what method?'),
    (SeafoodCategory.farmVesselFishery, 'Which farm, vessel or fishery did it come from?'),
    (SeafoodCategory.speciesIdentity, 'Exactly which species is it?'),
    (SeafoodCategory.medicineAntibioticsChemicals, 'Were antibiotics or other treatments used, and if so, what for?'),
    (SeafoodCategory.animalWelfare, 'How were the fish handled and slaughtered, and does anyone outside your company check that?'),
    (SeafoodCategory.ageAtHarvest, 'When was it harvested?'),
    (SeafoodCategory.processor, 'Which company processed it, and where?'),
  ];

  static bool _isGap(DisclosureDisplayStatus s) =>
      s == DisclosureDisplayStatus.notDisclosed ||
      s == DisclosureDisplayStatus.notExamined;

  /// One question per category with nothing found. Categories that do not
  /// apply, or that the label answers even in part, are never asked about.
  static List<BrandQuestion> questions(FATResult result) => result.isSeafood
      ? [
          for (final (c, text) in _seafood)
            if (_isGap(result.seafoodDisclosureStatusFor(c)))
              BrandQuestion(c.name, c.displayName, text),
        ]
      : [
          for (final (c, text) in _meat)
            if (_isGap(result.disclosureStatusFor(c)))
              BrandQuestion(c.name, c.displayName, text),
        ];

  /// The crosswalk match, else the brand read from the label, else null.
  static String? brandName(FATResult result, {String? resolvedBrand}) {
    final read = result.isSeafood
        ? result.seafoodCategories[SeafoodCategory.brand]
        : result.categories[FATCategory.brand];
    final found = read?.status == DisclosureStatus.known ||
        read?.status == DisclosureStatus.partial;
    for (final name in [resolvedBrand, if (found) read?.value]) {
      final t = name?.trim() ?? '';
      if (t.isNotEmpty) return t;
    }
    return null;
  }

  static String subject(String? brand) => brand == null
      ? 'A question about your label'
      : 'A question about your $brand label';

  static String message({
    required String? brand,
    required List<BrandQuestion> questions,
    required bool wholeLabel,
    required String? establishment,
  }) {
    if (questions.isEmpty) return '';
    final one = questions.length == 1;
    final product =
        brand == null ? 'one of your products' : 'your $brand product';
    final gap = wholeLabel
        ? (one
            ? 'The label doesn’t answer this question:'
            : 'The label doesn’t answer these questions:')
        : (one
            ? 'I couldn’t find the answer to this on the label:'
            : 'I couldn’t find the answers to these on the label:');
    return [
      'Hello,',
      '',
      'I was reading the label on $product. $gap',
      '',
      for (final q in questions) '• ${q.text}',
      '',
      'Can you tell me?',
      if (establishment != null && establishment.isNotEmpty) ...[
        '',
        'The package shows establishment number $establishment.',
      ],
      '',
      'Thank you.',
      '',
      'Written by a shopper with the FAT app — farmanimaltransparency.com',
    ].join('\n');
  }
}
