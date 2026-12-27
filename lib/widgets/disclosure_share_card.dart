import 'package:flutter/material.dart';
import '../models/fat_models.dart';
import '../theme/fat_theme.dart';
import '../interpreter/disclosure_status.dart';
import '../interpreter/meter_card_text.dart';
import '../interpreter/seafood_detail_lines.dart';

/// Full-color shareable evaluation image — Flutter port of iOS
/// `DisclosureShareCard.swift`: the at-a-glance meter card plus the category
/// summary, in the results-screen colors (green fully disclosed, amber
/// partial, red not disclosed, blue not applicable, gray not examined, purple
/// conflicting evidence). Rendered off-screen to a PNG by
/// `share_card_renderer.dart`.
///
/// Why it used to look black-and-white: every pill was the sage brand tint
/// (#C5C9BF, a near-neutral gray-green) at 100/70/40% opacity with black text
/// and no meter or status dots, so the image was effectively grayscale. The
/// rounded card also left transparent corners in the PNG. It now uses the
/// on-screen status colors on an opaque white canvas.
///
/// Handles both meat and seafood (`result.isSeafood`).
class DisclosureShareCard extends StatelessWidget {
  final FATResult result;
  const DisclosureShareCard({super.key, required this.result});

  static const disclosedGreen = Color(0xFF34A853);
  static const notApplicableBlue = Color(0xFF2563EB);
  static const partialAmber = FATTheme.fatAmber;
  static const missingRed = FATTheme.fatRed;
  static const sage = FATTheme.primaryGreen;
  static const conflictPurple = Color(0xFF7E22CE);
  static const notExaminedGray = Color(0xFF6B7280);
  static const double width = 390;
  static const appLine =
      'Read your own labels with the free FAT app — farmanimaltransparency.com';

  static const logoAsset = 'assets/images/app_icon.png';

  /// What was scanned ("Beef"), so someone who gets the card knows what it is
  /// about. Null when the label did not say.
  static String? scannedFood(FATResult r) {
    final v = (r.isSeafood
            ? r.seafoodCategories[SeafoodCategory.speciesIdentity]
            : r.categories[FATCategory.species])
        ?.value
        ?.trim();
    return v == null || v.isEmpty ? null : v;
  }

  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  String _formattedDate(DateTime d) =>
      '${_months[d.month - 1]} ${d.day}, ${d.year}';

  static Color statusColor(DisclosureDisplayStatus s) {
    switch (s) {
      case DisclosureDisplayStatus.fullyDisclosed:
        return disclosedGreen;
      case DisclosureDisplayStatus.partiallyDisclosed:
        return partialAmber;
      case DisclosureDisplayStatus.notDisclosed:
        return missingRed;
      case DisclosureDisplayStatus.notApplicable:
        return notApplicableBlue;
      case DisclosureDisplayStatus.notExamined:
        return notExaminedGray;
      case DisclosureDisplayStatus.conflictingEvidence:
        return conflictPurple;
    }
  }

  /// Row text for a category: a category the photo did not show reads "Not
  /// visible in submitted image", never "not disclosed".
  static String statusText(DisclosureDisplayStatus s) =>
      s == DisclosureDisplayStatus.notExamined
          ? DisclosureWording.notVisible
          : s.label;

