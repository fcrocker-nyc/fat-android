// Questions for places with no label to scan. Same approach as the menu
// reader's "Ask about this dish": neutral, short, asked out loud. Mirrors iOS
// SellerQuestions.swift; the strings are identical.

enum SellerQuestions {
  butcher('Butcher', [
    'Where was this animal born and raised?',
    'Do you know which farm or packing plant it came from?',
    'What was it fed, and was that the same for its whole life?',
    'Is the ground meat ground here, and what goes into it?',
    'Is any claim on the sign checked by someone outside the company?',
  ]),
  market('Farmers market', [
    'Did you raise this animal yourself? If not, who did?',
    'Do the animals live outdoors, and for how much of the year?',
    'What do they eat, including in winter?',
    'When do you use antibiotics?',
    'Where are they slaughtered and processed?',
    'Does anyone outside your farm check how they are raised?',
  ]),
  fish('Fish counter', [
    'Exactly which species is this?',
    'Which country is it from?',
    'Is it wild-caught or farmed?',
    'Was it frozen before?',
    'Do you know which boat, farm or supplier it came from?',
  ]);

  const SellerQuestions(this.label, this.questions);
  final String label;
  final List<String> questions;

  static const String title = 'Questions to Ask the Seller';
  static const String homeLink = 'No label? Questions to ask the seller';
  static const String intro =
      'No label to scan? Two or three of these are plenty.';
  static const String close =
      '“I’ll find out” is a fine answer. Close with: “Thank you — I like knowing where my food comes from.”';

  String get shareText => 'Questions to ask — $label\n\n'
      '${questions.map((q) => '• $q').join('\n')}'
      '\n\nFrom the FAT app — farmanimaltransparency.com';
}
