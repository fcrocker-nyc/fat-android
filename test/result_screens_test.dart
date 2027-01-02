// The Evaluation Result screens as a shopper sees them: order from top to
// bottom, the USDA notice, the shortcut, and the fold on prepared foods.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:fat_app/interpreter/disclosure_status.dart';
import 'package:fat_app/interpreter/hormone_rules.dart';
import 'package:fat_app/interpreter/required_info.dart';
import 'package:fat_app/models/fat_models.dart';
import 'package:fat_app/screens/results_screen.dart';
import 'package:fat_app/screens/scoring_explanation_screen.dart';
import 'package:fat_app/screens/seafood_results_screen.dart';
import 'package:fat_app/screens/seafood_scoring_explanation_screen.dart';
import 'package:fat_app/services/foreign_establishment_service.dart';

import 'result_fixtures.dart';

const _chicken =
    'SAMPLE FARMS\nBoneless Skinless Chicken Breast\nNo Hormones Added\nKeep Refrigerated';

Future<void> _pump(WidgetTester tester, Widget screen,
    {double height = 60000}) async {
  tester.view.physicalSize = Size(1080, height);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: screen));
  await tester.pump(const Duration(seconds: 1));
}

Finder _category(String name) => find.byKey(Key('category.$name'));

void _expectInOrder(WidgetTester tester, List<Finder> finders) {
  var last = -1.0;
  for (final f in finders) {
    expect(f, findsOneWidget);
    final top = tester.getTopLeft(f).dy;
    expect(top, greaterThan(last), reason: '$f');
    last = top;
  }
}

