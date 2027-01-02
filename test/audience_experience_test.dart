// Ask the brand, who-checks icons, seller questions, rating request, share
// card. Mirrors iOS FATAppMVP2Tests/AudienceExperienceTests.swift.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fat_app/interpreter/ask_the_brand.dart';
import 'package:fat_app/interpreter/label_interpreter.dart';
import 'package:fat_app/interpreter/seller_questions.dart';
import 'package:fat_app/interpreter/who_checks.dart';
import 'package:fat_app/models/fat_models.dart';
import 'package:fat_app/screens/home_screen.dart';
import 'package:fat_app/screens/learn_screen.dart';
import 'package:fat_app/screens/seller_questions_screen.dart';
import 'package:fat_app/screens/who_checks_screen.dart';
import 'package:fat_app/services/camera_error.dart';
import 'package:fat_app/services/review_prompt.dart';
import 'package:fat_app/widgets/ask_the_brand_card.dart';
import 'package:fat_app/widgets/disclosure_share_card.dart';

FATResult meat(String text, {bool wholeLabel = false, String? id}) => FATResult(
      id: id,
      scannedText: text,
      categories: LabelInterpreter.interpret(text),
      detectedEstablishmentNumber:
          LabelInterpreter.extractEstablishmentNumber(text.toLowerCase()),
      wholeLabelPhotographed: wholeLabel,
    );

FATResult seafood(Map<SeafoodCategory, FATCategoryResult> c) => FATResult(
      scannedText: '',
      categories: const {},
      productType: ProductType.seafood,
      seafoodCategories: c,
    );

