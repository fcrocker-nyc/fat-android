// The website's colors, used in the app: text must stay readable, and the
// colors that carry meaning must stay apart.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fat_app/main.dart';
import 'package:fat_app/theme/fat_theme.dart';
import 'package:fat_app/widgets/brand_header.dart';

double _contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

void main() {
  const status = {
    'disclosed': FATTheme.disclosedGreen,
    'partial': FATTheme.partialAmber,
    'not disclosed': FATTheme.fatRed,
    'not applicable': FATTheme.notApplicableBlue,
    'not examined': FATTheme.notExaminedGray,
    'conflict': FATTheme.conflictPurple,
  };

  test('text and status colors read clearly on white and on cards', () {
    for (final bg in [FATTheme.pageBG, FATTheme.cardFill]) {
      for (final e in {
        ...status,
        'link': FATTheme.actionBlue,
        'heading': FATTheme.navy,
        'secondary': FATTheme.textSecondary,
        'required info': FATTheme.errorRed,
      }.entries) {
        expect(_contrast(e.value, bg), greaterThanOrEqualTo(4.4),
            reason: '${e.key} on $bg');
      }
    }
  });

  test('text on filled buttons reads clearly', () {
    expect(_contrast(Colors.white, FATTheme.navy), greaterThan(4.5));
    expect(_contrast(Colors.white, FATTheme.actionBlue), greaterThan(4.5));
    expect(_contrast(FATTheme.navy, FATTheme.gold), greaterThan(4.5));
  });

  test('no two statuses share a color, and none is the button color', () {
    expect(status.values.toSet(), hasLength(status.length));
    expect(status.values, isNot(contains(FATTheme.actionBlue)));
  });

  testWidgets('the brand header fits a narrow phone', (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Center(child: SizedBox(width: 288, child: BrandHeader()))));
    expect(find.text(BrandHeader.name), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Home has a navy top with a white clock; other tabs a dark one',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await http.runWithClient(() async {
      tester.view.physicalSize = const Size(600, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const FATApp());
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      expect(SystemChrome.latestStyle?.statusBarIconBrightness,
          Brightness.light);
      final band = tester.getRect(find
          .ancestor(
              of: find.text('The FAT App'), matching: find.byType(ColoredBox))
          .first);
      expect(band.topLeft, Offset.zero);
      expect(band.width, 600);

      await tester.tap(find.text('History').last);
      await tester.pump(const Duration(seconds: 1));
      expect(
          SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.dark);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 30));
    }, () => MockClient((_) async => http.Response('', 404)));
  });
}
