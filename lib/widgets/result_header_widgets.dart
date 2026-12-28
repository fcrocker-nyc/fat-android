// Widgets shared by the meat and seafood results screens: the names that open
// a result, its notices, and the numbered category cards. Mirrors iOS
// ResultHeaderViews.swift; identical strings.

import 'package:flutter/material.dart';
import '../interpreter/category_meaning.dart';
import '../interpreter/disclosure_status.dart';
import '../interpreter/label_certification.dart';
import '../interpreter/required_info.dart';
import '../interpreter/result_name.dart';
import '../theme/fat_theme.dart';

/// Title bar of both results screens.
AppBar resultAppBar() => AppBar(
      centerTitle: true,
      title: const Text('Evaluation Result'),
    );

/// Opens every results screen: brand name, then product name. Says plainly
/// when either could not be read; never fills in a guess.
class ResultNameHeader extends StatelessWidget {
  final String? brand;
  final String? product;
  final String date;
  final bool isRevised;
  const ResultNameHeader({
    super.key,
    required this.brand,
    required this.product,
    required this.date,
    this.isRevised = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: FATTheme.lightBlue,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _nameBlock(
            'Brand',
            brand,
            missing: ResultName.brandMissing,
            note: brand == null
                ? ResultName.brandMissingNote
                : ResultName.brandNote,
            size: 32,
            valueKey: const Key('resultBrand'),
          ),
          const SizedBox(height: 14),
          _nameBlock(
            'Product',
            product,
            missing: ResultName.productMissing,
            note: product == null
                ? ResultName.productMissingNote
                : ResultName.productNote,
            size: 24,
            valueKey: const Key('resultProduct'),
          ),
          const SizedBox(height: 14),
          Row(children: [
            Text(date,
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: FATTheme.ink)),
            if (isRevised) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: FATTheme.gold,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text('REVISED',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: Colors.black)),
              ),
            ],
          ]),
        ],
      ),
    );
  }

  Widget _nameBlock(
    String title,
    String? value, {
    required String missing,
    required String note,
    required double size,
    required Key valueKey,
  }) {
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title.toUpperCase(),
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: FATTheme.textSecondary)),
          const SizedBox(height: 2),
          Text(value ?? missing,
              key: valueKey,
              style: TextStyle(
                  fontFamily: FATTheme.headingFont,
                  fontSize: value == null ? 20 : size,
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                  color:
                      value == null ? FATTheme.textSecondary : FATTheme.navy)),
          const SizedBox(height: 2),
          Text(note,
              style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: FATTheme.textSecondary)),
        ],
      ),
    );
  }
}

/// Names the USDA-required items FAT could not find. Red when the photos show
/// the whole label; gray when the item may simply not have been photographed.
class RequiredInfoNoticeView extends StatelessWidget {
  final RequiredInfoNotice notice;
  final VoidCallback showDetails;
  const RequiredInfoNoticeView(
      {super.key, required this.notice, required this.showDetails});

  @override
  Widget build(BuildContext context) {
    final color =
        notice.isWarning ? const Color(0xFFB91C1C) : const Color(0xFF4B5563);
    return Container(
      key: const Key('requiredInfoNotice'),
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(FATTheme.cornerRadius),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(notice.isWarning ? Icons.warning_rounded : Icons.info,
              size: 22, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(notice.title,
                    style: TextStyle(
                        fontFamily: FATTheme.headingFont, fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: color)),
                for (final item in notice.items) ...[
                  const SizedBox(height: 6),
                  Text('• $item',
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.black)),
                ],
                const SizedBox(height: 6),
                Text(notice.explanation,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.black)),
                InkWell(
                  onTap: showDetails,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text('See Processor',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            decoration: TextDecoration.underline,
                            decorationColor: color,
                            color: color)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Takes the shopper to the three categories about how the animal was treated,
/// which sit together. The order and numbers stay the same for everyone.
class AnimalCareShortcut extends StatelessWidget {
  final String title;
  final VoidCallback onTap;
  const AnimalCareShortcut(
      {super.key, required this.title, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      key: const Key('animalCareShortcut'),
      color: FATTheme.lightBlue,
      borderRadius: BorderRadius.circular(FATTheme.cornerRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(FATTheme.cornerRadius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            const Icon(Icons.arrow_circle_down, size: 20, color: FATTheme.navy),
            const SizedBox(width: 8),
            Expanded(
              child: Text(title,
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: FATTheme.navy)),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Under the product name: says meat or seafood is only one ingredient.
class PreparedFoodTopNotice extends StatelessWidget {
  final String title;
  final String text;
  const PreparedFoodTopNotice(
      {super.key, required this.title, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('preparedFoodTopNotice'),
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: FATTheme.actionBlue.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(FATTheme.cornerRadius),
        border: Border.all(color: FATTheme.actionBlue.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.ramen_dining_outlined,
              size: 20, color: Colors.black),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black)),
                const SizedBox(height: 4),
                Text(text,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.black)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One line for the categories that do not apply; opens to show their cards.
class FoldedCategories extends StatelessWidget {
  final String title;
  final bool isExpanded;
  final VoidCallback onToggle;
  final List<Widget> Function() cards;
  const FoldedCategories({
    super.key,
    required this.title,
    required this.isExpanded,
    required this.onToggle,
    required this.cards,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(FATTheme.cornerRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: isExpanded,
            child: InkWell(
              key: const Key('foldedCategories'),
              onTap: onToggle,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  Expanded(
                    child: Text(title,
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.black)),
                  ),
                  Icon(isExpanded ? Icons.expand_less : Icons.expand_more,
                      color: Colors.black),
                ]),
              ),
            ),
          ),
          if (isExpanded)
            for (final card in cards()) ...[
              const SizedBox(height: 14),
              card,
            ],
        ],
      ),
    );
  }
}

/// A titled note inside a category card.
class CategoryNote extends StatelessWidget {
  final String title;
  final String text;
  const CategoryNote({super.key, required this.title, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(FATTheme.cornerRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Colors.black)),
          const SizedBox(height: 4),
          Text(text,
              style: const TextStyle(fontSize: 14, color: Colors.black)),
        ],
      ),
    );
  }
}

