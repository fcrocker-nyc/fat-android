// Appendix F on screen: the whole-label toggle, the disclosure meter card,
// the evidence card, the scan-result card and ASPCA ShopKind.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fat_app/interpreter/disclosure_status.dart';
import 'package:fat_app/interpreter/establishment_wording.dart';
import 'package:fat_app/interpreter/evidence_type.dart';
import 'package:fat_app/interpreter/label_interpreter.dart';
import 'package:fat_app/interpreter/pasture_feed_split.dart';
import 'package:fat_app/interpreter/shopkind_criteria.dart';
import 'package:fat_app/models/fat_models.dart';
import 'package:fat_app/screens/how_fat_works_screen.dart';
import 'package:fat_app/screens/results_screen.dart';
import 'package:fat_app/screens/scan_screen.dart';
import 'package:fat_app/screens/shopkind_screen.dart';

/// Every piece of text on screen, joined — for "this wording never appears".
String _allText(WidgetTester tester) => tester
    .widgetList<Text>(find.byType(Text))
    .map((t) => t.data ?? t.textSpan?.toPlainText() ?? '')
    .join('\n');

/// A very tall, wide surface: the whole screen is built at once, and the test
/// font (every glyph a full em wide) has room for rows sized for real fonts.
void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(4400, 90000);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);
}

FATResult _result(String text, {bool whole = false, String? est}) => FATResult(
      scannedText: text,
      categories: LabelInterpreter.interpret(text),
      detectedEstablishmentNumber: est,
      estMissing: est == null,
      wholeLabelPhotographed: whole,
    );

