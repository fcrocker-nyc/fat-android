// The Learn tab is arranged by the 16 categories. Expectations match iOS
// LearnOutlineTests.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fat_app/data/pork_owner_database.dart';
import 'package:fat_app/interpreter/disclosure_status.dart';
import 'package:fat_app/interpreter/learn_outline.dart';
import 'package:fat_app/models/fat_models.dart';
import 'package:fat_app/screens/learn_screen.dart';

void main() {
  test('every article has exactly one home', () {
    final titles = learnArticleTitles();
    expect(titles.toSet().length, titles.length);
    expect(LearnOutline.sections.expand((s) => s.articles).toList()..sort(),
        [...titles]..sort());
    expect(learnTableOfContents().any((s) => s.$1 == 'More Topics'), isFalse);
  });

  test('related articles exist and are not repeated in their own section', () {
    final titles = learnArticleTitles();
    for (final section in LearnOutline.sections) {
      for (final title in section.related) {
        expect(titles, contains(title));
        expect(section.articles, isNot(contains(title)));
      }
    }
  });

  test('category sections match the results screen', () {
    final categories =
        LearnOutline.sections.where((s) => s.number != null).toList();
    expect(categories.map((s) => s.number), List.generate(16, (i) => i + 1));
    expect(categories.map((s) => s.title),
        FATCategory.displayOrder.map((c) => c.displayName));
    expect(learnTableOfContents().take(3).map((s) => s.$1), [
      'How FAT Reads a Label',
      '1. USDA Required Language',
      '2. Species',
    ]);
  });

  test('articles use the results numbering', () {
    int number(FATCategory c) => FATCategory.displayOrder.indexOf(c) + 1;
    final age = learnTopicText(
        'Chicken Age at Slaughter: What the Label Actually Tells You')!;
    expect(age,
        contains('Known on Category ${number(FATCategory.ageAtSlaughter)},'));
    final chain = learnTopicText('Supply-Chain Intermediaries')!;
    expect(chain, contains('born (Category ${number(FATCategory.farmRanch)})'));
    expect(chain,
        contains('slaughtered (Category ${number(FATCategory.processor)})'));
    expect(
        chain,
        contains(
            'Category ${number(FATCategory.supplyChainIntermediary)} makes that middle'));
  });

  test('the three-steps article names the real statuses', () {
    final text = learnTopicText('The Three Steps of a FAT Read')!;
    for (final s in DisclosureDisplayStatus.values) {
      expect(text, contains(s.label));
    }
    expect(text, isNot(contains('dietary attributes')));
  });

  test('concentration levels follow the 2023 guidelines', () {
    expect(HHIScale.classification(999), 'Unconcentrated');
    expect(HHIScale.classification(1000), 'Moderately Concentrated');
    expect(HHIScale.classification(1800), 'Moderately Concentrated');
    expect(HHIScale.classification(1801), 'Highly Concentrated');
  });

  testWidgets('a contents line jumps to its section', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: LearnScreen()));
    expect(find.text(LearnOutline.introHeading), findsOneWidget);
    expect(find.text(LearnOutline.intro), findsOneWidget);
    // The contents line and the section heading share the same words.
    final heading = find.text('12. Animal Welfare');
    expect(heading, findsNWidgets(2));
    await tester.ensureVisible(heading.first);
    await tester.pumpAndSettle();
    await tester.tap(heading.first);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(heading.last).dy, inInclusiveRange(0, 60));
    expect(find.text('Animal Welfare Certification Ratings').hitTestable(),
        findsWidgets);
  });
}
