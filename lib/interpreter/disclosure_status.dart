// Six-status disclosure model (Appendix F, screens F.1 and F.2).
//
// The interpreter keeps its stored four-way status ([DisclosureStatus]: known /
// partial / missing / notRequired) so saved scans still decode. What the
// shopper SEES is one of six statuses ([DisclosureDisplayStatus]), derived here
// from the stored status plus two facts about the scan:
//
//   • whether the shopper said the photos show the whole label, and
//   • whether the label and a public record disagree.
//
// A category the label photo does not show is "Not examined" — never "Not
// disclosed". A cropped or blurred photo is not evidence that the package
// omits something. "Not disclosed in the sources examined" is used only when
// the shopper confirmed the photos cover the whole label.
//
// Pure functions, mirroring iOS DisclosureStatus.swift; the strings are
// identical on both platforms. (iOS names the six-way enum `DisclosureStatus`;
// on Android that name is already the stored four-way enum, so the displayed
// one is `DisclosureDisplayStatus`.)

import '../models/fat_models.dart';

enum DisclosureDisplayStatus {
  fullyDisclosed,
  partiallyDisclosed,
  notDisclosed,
  notApplicable,
  notExamined,
  conflictingEvidence;

  /// The label shown on the meter legend and on each category row.
  String get label {
    switch (this) {
      case fullyDisclosed:      return 'Fully disclosed';
      case partiallyDisclosed:  return 'Partially disclosed';
      case notDisclosed:        return 'Not disclosed in the sources examined';
      case notApplicable:       return 'Not applicable';
      case notExamined:         return 'Not examined';
      case conflictingEvidence: return 'Conflicting evidence';
    }
  }

  /// One plain sentence explaining the status.
  String get explanation {
    switch (this) {
      case fullyDisclosed:
        return 'The label states this clearly and specifically.';
      case partiallyDisclosed:
        return 'The label says something about this, but leaves out detail.';
      case notDisclosed:
        return 'The photos were marked as showing the whole label, and this was not on it.';
      case notApplicable:
        return 'No U.S. labeling rule asks for this on this kind of product.';
      case notExamined:
        return 'The submitted image did not show this. It may be elsewhere on the package.';
      case conflictingEvidence:
        return 'The label and a public record FAT matched to it do not agree.';
    }
  }

  /// Counts toward the headline denominator: applicable AND examined.
  bool get isExamined => this != notApplicable && this != notExamined;
}

/// Wording for an item the photo does not show (Appendix F, Rule 3).
class DisclosureWording {
  DisclosureWording._();

  static const String notVisible = 'Not visible in submitted image';
  static const String ratingDisclaimer =
      'Disclosure completeness — not a quality, safety or welfare rating.';
  static const String wholeLabelToggle = 'These photos show the whole label';
  static const String wholeLabelHelp =
      'Leave this off unless every printed side of the package is in the photos. '
      'When it is off, anything FAT cannot find is reported as “Not visible in submitted image”, '
      'not as missing from the package.';

  /// "9 categories fully disclosed".
  static String headline(int n) =>
      '$n ${n == 1 ? 'category' : 'categories'} fully disclosed';

  /// "of the 12 categories that apply and were visible in your photo". Only
  /// categories that apply and that FAT could examine are counted — never
  /// "of 16". When the photos were marked as showing the whole label, nothing
  /// is left out for not being visible, so the line says only "that apply to
  /// this product".
  static String caption(int n, {bool wholeLabelPhotographed = false}) {
    final one = n == 1;
    final noun = one ? 'category' : 'categories';
    if (wholeLabelPhotographed) {
      return 'of the $n $noun that ${one ? 'applies' : 'apply'} to this product';
    }
    return 'of the $n $noun that ${one ? 'applies and was' : 'apply and were'} visible in your photo';
  }

  /// "On the 9 fully disclosed categories, here is more information:".
  /// Null when nothing is fully disclosed, so the line is not shown.
  static String? moreInformation(int n) => n > 0
      ? 'On the $n fully disclosed ${n == 1 ? 'category' : 'categories'}, here is more information:'
      : null;

  /// Generic line for a not-applicable category with no structural note.
  static const String notApplicableLine =
      'No U.S. labeling rule asks for this here.';
}

/// Counts of the six statuses and the headline built from them.
class DisclosureTally {
  final Map<DisclosureDisplayStatus, int> counts;
  const DisclosureTally(this.counts);

  int count(DisclosureDisplayStatus s) => counts[s] ?? 0;

  int get fullyDisclosed => count(DisclosureDisplayStatus.fullyDisclosed);

  /// Categories that are applicable and were examined.
  int get examined => DisclosureDisplayStatus.values
      .where((s) => s.isExamined)
      .fold(0, (sum, s) => sum + count(s));

