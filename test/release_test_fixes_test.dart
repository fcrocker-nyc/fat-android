// Problems found while trying the release build on the emulator.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:fat_app/models/fat_models.dart';
import 'package:fat_app/screens/results_screen.dart';
import 'package:fat_app/services/big_four_ownership.dart';
import 'package:fat_app/services/processor_service.dart';
import 'package:fat_app/widgets/disclosure_share_card.dart';

import 'result_fixtures.dart';

Future<void> _pump(WidgetTester tester, Widget screen) async {
  tester.view.physicalSize = const Size(1080, 60000);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: screen));
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(seconds: 1));
  }
}

void main() {
  // Real letter widths: the default test font is far wider than a phone's.
  setUpAll(() async {
    final root = Platform.environment['FLUTTER_ROOT'];
    final loader = FontLoader('Roboto');
    for (final weight in ['Regular', 'Medium', 'Bold']) {
      final file =
          File('$root/bin/cache/artifacts/material_fonts/Roboto-$weight.ttf');
      loader.addFont(file.readAsBytes().then((b) => ByteData.sublistView(b)));
    }
    await loader.load();
  });

  // `debugNeedsPaint` and its kin throw in a release build. The share card
  // read one, so every share from a release build lost its picture.
  test('the app reads no debug-only render getters', () {
    final debugGetter = RegExp(r'\.debug[A-Z]\w*');
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      expect(debugGetter.hasMatch(f.readAsStringSync()), isFalse,
          reason: f.path);
    }
  });

  test('the salmonella category is read out of the website record', () {
    String? read(Object? v) => ProcessorRecord.fromJson({
          'establishment': {'est_number': '6137', 'name': 'Sample'},
          'pathogen_testing': {'salmonella_category': v},
        }).salmonellaCategory;
    expect(read({'category': 1, 'category_label': 'Category 1'}), '1');
    expect(read({'category': '3'}), '3');
    expect(read({'category': 0}), isNull);
    expect(read({'category': null}), isNull);
    expect(read(null), isNull);
  });

  testWidgets('a hormone claim stays out of Animal Welfare', (tester) async {
    await _pump(
        tester,
        ResultsScreen(
            result: meatResult(
                'SAMPLE FARMS\nChicken Breast\nNo Hormones Added')));
    expect(find.textContaining('distinction that does not exist'), findsNothing);
  });

  testWidgets('the share card lists categories in the result order',
      (tester) async {
    for (final (result, names) in [
      (
        meatResult('SAMPLE FARMS\nChicken Breast'),
        FATCategory.displayOrder.map((c) => c.displayName)
      ),
      (
        seafoodResult('Atlantic Salmon\nFarm Raised\nProduct of Chile'),
        SeafoodCategory.displayOrder.map((c) => c.displayName)
      ),
    ]) {
      await _pump(
          tester,
          SingleChildScrollView(
              child: Material(child: DisclosureShareCard(result: result))));
      final shown = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data)
          .where(names.contains)
          .toList();
      expect(shown, names.toList());
    }
  });

  testWidgets('the ultimate parent replaces the plant name as owner',
      (tester) async {
    final result = meatResult('Pepperoni Pizza\nEST. 199\nIngredients: pork');
    result.categories[FATCategory.who] = FATCategoryResult.missing;
    await http.runWithClient(
      // Fills both services' caches, which the screen then reads.
      () => tester.runAsync(() async {
        await ProcessorService.fetch('199');
        await ParentCompanyService.lookup('199');
      }),
      () => MockClient((request) async {
        final path = request.url.path;
        if (path.contains('/parent-company/')) {
          return http.Response(
              jsonEncode({
                'found': true,
                'parent_company': 'Hormel Foods Corporation',
                'establishment': {
                  'name': 'Sample Plant',
                  'establishment_number': 'M199'
                },
              }),
              200);
        }
        if (path.contains('/inspection-results/')) {
          return http.Response(
              jsonEncode({
                'establishment': {
                  'est_number': '199',
                  'name': 'Sample Plant',
                  'dba': 'Sample Deli Company',
                  'city': 'Austin',
                  'state': 'MN',
                },
              }),
              200);
        }
        return http.Response('', 404);
      }),
    );
    await _pump(tester, ResultsScreen(result: result));
    expect(result.categories[FATCategory.who]?.value,
        'Hormel Foods Corporation');
    expect(result.categories[FATCategory.who]?.status, DisclosureStatus.known);
  });
}
