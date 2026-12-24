// Six-status disclosure model shown on the disclosure meter. Mirrors iOS
// DisclosureStatus.swift; the strings are identical on both platforms.
//
// The interpreter keeps its stored four-way status (known / partial / missing /
// notRequired) so saved scans still decode. What the shopper SEES is one of six
// statuses, derived here from the stored status plus two facts about the scan:
//
//   • whether the shopper said the photos show the whole label, and
//   • whether the label and a public record disagree.
//
// A category the label photo does not show is "Not examined" — never "Not
// disclosed". A cropped or blurred photo is not evidence that the package
// omits something. "Not disclosed in the sources examined" is used only when
// the shopper confirmed the photos cover the whole label.

import '../models/fat_models.dart';

enum MeterStatus {
  fullyDisclosed,
  partiallyDisclosed,
  notDisclosed,
  notApplicable,
  notExamined,
  conflictingEvidence;

  /// The label shown on the meter legend.
  String get label {
    switch (this) {
      case MeterStatus.fullyDisclosed:
        return 'Fully disclosed';
      case MeterStatus.partiallyDisclosed:
        return 'Partially disclosed';
      case MeterStatus.notDisclosed:
        return 'Not disclosed in the sources examined';
      case MeterStatus.notApplicable:
        return 'Not applicable';
      case MeterStatus.notExamined:
        return 'Not examined';
      case MeterStatus.conflictingEvidence:
        return 'Conflicting evidence';
    }
  }

  /// One plain sentence explaining the status.
  String get explanation {
    switch (this) {
      case MeterStatus.fullyDisclosed:
        return 'The label states this clearly and specifically.';
      case MeterStatus.partiallyDisclosed:
        return 'The label says something about this, but leaves out detail.';
      case MeterStatus.notDisclosed:
        return 'The photos were marked as showing the whole label, and this was not on it.';
      case MeterStatus.notApplicable:
        return 'No U.S. labeling rule asks for this on this kind of product.';
      case MeterStatus.notExamined:
        return 'The submitted image did not show this. It may be elsewhere on the package.';
      case MeterStatus.conflictingEvidence:
        return 'The label and a public record FAT matched to it do not agree.';
    }
  }

  /// Counts toward the headline denominator: applicable AND examined.
  bool get isExamined =>
      this != MeterStatus.notApplicable && this != MeterStatus.notExamined;
}

/// Wording for the meter card and for an item the photo does not show.
class DisclosureWording {
  DisclosureWording._();

  static const String meterTitle = 'Disclosure meter';
  static const String notVisible = 'Not visible in submitted image';
  static const String ratingDisclaimer =
      'Disclosure completeness — not a quality, safety or welfare rating.';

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
}

/// Counts of the six statuses and the headline built from them.
class DisclosureTally {
  final Map<MeterStatus, int> counts;
  const DisclosureTally(this.counts);

  int count(MeterStatus s) => counts[s] ?? 0;

  int get fullyDisclosed => count(MeterStatus.fullyDisclosed);

  /// Categories that are applicable and were examined.
  int get examined => MeterStatus.values
      .where((s) => s.isExamined)
      .fold(0, (sum, s) => sum + count(s));

  /// "9 categories fully disclosed".
  String get headline => DisclosureWording.headline(fullyDisclosed);

  /// "of the 12 categories that apply and were visible in your photo". Never
  /// counts categories that were not examined or are not applicable. A "not
  /// disclosed" status exists only when the photos were marked as showing
  /// the whole label.
  String get caption => DisclosureWording.caption(examined,
      wholeLabelPhotographed: count(MeterStatus.notDisclosed) > 0);

  /// The headline and the caption on one line.
  String get summaryLine => '$headline, $caption';

  /// Lead-in to the detail that follows the meter; null when nothing is
  /// fully disclosed.
  String? get moreInformation =>
      DisclosureWording.moreInformation(fullyDisclosed);

  /// Screen-reader sentence for the meter.
  String get accessibilitySummary {
    final parts = MeterStatus.values
        .where((s) => count(s) > 0)
        .map((s) => '${count(s)} ${s.label.toLowerCase()}');
    return '$fullyDisclosed of $examined examined categories fully disclosed. '
        '${parts.join(', ')}. ${DisclosureWording.ratingDisclaimer}';
  }
}

class DisclosureStatusResolver {
  DisclosureStatusResolver._();

  /// Stored status → displayed status.
  static MeterStatus status({
    required DisclosureStatus? stored,
    required bool wholeLabelPhotographed,
    required bool conflicting,
  }) {
    if (conflicting) return MeterStatus.conflictingEvidence;
    switch (stored ?? DisclosureStatus.missing) {
      case DisclosureStatus.known:
        return MeterStatus.fullyDisclosed;
      case DisclosureStatus.partial:
        return MeterStatus.partiallyDisclosed;
      case DisclosureStatus.notRequired:
        return MeterStatus.notApplicable;
      case DisclosureStatus.missing:
        return wholeLabelPhotographed
            ? MeterStatus.notDisclosed
            : MeterStatus.notExamined;
    }
  }

  static DisclosureTally tally(Iterable<MeterStatus> statuses) {
    final c = <MeterStatus, int>{};
    for (final s in statuses) {
      c[s] = (c[s] ?? 0) + 1;
    }
    return DisclosureTally(c);
  }

  /// The line under a category name when nothing was found for it.
  static String absentLine(MeterStatus status) =>
      status == MeterStatus.notExamined
          ? DisclosureWording.notVisible
          : status.label;

  /// Shown for a not-applicable category that carries no explanation.
  static const String notApplicableLine =
      'No U.S. labeling rule asks for this here.';

  // ── Meat results ─────────────────────────────────────────────────────────

  /// This app has no "these photos show the whole label" option yet, so a
  /// category with nothing found is always "Not examined".
  static const bool wholeLabelPhotographed = false;

  /// Categories where the label and a matched public record disagree.
  ///  • Processor: the establishment number on the label is registered for a
  ///    different species than the label names.
  ///  • Feed: the label carries a feed claim that does not fit the species.
  /// A category with nothing found for it is never marked conflicting.
  static Set<FATCategory> conflictingCategories(FATResult result) {
    bool found(FATCategory c) {
      final s = result.categories[c]?.status;
      return s == DisclosureStatus.known || s == DisclosureStatus.partial;
    }

    return {
      if (result.estSpeciesMismatch && found(FATCategory.processor))
        FATCategory.processor,
      if (result.speciesClaimMisuseNote != null && found(FATCategory.feed))
        FATCategory.feed,
    };
  }

  /// The sixteen meat categories, in category order, each with its status.
  static Map<FATCategory, MeterStatus> meatStatuses(FATResult result) {
    final conflicts = conflictingCategories(result);
    return {
      for (final c in FATCategory.values)
        c: status(
          stored: result.categories[c]?.status,
          wholeLabelPhotographed: wholeLabelPhotographed,
          conflicting: conflicts.contains(c),
        ),
    };
  }

  // ── Seafood results ──────────────────────────────────────────────────────

  static MeterStatus seafoodStatus(FATResult result, SeafoodCategory c) =>
      status(
        stored: result.seafoodCategories[c]?.status,
        wholeLabelPhotographed: wholeLabelPhotographed,
        conflicting: false,
      );

  /// The seafood categories the app covers, in category order.
  static Map<SeafoodCategory, MeterStatus> seafoodStatuses(FATResult result) => {
        for (final c in SeafoodCategory.values)
          if (c.isAppSupported) c: seafoodStatus(result, c),
      };
}
