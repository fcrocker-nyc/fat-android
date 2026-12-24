import 'package:fat_app/interpreter/disclosure_status.dart';
import 'package:fat_app/models/fat_models.dart';
import 'package:flutter_test/flutter_test.dart';

/// Meter wording and counting rules. Mirrors iOS AppendixFWordingTests.
void main() {
  test('status labels match iOS', () {
    expect(MeterStatus.values.map((s) => s.label).toList(), [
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
      ...List.filled(9, MeterStatus.fullyDisclosed),
      ...List.filled(2, MeterStatus.partiallyDisclosed),
      MeterStatus.notDisclosed,
      MeterStatus.notApplicable,
      ...List.filled(3, MeterStatus.notExamined),
    ]);
    expect(tally.examined, 12);
    expect(tally.headline, '9 of 12 examined');
  });

  test('a missing category is not examined unless the whole label was photographed', () {
    MeterStatus resolve(DisclosureStatus? stored,
            {bool whole = false, bool conflicting = false}) =>
        DisclosureStatusResolver.status(
            stored: stored,
            wholeLabelPhotographed: whole,
            conflicting: conflicting);

    expect(resolve(DisclosureStatus.missing), MeterStatus.notExamined);
    expect(resolve(null), MeterStatus.notExamined);
    expect(resolve(DisclosureStatus.missing, whole: true),
        MeterStatus.notDisclosed);
    expect(resolve(DisclosureStatus.known), MeterStatus.fullyDisclosed);
    expect(resolve(DisclosureStatus.partial), MeterStatus.partiallyDisclosed);
    expect(resolve(DisclosureStatus.notRequired), MeterStatus.notApplicable);
    expect(resolve(DisclosureStatus.known, conflicting: true),
        MeterStatus.conflictingEvidence);
  });
}
