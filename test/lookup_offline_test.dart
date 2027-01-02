// A plant lookup with no internet must not claim the plant doesn't exist.
import 'package:fat_app/screens/lookup_screen.dart';
import 'package:fat_app/services/establishments_service.dart';
import 'package:fat_app/services/scan_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    EstablishmentsService.clearCache();
  });

  Future<void> search(WidgetTester tester, String query,
      Future<http.Response> Function(http.Request) answer) async {
    await http.runWithClient(() async {
      await tester.enterText(find.byType(TextField).first, query);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
    }, () => MockClient(answer));
  }

  Future<http.Response> offline(http.Request _) async =>
      throw http.ClientException('offline');

  for (final query in ['98761', 'Sample Packing']) {
    testWidgets('offline lookup of "$query" says there is no connection',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(home: LookupScreen()));
      final before = (await ScanStore.instance.loadLookups()).length;
      await search(tester, query, offline);
      expect(find.text('No Connection'), findsOneWidget);
      expect(find.text('Establishment Not Found'), findsNothing);
      expect((await ScanStore.instance.loadLookups()).length, before);
    });
  }

  testWidgets('back online, the same number is looked up again',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LookupScreen()));
    await search(tester, '98762', offline);
    expect(find.text('No Connection'), findsOneWidget);
    await search(tester, '98762', (_) async => http.Response('', 404));
    expect(find.text('Establishment Not Found'), findsOneWidget);
    expect(find.text('No Connection'), findsNothing);
  });
}
