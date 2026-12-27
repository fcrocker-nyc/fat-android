import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../interpreter/seller_questions.dart';
import '../theme/fat_theme.dart';

/// Questions for a butcher, a farmers market or a fish counter. Mirrors iOS
/// SellerQuestionsContent.
class SellerQuestionsScreen extends StatefulWidget {
  const SellerQuestionsScreen({super.key});

  static const String subtitle =
      'Butcher counters, farmers markets and fish counters';

  @override
  State<SellerQuestionsScreen> createState() => _SellerQuestionsScreenState();
}

class _SellerQuestionsScreenState extends State<SellerQuestionsScreen> {
  SellerQuestions _place = SellerQuestions.butcher;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('screen.sellerQuestions'),
      backgroundColor: FATTheme.pageBG,
      appBar: AppBar(title: const Text(SellerQuestions.title)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(SellerQuestions.intro,
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.black)),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<SellerQuestions>(
                  showSelectedIcon: false,
                  style: SegmentedButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.4),
                    selectedBackgroundColor: FATTheme.actionBlue,
                    selectedForegroundColor: Colors.white,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    textStyle: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  segments: [
                    for (final p in SellerQuestions.values)
                      ButtonSegment(
                          value: p,
                          label: Text(p.label, textAlign: TextAlign.center)),
                  ],
                  selected: {_place},
                  onSelectionChanged: (s) => setState(() => _place = s.first),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(FATTheme.cornerRadius)),
                child: Column(children: [
                  for (final (i, q) in _place.questions.indexed)
                    MergeSemantics(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 28,
                              child: Text('${i + 1}',
                                  style: const TextStyle(
                                      fontFamily: FATTheme.headingFont, fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: FATTheme.actionBlue)),
                            ),
                            Expanded(
                              child: Text(q,
                                  style: const TextStyle(
                                      fontSize: 18,
                                      height: 1.25,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black)),
                            ),
                          ],
                        ),
                      ),
                    ),
                ]),
              ),
              const SizedBox(height: 16),
              const Text(SellerQuestions.close,
                  style: TextStyle(
                      fontSize: 15, height: 1.3, color: Colors.black)),
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const Key('sellerQuestions.share'),
                onPressed: () => Share.share(_place.shareText),
                style: FilledButton.styleFrom(
                  backgroundColor: FATTheme.actionBlue,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(FATTheme.cornerRadius)),
                ),
                icon: const Icon(Icons.share_outlined),
                label: const Text('Share these questions',
                    style:
                        TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
