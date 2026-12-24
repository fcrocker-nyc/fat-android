import 'package:fat_app/interpreter/disclosure_status.dart';
import 'package:fat_app/models/fat_models.dart';
import 'package:flutter_test/flutter_test.dart';

/// Meter wording and counting rules. Mirrors iOS AppendixFWordingTests.
void main() {
  test('status labels match iOS', () {
    expect(DisclosureDisplayStatus.values.map((s) => s.label).toList(), [
      'Fully disclosed',
      'Partially disclosed',
      'Not disclosed in the sources examined',
      'Not applicable',
      'Not examined',
      'Conflicting evidence',
    ]);
    expect(DisclosureWording.ratingDisclaimer,
        'Disclosure completeness — not a quality, safety or welfare rating.');
    expect(DisclosureWording.notVisible, 'Not visible in submitted image');
  });

  test('headline counts only examined categories', () {
    final tally = DisclosureStatusResolver.tally([
      ...List.filled(9, DisclosureDisplayStatus.fullyDisclosed),
      ...List.filled(2, DisclosureDisplayStatus.partiallyDisclosed),
      DisclosureDisplayStatus.notDisclosed,
      DisclosureDisplayStatus.notApplicable,
      ...List.filled(3, DisclosureDisplayStatus.notExamined),
    ]);
    expect(tally.examined, 12);
    expect(tally.headline, '9 categories fully disclosed');
    // This tally has a "not disclosed" category, which exists only when the
    // photos were marked as showing the whole label.
    expect(tally.caption, 'of the 12 categories that apply to this product');
    expect(tally.summaryLine,
        '9 categories fully disclosed, of the 12 categories that apply to this product');
    expect(DisclosureWording.caption(8),
        'of the 8 categories that apply and were visible in your photo');
    expect(DisclosureWording.caption(1),
        'of the 1 category that applies and was visible in your photo');
    expect(DisclosureWording.caption(1, wholeLabelPhotographed: true),
        'of the 1 category that applies to this product');
    expect(tally.moreInformation,
        'On the 9 fully disclosed categories, here is more information:');
    expect(DisclosureWording.headline(1), '1 category fully disclosed');
    expect(DisclosureWording.moreInformation(1),
        'On the 1 fully disclosed category, here is more information:');
    expect(DisclosureWording.moreInformation(0), isNull);
  });

  test('a missing category is not examined unless the whole label was photographed', () {
    DisclosureDisplayStatus resolve(DisclosureStatus? stored,
            {bool whole = false, bool conflicting = false}) =>
        DisclosureStatusResolver.status(
            stored: stored,
            wholeLabelPhotographed: whole,
            conflicting: conflicting);

    expect(resolve(DisclosureStatus.missing), DisclosureDisplayStatus.notExamined);
    expect(resolve(null), DisclosureDisplayStatus.notExamined);
    expect(resolve(DisclosureStatus.missing, whole: true),
        DisclosureDisplayStatus.notDisclosed);
    expect(resolve(DisclosureStatus.known), DisclosureDisplayStatus.fullyDisclosed);
    expect(resolve(DisclosureStatus.partial), DisclosureDisplayStatus.partiallyDisclosed);
    expect(resolve(DisclosureStatus.notRequired), DisclosureDisplayStatus.notApplicable);
    expect(resolve(DisclosureStatus.known, conflicting: true),
        DisclosureDisplayStatus.conflictingEvidence);
  });
}