void main() {
  group('Ask the brand', () {
    test('asks only about categories with nothing found', () {
      final ids = AskTheBrand.questions(
              meat('Ground Beef\nProduct of USA\nEST. 45029', wholeLabel: true))
          .map((q) => q.id);
      expect(ids, isNot(contains(FATCategory.countryOrigin.name)));
      expect(ids, isNot(contains(FATCategory.processor.name)));
      expect(ids, contains(FATCategory.farmRanch.name));
    });

    test('not-applicable categories are never asked about', () {
      final r = FATResult(scannedText: '', categories: {
        for (final c in FATCategory.values)
          c: const FATCategoryResult(status: DisclosureStatus.notRequired)
      });
      expect(AskTheBrand.questions(r), isEmpty);
      expect(AskTheBrandCard.maybeFrom(r), isNull);
    });

    test('seafood gets seafood questions', () {
      final q = AskTheBrand.questions(seafood(const {
        SeafoodCategory.countryOrigin: FATCategoryResult(
            status: DisclosureStatus.known, value: 'Norway')
      }));
      expect(q.map((e) => e.id),
          isNot(contains(SeafoodCategory.countryOrigin.name)));
      expect(q.any((e) => e.text.contains('vessel')), isTrue);
    });

    test('a partial photo never becomes "the label doesn’t answer"', () {
      final q = AskTheBrand.questions(meat('Ground Beef'));
      final part = AskTheBrand.message(
          brand: null, questions: q, wholeLabel: false, establishment: null);
      expect(part, contains('couldn’t find'));
      expect(part, isNot(contains('doesn’t answer')));
      expect(part, isNot(contains('null')));
      expect(part, isNot(contains('establishment number')));
      final whole = AskTheBrand.message(
          brand: 'Acme', questions: q, wholeLabel: true, establishment: '123');
      expect(whole, contains('doesn’t answer'));
      expect(whole, contains('your Acme product'));
      expect(whole, contains('establishment number 123'));
      expect(
          AskTheBrand.message(
              brand: null,
              questions: const [],
              wholeLabel: true,
              establishment: null),
          isEmpty);
    });

    testWidgets('choose, copy, and clear every question', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      });
      const qs = [
        BrandQuestion('a', 'Topic A', 'Question A?'),
        BrandQuestion('b', 'Topic B', 'Question B?'),
        BrandQuestion('c', 'Topic C', 'Question C?'),
      ];
      await tester.pumpWidget(const MaterialApp(
          home: AskTheBrandScreen(
              questions: qs,
              brand: null,
              wholeLabel: false,
              establishment: null)));
      final copy = find.byKey(const Key('askTheBrand.copy'));
      await tester.tap(find.byKey(const Key('askTheBrand.q.c')));
      await tester.pump();
      await tester.ensureVisible(copy);
      await tester.tap(copy);
      await tester.pump();
      expect(copied, contains('• Question A?\n• Question B?\n• Question C?'));
      expect(find.text('Copied'), findsOneWidget);

      for (final q in qs) {
        final row = find.byKey(Key('askTheBrand.q.${q.id}'));
        await tester.ensureVisible(row);
        await tester.tap(row);
        await tester.pump();
      }
      expect(find.text('Choose at least one question.'), findsOneWidget);
      expect(tester.widget<ButtonStyleButton>(copy).onPressed, isNull);
    });
  });

  test('new wording passes no verdict', () {
    final strings = [
      ...AskTheBrand.questions(meat('Ground Beef')).map((q) => q.text),
      ...AskTheBrand.questions(seafood(const {})).map((q) => q.text),
      AskTheBrand.cardBody,
      AskTheBrand.whereToSend,
      WhoChecks.notARanking,
      ...SellerQuestions.values.map((s) => s.shareText),
      for (final c in WhoChecks.values) ...[c.label, c.explanation],
      for (final (_, terms) in LabelTerms.groups)
        for (final t in terms) ...[t.term, t.meaning],
    ];
    for (final s in strings) {
      for (final w in [
        'score', 'avoid', 'fails', 'poor', 'hides', 'conceals', 'refuses',
        'unsafe', 'greenwash', 'misleading', 'endors', 'affidavit' //
      ]) {
        expect(s.toLowerCase().contains(w), isFalse, reason: '$w: $s');
      }
    }
  });

  test('every term has an icon; every checked term has a source', () {
    final terms = [for (final (_, t) in LabelTerms.groups) ...t];
    expect(terms.length, 22);
    expect(terms.map((t) => t.term).toSet().length, terms.length);
    for (final t in terms) {
      expect(t.checks, isNotEmpty, reason: t.term);
      if (!t.checks.contains(WhoChecks.unverified)) {
        expect(t.source?.url, startsWith('https://'), reason: t.term);
      }
    }
  });

  test('Learn lists both topics and drops the old score wording', () {
    final titles = [for (final (_, t) in learnTableOfContents()) ...t];
    expect(titles, containsAll([WhoChecksScreen.title, SellerQuestions.title]));
    for (final t in titles) {
      final body = learnTopicText(t) ?? '';
      for (final old in [
        'alongside the score', 'affects the score', 'applies a penalty',
        'a low D', 'FAT scores', 'scored separately' //
      ]) {
        expect(body.contains(old), isFalse, reason: '$t: $old');
      }
    }
  });

  testWidgets('Home goes from the menu box to Quick Lookup', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: HomeScreen(onScanTap: () {}, onQuickLookup: (_, _) {})));
    expect(find.textContaining('ask the seller'), findsNothing);
    expect(find.textContaining('buy its way out'), findsNothing);
    expect(tester.getTopLeft(find.text('No Sponsors')).dy,
        lessThan(tester.getTopLeft(find.text('Scan a Label')).dy));
    expect(
        tester.getTopLeft(find.text('Quick Lookup')).dy,
        greaterThan(
            tester.getTopLeft(find.text('Scan a Restaurant Menu')).dy));
  });

  testWidgets('seller questions switch places', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SellerQuestionsScreen()));
    expect(find.text(SellerQuestions.butcher.questions.first), findsOneWidget);
    await tester.tap(find.text('Fish counter'));
    await tester.pumpAndSettle();
    expect(find.text(SellerQuestions.fish.questions.first), findsOneWidget);
  });

  testWidgets('seafood share card names the app', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: SingleChildScrollView(
            child: DisclosureShareCard(result: seafood(const {})))));
    expect(find.text(DisclosureShareCard.appLine), findsOneWidget);
    expect(find.text(SeafoodCategory.farmVesselFishery.displayName),
        findsOneWidget);
  });

  testWidgets('meat share card says what was scanned, without zero rows',
      (tester) async {
    final r = meat('Ground Beef\nProduct of USA', wholeLabel: true);
    await tester.pumpWidget(MaterialApp(
        home: SingleChildScrollView(child: DisclosureShareCard(result: r))));
    expect(find.text('Label scanned: Beef'), findsOneWidget);
    expect(find.text('Conflicting evidence'), findsNothing);
    expect(find.text('0'), findsNothing);
    expect(DisclosureShareCard.scannedFood(seafood(const {})), isNull);
  });

  test('camera refusal is explained in plain words, other errors are kept', () {
    final no = PlatformException(code: 'camera_access_denied');
    expect(CameraError.message(no, otherwise: 'x'), CameraError.denied);
    expect(CameraError.message(no, otherwise: 'x', canChoosePhotos: true),
        contains('Choose Photos'));
    expect(CameraError.message(StateError('y'), otherwise: 'x'), 'x');
  });

  group('Rating request', () {
    late ReviewPrompt prompt;
    final good = meat('Ground Beef\nProduct of USA', id: 'x');
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prompt = ReviewPrompt(await SharedPreferences.getInstance());
    });
    Future<void> scans(int n) async {
      for (var i = 0; i < n; i++) {
        await prompt.recordScan(meat('Ground Beef\nProduct of USA', id: '$i'));
      }
    }

    test('waits for the third successful scan', () async {
      await scans(2);
      expect(prompt.shouldAsk(good, version: '1'), isFalse);
      await scans(3);
      expect(prompt.shouldAsk(good, version: '1'), isTrue);
    });

    test('the same scan counts once, and an empty scan never counts', () async {
      for (var i = 0; i < 5; i++) {
        await prompt.recordScan(good);
      }
      expect(prompt.shouldAsk(good, version: '1'), isFalse);
      await scans(3);
      expect(
          prompt.shouldAsk(FATResult(scannedText: '', categories: const {}),
              version: '1'),
          isFalse);
    });

    test('once per version and at least 120 days apart', () async {
      await scans(3);
      final day = DateTime(2026, 12, 22);
      await prompt.markAsked(version: '1', now: day);
      expect(
          prompt.shouldAsk(good,
              version: '1', now: day.add(const Duration(days: 400))),
          isFalse);
      expect(
          prompt.shouldAsk(good,
              version: '2', now: day.add(const Duration(days: 119))),
          isFalse);
      expect(
          prompt.shouldAsk(good,
              version: '2', now: day.add(const Duration(days: 120))),
          isTrue);
    });
  });
}