Future<void> _pumpResults(WidgetTester tester, FATResult r) async {
  _tall(tester);
  await tester.pumpWidget(MaterialApp(home: ResultsScreen(result: r)));
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets('Scan screen: whole-label toggle, off by default', (tester) async {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: ScanScreen(autoLaunch: false, onAutoLaunchConsumed: () {}),
    ));
    final toggle = find.byKey(const Key('scan.wholeLabelToggle'));
    expect(toggle, findsOneWidget);
    expect(tester.widget<Switch>(toggle).value, isFalse);
    expect(find.text('These photos show the whole label'), findsOneWidget);
    expect(find.text(DisclosureWording.wholeLabelHelp), findsOneWidget);
    await tester.tap(toggle);
    await tester.pump();
    expect(tester.widget<Switch>(toggle).value, isTrue);
  });

  testWidgets('Results: meter card shows the headline, caption and disclaimer',
      (tester) async {
    final r = _result(
        'Chicken Breast\nHumanely Raised\nPasture Raised\nP-7091\n'
        'Inspected for wholesomeness by U.S. Department of Agriculture',
        est: 'P-7091');
    await _pumpResults(tester, r);

    expect(find.text('Disclosure meter'), findsOneWidget);
    final headline = find.byKey(const Key('disclosureHeadline'));
    expect(tester.widget<Text>(headline).data, r.disclosureTally.headline);
    expect(r.disclosureTally.headline, endsWith(' fully disclosed'));
    expect(find.text(r.disclosureTally.caption), findsOneWidget);

    // The disclaimer sits directly under the count.
    final disclaimer = find.byKey(const Key('disclosureDisclaimer'));
    expect(tester.widget<Text>(disclaimer).data,
        'Disclosure completeness — not a quality, safety or welfare rating.');
    expect(tester.getTopLeft(disclaimer).dy,
        greaterThan(tester.getTopLeft(headline).dy));

    // Legend: a row for each status this label has, none for the others.
    final card = find.byKey(const Key('card.disclosureMeter'));
    for (final s in DisclosureDisplayStatus.values) {
      expect(find.descendant(of: card, matching: find.text(s.label)),
          r.disclosureTally.count(s) > 0 ? findsOneWidget : findsNothing,
          reason: s.label);
    }
    expect(find.byKey(const Key('disclosureMoreInformation')),
        r.disclosureTally.moreInformation == null
            ? findsNothing
            : findsOneWidget);

    final text = _allText(tester);
    expect(text.contains('of 16'), isFalse);
    // Photo not marked as the whole label: nothing is "not disclosed".
    expect(text.contains('Not visible in submitted image'), isTrue);
    expect(text.contains(' not disclosed.'), isFalse);
  });

  testWidgets('Results: evidence card, scan card, pasture and ShopKind cards',
      (tester) async {
    final r = _result(
        'Chicken Breast\nHumanely Raised\nPasture Raised\nP-7091\n'
        'Inspected for wholesomeness by U.S. Department of Agriculture',
        est: 'P-7091');
    await _pumpResults(tester, r);

    // Evidence card: the humanely-raised claim, evidence unknown, source Label.
    final evidence = find.byKey(const Key('card.evidence'));
    expect(find.descendant(of: evidence, matching: find.text('Evidence supporting a claim')),
        findsOneWidget);
    expect(
        find.descendant(
            of: evidence, matching: find.text('Supporting evidence unknown')),
        findsWidgets);
    expect(
        find.descendant(
            of: evidence,
            matching: find.text(
                '${FATCategory.animalWelfare.displayName} · Evidence source: Label')),
        findsOneWidget);
    expect(find.descendant(of: evidence, matching: find.text(EvidenceType.notARanking)),
        findsOneWidget);
    expect(find.text('The five types'), findsOneWidget);

    // Scan card: EST, its meaning, and the records link with a refresh line.
    final scan = find.byKey(const Key('card.scanResult'));
    expect(find.descendant(of: scan, matching: find.text('Scan result')),
        findsOneWidget);
    expect(find.byKey(const Key('estMeaning')), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('estMeaning'))).data,
        EstablishmentWording.whatTheNumberMeans);
    expect(find.descendant(of: scan, matching: find.text('Evidence source: Label')),
        findsOneWidget);
    expect(find.text(EstablishmentWording.recordsLink), findsWidgets);
    expect(find.textContaining('Data last refreshed:'), findsWidgets);
    // No certification is named on this label.
    expect(find.descendant(of: scan, matching: find.text('CERTIFICATION')),
        findsOneWidget);

    // Pasture and feed: environment claim listed, no diet claim.
    final pasture = find.byKey(const Key('card.pastureFeed'));
    expect(find.descendant(of: pasture, matching: find.text('• Pasture-raised')),
        findsOneWidget);
    expect(find.descendant(of: pasture, matching: find.text(PastureFeedSplit.noneOnLabel)),
        findsOneWidget);

    // ShopKind: the link only — no tier is stated for this label.
    final shop = find.byKey(const Key('card.shopKind'));
    expect(shop, findsOneWidget);
    expect(find.byKey(const Key('shopKindMatch')), findsNothing);
    expect(find.descendant(of: shop, matching: find.text(ShopKindCriteria.linkLabel)),
        findsOneWidget);

    final text = _allText(tester).toLowerCase();
    for (final banned in [
      'affidavit',
      'aspca endorsed',
      'endorse',
      'verified by fat',
      'certified by fat',
      'third-party audited',
    ]) {
      expect(text.contains(banned), isFalse, reason: banned);
    }
  });

  testWidgets('Results: a ShopKind tier appears only for a matching label',
      (tester) async {
    final r = _result(
        'Chicken Thighs\nGlobal Animal Partnership\nStep 4\nP-7091',
        est: 'P-7091');
    await _pumpResults(tester, r);
    final match = find.byKey(const Key('shopKindMatch'));
    expect(match, findsOneWidget);
    expect(tester.widget<Text>(match).data,
        'The label names Global Animal Partnership — Step 4. For chicken, ASPCA ShopKind lists that under “Best Choice”.');
    expect(find.text(ShopKindCriteria.matchCaveat), findsOneWidget);
    // The scan card names the certification and its step.
    final scan = find.byKey(const Key('card.scanResult'));
    expect(find.descendant(of: scan, matching: find.text('Global Animal Partnership')),
        findsOneWidget);
    expect(find.descendant(of: scan, matching: find.text('Step 4')), findsOneWidget);
  });

  testWidgets('Results: missing EST wording depends on the whole-label flag',
      (tester) async {
    await _pumpResults(tester, _result('Ground Beef Product of USA'));
    expect(find.text('Establishment number: Not visible in submitted image'),
        findsOneWidget);
    expect(find.text('No Establishment Number Found'), findsNothing);
    expect(find.textContaining('That is not evidence the package lacks one'),
        findsOneWidget);

    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await _pumpResults(
        tester, _result('Ground Beef Product of USA', whole: true));
    expect(find.text('No Establishment Number Found'), findsOneWidget);
    expect(find.text('Not disclosed in the sources examined'), findsWidgets);
    expect(_allText(tester).contains('Not visible in submitted image'), isFalse);
  });

  testWidgets('ShopKind screen lists the ASPCA criteria as published',
      (tester) async {
    _tall(tester);
    await tester.pumpWidget(const MaterialApp(home: ShopKindScreen()));
    expect(find.text(ShopKindCriteria.intro), findsOneWidget);
    expect(find.text('Best Choice'), findsOneWidget);
    expect(find.text('Second-Best Choice'), findsOneWidget);
    for (final line in [
      ...ShopKindCriteria.bestChoice,
      ...ShopKindCriteria.secondBestChoice,
    ]) {
      expect(find.text(line), findsOneWidget, reason: line);
    }
    expect(find.text(ShopKindCriteria.readLine), findsOneWidget);
    expect(find.text(ShopKindCriteria.checkLive), findsOneWidget);
    expect(find.text('aspca.org/shopkind/guide/products'), findsOneWidget);
    expect(find.text(ShopKindCriteria.notFAT), findsOneWidget);
    expect(_allText(tester).toLowerCase().contains('endors'), isFalse);
  });

  testWidgets('How FAT Works explains six statuses and five evidence types',
      (tester) async {
    _tall(tester);
    await tester.pumpWidget(const MaterialApp(home: HowFATWorksScreen()));
    expect(find.text('The Six Statuses'), findsOneWidget);
    expect(find.text('What evidence supports the claim?'), findsOneWidget);
    for (final s in DisclosureDisplayStatus.values) {
      expect(find.text(s.label), findsOneWidget, reason: s.label);
    }
    final text = _allText(tester).toLowerCase();
    expect(text.contains('affidavit'), isFalse);
    expect(text.contains('the three lights'), isFalse);
  });
}