void main() {
  // Real letter widths: the default test font is far wider than a phone's.
  setUpAll(() async {
    final root = Platform.environment['FLUTTER_ROOT'];
    final loader = FontLoader('Roboto');
    for (final weight in ['Regular', 'Medium', 'Bold']) {
      final file = File(
          '$root/bin/cache/artifacts/material_fonts/Roboto-$weight.ttf');
      loader.addFont(
          file.readAsBytes().then((b) => ByteData.sublistView(b)));
    }
    await loader.load();
    final headings = FontLoader('Lato');
    for (final weight in ['Bold', 'Black']) {
      headings.addFont(File('assets/fonts/Lato-$weight.ttf')
          .readAsBytes()
          .then((b) => ByteData.sublistView(b)));
    }
    await headings.load();
  });

  testWidgets('meat: names, summary, then categories 1 to 16', (tester) async {
    await _pump(tester, ResultsScreen(result: meatResult(_chicken)));
    expect(find.text('Evaluation Result'), findsOneWidget);
    expect(
        tester.widget<Text>(find.byKey(const Key('resultProduct'))).data,
        'Boneless Skinless Chicken Breast');
    _expectInOrder(tester, [
      find.byKey(const Key('resultProduct')),
      find.byKey(const Key('disclosureHeadline')),
      for (final c in FATCategory.displayOrder) _category(c.name),
    ]);
    for (var i = 0; i < 16; i++) {
      final c = FATCategory.displayOrder[i];
      expect(
          find.descendant(
              of: _category(c.name),
              matching: find.textContaining('${i + 1}. ${c.displayName}')),
          findsOneWidget);
    }
    for (final line in HormoneRules.lines(meatResult(_chicken))) {
      expect(
          find.descendant(
              of: _category('hormones'), matching: find.textContaining(line)),
          findsOneWidget);
    }
    expect(find.textContaining('Montana Connection'), findsNothing);
  });

  testWidgets('the USDA notice is a warning only for a whole label',
      (tester) async {
    for (final whole in [true, false]) {
      final r = meatResult(_chicken, wholeLabel: whole);
      expect(RequiredInfoNotice.check(r)!.isWarning, whole);
      await _pump(tester, ResultsScreen(key: UniqueKey(), result: r));
      _expectInOrder(tester, [
        find.byKey(const Key('requiredInfoNotice')),
        _category(FATCategory.displayOrder.first.name),
      ]);
      // The card under Processor follows the same rule.
      expect(
          find.descendant(
              of: _category('processor'),
              matching: find.byIcon(whole ? Icons.dangerous : Icons.info)),
          findsOneWidget);
    }
    await _pump(tester,
        ResultsScreen(key: UniqueKey(), result: meatResult('$_chicken\nP-7091')));
    expect(find.byKey(const Key('requiredInfoNotice')), findsNothing);
  });

  testWidgets('the shortcut brings Animal Welfare to the top', (tester) async {
    await _pump(tester, ResultsScreen(result: meatResult(_chicken)),
        height: 2200);
    final shortcut = find.byKey(const Key('animalCareShortcut'));
    await tester.ensureVisible(shortcut);
    await tester.pumpAndSettle();
    await tester.tap(shortcut);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(_category('animalWelfare')).dy,
        inInclusiveRange(0, 200));
  });

  testWidgets('a prepared food folds the categories that do not apply',
      (tester) async {
    await _pump(tester, ResultsScreen(result: meatResult(pizzaLabel)));
    expect(find.textContaining('categories that apply are disclosed'),
        findsOneWidget);
    expect(_category('breed'), findsNothing);
    await tester.tap(find.byKey(const Key('foldedCategories')));
    await tester.pump(const Duration(seconds: 1));
    for (final c in FATCategory.values) {
      expect(_category(c.name), findsOneWidget, reason: c.name);
    }
  });

  testWidgets('seafood follows the same layout', (tester) async {
    await _pump(
        tester,
        SeafoodResultsScreen(
            result: seafoodResult(
                'KEEP FROZEN\nAtlantic Salmon\nFarm Raised\nProduct of Norway\nNet Wt 12 oz')));
    expect(find.text('Evaluation Result'), findsOneWidget);
    _expectInOrder(tester, [
      find.byKey(const Key('resultProduct')),
      find.byKey(const Key('disclosureHeadline')),
      for (final c in SeafoodCategory.displayOrder) _category(c.name),
    ]);
  });

  testWidgets('the chilling card compares both methods', (tester) async {
    Future<void> show(String claim) => _pump(
        tester,
        ResultsScreen(
            key: UniqueKey(),
            result: meatResult('Whole Chicken\n$claim\nP-7091')));
    const air = 'Air chilling — what this label points to';
    const water = 'Water chilling — what this label points to';

    for (final claim in ['Air Chilled', 'No Retained Water', 'Retained water 0%', '0% Retained Water', '0.0% Retained Water']) {
      await show(claim);
      expect(find.text(air), findsOneWidget, reason: claim);
      expect(find.text('Water chilling'), findsOneWidget, reason: claim);
    }
    for (final claim in [
      'Up to 4% retained water',
      '10% retained water',
      'Up to 20% retained water',
      '10.0% retained water',
      '0.5% retained water',
      'Retained water 0.5%',
      '5.0% retained water',
      '.5% retained water',
      'Retained water: 10%',
      'Air Chilled\nUp to 4% retained water',
    ]) {
      await show(claim);
      expect(find.text(water), findsOneWidget, reason: claim);
      expect(find.text('Air chilling'), findsOneWidget, reason: claim);
    }
    expect(find.text('Safe to eat'), findsNothing);
    // The ingredient entry points to the card.
    expect(
        find.descendant(
            of: _category('qualityPalatability'),
            matching: find.textContaining('“How This Chicken Was Chilled”')),
        findsOneWidget);
  });

  testWidgets('a delisted foreign plant is flagged above the list',
      (tester) async {
    for (final (country, token, eligible) in [
      ('Italy', 'IT 1937 L CE', false),
      ('Italy', 'IT 1938 L CE', true),
    ]) {
      final r = meatResult('Prosciutto\nPork\nProduct of $country\n$token');
      expect(r.foreignLookupKeys, isNotEmpty);
      await http.runWithClient(
          () => ForeignEstablishmentService.instance.resolve(r.foreignLookupKeys),
          () => MockClient((_) async => http.Response(
              jsonEncode({'found': true, 'eligible': eligible}), 200)));
      await _pump(tester, ResultsScreen(key: UniqueKey(), result: r));
      final pointer = find.byKey(const Key('delistedPlantPointer'));
      expect(pointer, eligible ? findsNothing : findsOneWidget);
      if (!eligible) {
        _expectInOrder(tester, [pointer, _category(FATCategory.displayOrder.first.name)]);
      }
    }
  });

  testWidgets('both scoring screens explain all six statuses', (tester) async {
    for (final screen in const [
      ScoringExplanationScreen(),
      SeafoodScoringExplanationScreen(),
    ]) {
      await _pump(tester, screen);
      expect(find.text('The Six Statuses'), findsOneWidget);
      expect(find.text('The Color System'), findsNothing);
      for (final s in DisclosureDisplayStatus.values) {
        expect(find.text(s.explanation), findsWidgets, reason: s.label);
      }
    }
  });
}