/// Icon for a displayed status.
IconData disclosureStatusIcon(DisclosureDisplayStatus s) {
  switch (s) {
    case DisclosureDisplayStatus.fullyDisclosed:
      return Icons.check_circle;
    case DisclosureDisplayStatus.partiallyDisclosed:
      return Icons.adjust;
    case DisclosureDisplayStatus.notDisclosed:
      return Icons.cancel;
    case DisclosureDisplayStatus.notApplicable:
      return Icons.remove_circle_outline;
    case DisclosureDisplayStatus.notExamined:
      return Icons.visibility_off;
    case DisclosureDisplayStatus.conflictingEvidence:
      return Icons.warning_amber_rounded;
  }
}

/// One numbered category: what the label says, then all FAT adds to it.
class CategoryCard extends StatelessWidget {
  final int number;
  final String name;
  final DisclosureDisplayStatus status;

  /// Accent bar and status color; null for neutral text and no bar.
  final Color? statusColor;

  /// True for the Who category, whose value may come from FAT's records.
  final bool isOwner;
  final String value;
  final String meaning;
  final String resultMeaning;

  /// Evidence, detail lines and cards that belong to the category.
  final List<Widget> added;

  const CategoryCard({
    super.key,
    required this.number,
    required this.name,
    required this.status,
    required this.statusColor,
    required this.isOwner,
    required this.value,
    required this.meaning,
    required this.resultMeaning,
    required this.added,
  });

  static Widget _sourceHeading(String text) => Semantics(
        header: true,
        child: Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 6),
          child: Text(text.toUpperCase(),
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: FATTheme.actionBlue)),
        ),
      );

  static Widget _part(String heading, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(heading,
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: Colors.black.withValues(alpha: 0.65))),
            const SizedBox(height: 2),
            Text(text,
                style: const TextStyle(fontSize: 14.5, color: Colors.black)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final color = statusColor ?? Colors.black.withValues(alpha: 0.75);
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(FATTheme.cornerRadius),
        border: Border.all(color: FATTheme.accentLine, width: 1.5),
      ),
      child: Container(
        padding: EdgeInsets.fromLTRB(statusColor == null ? 14 : 13, 14, 14, 14),
        decoration: statusColor == null
            ? null
            : BoxDecoration(
                border: Border(left: BorderSide(color: color, width: 5))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$number. $name',
                style: const TextStyle(
                    fontFamily: FATTheme.headingFont, fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.black)),
            const SizedBox(height: 8),
            Row(children: [
              Icon(disclosureStatusIcon(status), size: 14, color: color),
              const SizedBox(width: 5),
              Expanded(
                child: Text(status.label,
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: color)),
              ),
            ]),
            _sourceHeading(
                CategoryMeaning.valueSource(status, isOwner: isOwner)),
            Text(value,
                style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Colors.black)),
            _sourceHeading(CategoryMeaning.addedHeading),
            _part(CategoryMeaning.categoryHeading, meaning),
            _part(CategoryMeaning.resultHeading, resultMeaning),
            for (var i = 0; i < added.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              added[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// The type of evidence behind a claim. One neutral color for every type:
/// they are kinds of evidence, not ranks.
class EvidenceBadge extends StatelessWidget {
  final String label;
  final IconData icon;
  final String? note;
  const EvidenceBadge(
      {super.key, required this.label, required this.icon, this.note});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: FATTheme.cardFill,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(icon, size: 14, color: Colors.black),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(label,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Colors.black)),
              ),
            ],
          ),
        ),
        if (note != null) ...[
          const SizedBox(height: 4),
          CategoryNoteLine(note!),
        ],
      ],
    );
  }
}

/// A small clarifying line inside a category card.
class CategoryNoteLine extends StatelessWidget {
  final String text;
  const CategoryNoteLine(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(
          fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black));
}

/// A certification named on the label, with its tier and what it covers.
class CertificationFacts extends StatelessWidget {
  final LabelCertification certification;

  /// What to say when the photo shows no tier for a program that has them.
  final String absentText;
  const CertificationFacts(
      {super.key, required this.certification, required this.absentText});

  Widget _fact(String title, String value, {EvidenceSource? source}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title.toUpperCase(),
              style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: Colors.black.withValues(alpha: 0.6))),
          const SizedBox(height: 2),
          Text(value,
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black)),
          if (source != null) ...[
            const SizedBox(height: 2),
            Text(source.line,
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.black.withValues(alpha: 0.7))),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cert = certification;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: FATTheme.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _fact('Certification named on the label', cert.name,
              source: cert.source),
          if (cert.hasTiers)
            cert.tier != null
                ? _fact('Tier or step', cert.tier!, source: cert.source)
                : _fact('Tier or step', absentText),
          _fact('What the program covers', cert.scope),
          Text(LabelCertificationDetector.sourceNote,
              style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.black.withValues(alpha: 0.7))),
        ],
      ),
    );
  }
}