  Widget _dot(Color c, double size) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: c, shape: BoxShape.circle));

  BoxDecoration _outlined() => BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: sage, width: 1.5),
      );

  @override
  Widget build(BuildContext context) {
    final isSeafood = result.isSeafood;
    final statuses = <({String name, DisclosureDisplayStatus status})>[];
    final grownIn = isSeafood
        ? SeafoodDetailLines.forResult(result)[SeafoodCategory.farmVesselFishery]
        : null;
    if (isSeafood) {
      for (final c in SeafoodCategory.displayOrder) {
        statuses.add((
          name: c.displayName,
          status: result.seafoodDisclosureStatusFor(c),
        ));
      }
    } else {
      for (final c in FATCategory.displayOrder) {
        statuses.add((
          name: c.displayName,
          status: result.disclosureStatusFor(c),
        ));
      }
    }
    final tally =
        DisclosureStatusResolver.tally(statuses.map((e) => e.status));
    final naLine =
        isSeafood ? null : MeterCardText.notApplicableLine(result.categories);
    final pillText =
        isSeafood ? null : MeterCardText.claimPillText(result.categories);
    final est = result.detectedEstablishmentNumber;
    final food = scannedFood(result);

    Widget summaryRow(String title, int n, Color c) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(children: [
            _dot(c, 11),
            const SizedBox(width: 10),
            Expanded(
                child: Text(title,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.black))),
            Text('$n',
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.black)),
          ]),
        );

    final header = Row(children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: Image.asset(logoAsset, width: 44, height: 44),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Farm Animal Transparency',
              style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: FATTheme.scanGreen)),
          Text(_formattedDate(result.scannedAt),
              style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.black.withValues(alpha: 0.6))),
        ]),
      ),
      if (est != null)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
              color: disclosedGreen, borderRadius: BorderRadius.circular(20)),
          child: Text('EST. $est',
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.white)),
        ),
    ]);

    final meterCard = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: _outlined(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (food != null) ...[
          Text('Label scanned: $food',
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Colors.black)),
          const SizedBox(height: 10),
        ],
        // One segment per category, in category order, each in the color of
        // that category's status.
        Row(children: [
          for (var i = 0; i < statuses.length; i++) ...[
            if (i > 0) const SizedBox(width: 3),
            Expanded(
              child: Container(
                height: 12,
                decoration: BoxDecoration(
                    color: statusColor(statuses[i].status),
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
          ],
        ]),
        const SizedBox(height: 10),
        // Fully disclosed, out of the categories that are applicable AND
        // were examined — never "of 16".
        Text(tally.headline,
            style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w900,
                color: Colors.black,
                height: 1.0)),
        const SizedBox(height: 6),
        Text(DisclosureWording.shareCaption,
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.black.withValues(alpha: 0.75))),
        const SizedBox(height: 6),
        const Text(DisclosureWording.ratingDisclaimer,
            style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.bold,
                color: Colors.black)),
        if (naLine != null) ...[
          const SizedBox(height: 4),
          Text(naLine,
              style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: notApplicableBlue)),
        ],
        if (pillText != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(20)),
            child: Text(pillText,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.black.withValues(alpha: 0.7))),
          ),
        ],
      ]),
    );

    final summaryCard = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: sage, borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Disclosure status',
            style: TextStyle(
                fontSize: 17, fontWeight: FontWeight.w900, color: Colors.black)),
        // Each status this label has, with its own label, color and count.
        for (final status in DisclosureDisplayStatus.values)
          if (tally.count(status) > 0)
            summaryRow(status.label, tally.count(status), statusColor(status)),
      ]),
    );

    final rows = <Widget>[];
    for (final e in statuses) {
      rows.add(Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          _dot(statusColor(e.status), 9),
          const SizedBox(width: 8),
          Expanded(
            child: Text(e.name,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.black)),
          ),
          const SizedBox(width: 6),
          Text(statusText(e.status),
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: statusColor(e.status))),
        ]),
      ));
      if (grownIn != null &&
          e.name == SeafoodCategory.farmVesselFishery.displayName) {
        for (final l in grownIn) {
          rows.add(Padding(
            padding: const EdgeInsets.only(left: 17, bottom: 2),
            child: Text(l.text,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.black.withValues(alpha: 0.7))),
          ));
        }
      }
    }
    final categoryList = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: _outlined(),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: rows),
    );

    // Opaque white canvas, no transparent corners — light mode by construction.
    return Container(
      width: width,
      color: Colors.white,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          header,
          const SizedBox(height: 14),
          meterCard,
          const SizedBox(height: 14),
          summaryCard,
          const SizedBox(height: 14),
          categoryList,
          const SizedBox(height: 14),
          const Text(appLine,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: FATTheme.scanGreen)),
        ],
      ),
    );
  }
}