  /// "9 categories fully disclosed".
  String get headline => DisclosureWording.headline(fullyDisclosed);

  /// "of the 12 categories that apply and were visible in your photo". Never
  /// counts categories that were not examined or are not applicable. A "not
  /// disclosed" status exists only when the photos were marked as showing
  /// the whole label.
  String get caption => DisclosureWording.caption(examined,
      wholeLabelPhotographed: count(DisclosureDisplayStatus.notDisclosed) > 0);

  /// The headline and the caption on one line.
  String get summaryLine => '$headline, $caption';

  /// Lead-in to the detail that follows the meter; null when nothing is
  /// fully disclosed.
  String? get moreInformation =>
      DisclosureWording.moreInformation(fullyDisclosed);

  /// Screen-reader sentence for the meter.
  String get accessibilitySummary {
    final parts = DisclosureDisplayStatus.values
        .where((s) => count(s) > 0)
        .map((s) => '${count(s)} ${s.label.toLowerCase()}');
    return '$summaryLine. '
        '${parts.join(', ')}. ${DisclosureWording.ratingDisclaimer}';
  }
}

class DisclosureStatusResolver {
  DisclosureStatusResolver._();

  /// Stored status → displayed status.
  static DisclosureDisplayStatus status({
    required DisclosureStatus? stored,
    required bool wholeLabelPhotographed,
    required bool conflicting,
  }) {
    if (conflicting) return DisclosureDisplayStatus.conflictingEvidence;
    switch (stored ?? DisclosureStatus.missing) {
      case DisclosureStatus.known:
        return DisclosureDisplayStatus.fullyDisclosed;
      case DisclosureStatus.partial:
        return DisclosureDisplayStatus.partiallyDisclosed;
      case DisclosureStatus.notRequired:
        return DisclosureDisplayStatus.notApplicable;
      case DisclosureStatus.missing:
        return wholeLabelPhotographed
            ? DisclosureDisplayStatus.notDisclosed
            : DisclosureDisplayStatus.notExamined;
    }
  }

  static DisclosureTally tally(Iterable<DisclosureDisplayStatus> statuses) {
    final c = <DisclosureDisplayStatus, int>{};
    for (final s in statuses) {
      c[s] = (c[s] ?? 0) + 1;
    }
    return DisclosureTally(c);
  }

  /// The line under a category name when nothing was found for it.
  static String absentLine(DisclosureDisplayStatus status) {
    switch (status) {
      case DisclosureDisplayStatus.notExamined:
        return DisclosureWording.notVisible;
      default:
        return status.label;
    }
  }
}

extension FATResultDisclosure on FATResult {
  /// Meat categories where the label and a matched public record disagree.
  ///  • Processor: the establishment number on the label is registered for a
  ///    different species than the label names.
  ///  • Feed: the label carries a feed claim that does not fit the species.
  /// A category with nothing found for it is never marked conflicting.
  Set<FATCategory> get conflictingCategories {
    final out = <FATCategory>{};
    bool found(FATCategory c) {
      final s = categories[c]?.status;
      return s == DisclosureStatus.known || s == DisclosureStatus.partial;
    }

    if (estSpeciesMismatch && found(FATCategory.processor)) {
      out.add(FATCategory.processor);
    }
    if (speciesClaimMisuseNote != null && found(FATCategory.feed)) {
      out.add(FATCategory.feed);
    }
    return out;
  }

  DisclosureDisplayStatus disclosureStatusFor(FATCategory category) =>
      DisclosureStatusResolver.status(
        stored: categories[category]?.status,
        wholeLabelPhotographed: wholeLabelPhotographed,
        conflicting: conflictingCategories.contains(category),
      );

  DisclosureTally get disclosureTally => DisclosureStatusResolver.tally(
      FATCategory.values.map(disclosureStatusFor));

  DisclosureDisplayStatus seafoodDisclosureStatusFor(SeafoodCategory category) =>
      DisclosureStatusResolver.status(
        stored: seafoodCategories[category]?.status,
        wholeLabelPhotographed: wholeLabelPhotographed,
        conflicting: false,
      );

  /// Seafood tally over the app-supported seafood categories.
  DisclosureTally get seafoodDisclosureTally => DisclosureStatusResolver.tally(
      SeafoodCategory.values
          .where((c) => c.isAppSupported)
          .map(seafoodDisclosureStatusFor));

  /// The tally for whichever lane this result is in.
  DisclosureTally get activeDisclosureTally =>
      isSeafood ? seafoodDisclosureTally : disclosureTally;

  /// What to say when the photo shows nothing for an item.
  String get absentText => wholeLabelPhotographed
      ? DisclosureDisplayStatus.notDisclosed.label
      : DisclosureWording.notVisible;
}
