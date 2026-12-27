// Results-screen and Learn widgets for label evidence (label_evidence.dart),
// product identity (product_identity.dart) and the state cultivated-meat
// lookup (cultivated_meat_states.dart). Display only — nothing here changes a
// category status, the "X of 16" count, or any index.
// Mirrors iOS LabelEvidenceViews.swift.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/cultivated_meat_states.dart';
import '../interpreter/label_evidence.dart';
import '../interpreter/product_identity.dart';
import '../models/fat_models.dart';
import '../theme/fat_theme.dart';

const Color _darkBlue = Color(0xFF1F3A5F);
const Color _linkBlue = Color(0xFF1D4ED8);
const Color _cardGray = Color(0xFFF2F2F7);
const Color _borderGray = Color(0xFFD1D1D6);
const Color _softGreen = Color(0xFFE8F8F0);

Future<void> _open(String url) async {
  final uri = Uri.tryParse(url);
  if (uri != null) await launchUrl(uri, mode: LaunchMode.externalApplication);
}

BoxDecoration _card(Color fill, Color border) => BoxDecoration(
  color: fill,
  borderRadius: BorderRadius.circular(12),
  border: Border.all(color: border),
);

// ─── Section on the results screens ─────────────────────────────────────────

class LabelEvidenceSection extends StatelessWidget {
  final String scannedText;
  final ProductType productType;

  /// True when the chilling card is shown under Processor, so the
  /// retained-water entry points to it instead of standing alone.
  final bool chillCardShown;
  const LabelEvidenceSection({
    super.key,
    required this.scannedText,
    required this.productType,
    this.chillCardShown = false,
  });

  @override
  Widget build(BuildContext context) {
    final id = ProductIdentityClassifier.classify(scannedText);
    final fs = LabelEvidence.findings(scannedText, productType);
    if (id.kind == ProductIdentityKind.conventional && fs.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      key: const Key('labelEvidenceSection'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'What the Label Discloses — Explained',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Ingredients, processing and product type the label names, what each means, and what the label can’t tell you. Explanations only — nothing here changes the 16-category count.',
          style: TextStyle(fontSize: 13.5, color: Colors.black87, height: 1.3),
        ),
        const SizedBox(height: 12),
        if (id.kind != ProductIdentityKind.conventional) ...[
          ProductIdentityCard(identity: id),
          const SizedBox(height: 12),
        ],
        if (id.kind == ProductIdentityKind.cultivated) ...[
          const CultivatedStateLookupCard(),
          const SizedBox(height: 12),
        ],
        for (final group in LabelFindingGroup.values)
          if (fs.any((f) => f.group == group)) ...[
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 8),
              child: Text(
                group.heading.toUpperCase(),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: FATTheme.textSecondary,
                ),
              ),
            ),
            for (final f in fs.where((f) => f.group == group))
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: EvidenceCard(
                  finding: f,
                  seeAlso: chillCardShown && f.id == 'retainedWater'
                      ? 'The chilling method is explained in “How This Chicken Was Chilled”, under Processor.'
                      : null,
                ),
              ),
          ],
      ],
    );
  }
}

// ─── One evidence card (A–D) ────────────────────────────────────────────────

class EvidenceCard extends StatefulWidget {
  final LabelFinding finding;

  /// A pointer to another card in the report that covers the same subject.
  final String? seeAlso;
  const EvidenceCard({super.key, required this.finding, this.seeAlso});

  @override
  State<EvidenceCard> createState() => _EvidenceCardState();
}

class _EvidenceCardState extends State<EvidenceCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final f = widget.finding;
    return Container(
      key: Key('evidenceCard.${f.id}'),
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: _card(_cardGray, _borderGray),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  f.isAbsenceClaim
                      ? Icons.remove_circle_outline
                      : Icons.manage_search,
                  color: _darkBlue,
                  size: 20,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    f.title,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.black,
                    ),
                  ),
                ),
                Icon(
                  _expanded ? Icons.expand_less : Icons.expand_more,
                  color: Colors.black54,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          EvidencePart(
            letter: 'A',
            title: 'What the label says',
            text: '“${f.labelQuote}”',
            note: 'Exact words as the scanner read them (line breaks removed).',
          ),
          const SizedBox(height: 8),
          if (widget.seeAlso != null) ...[
            Text(
              widget.seeAlso!,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _darkBlue,
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (_expanded) ...[
            EvidencePart(letter: 'B', title: 'What it means', text: f.meaning),
            const SizedBox(height: 8),
            EvidencePart(
              letter: 'C',
              title: 'What the label cannot establish',
              text: f.cannotEstablish,
            ),
            const SizedBox(height: 8),
            EvidenceSourceLink(source: f.source),
          ] else
            const Text(
              'Tap for what it means, what the label can’t establish, and the official source.',
              style: TextStyle(fontSize: 12, color: FATTheme.textSecondary),
            ),
        ],
      ),
    );
  }
}

class EvidencePart extends StatelessWidget {
  final String letter;
  final String title;
  final String text;
  final String? note;
  const EvidencePart({
    super.key,
    required this.letter,
    required this.title,
    required this.text,
    this.note,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$letter. ${title.toUpperCase()}',
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
            color: _darkBlue,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          text,
          style: const TextStyle(
            fontSize: 14,
            color: Colors.black,
            height: 1.3,
          ),
        ),
        if (note != null)
          Text(
            note!,
            style: const TextStyle(fontSize: 11, color: FATTheme.textSecondary),
          ),
      ],
    );
  }
}

class EvidenceSourceLink extends StatelessWidget {
  final LabelSource source;
  const EvidenceSourceLink({super.key, required this.source});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'D. OFFICIAL SOURCE',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
            color: _darkBlue,
          ),
        ),
        const SizedBox(height: 3),
        InkWell(
          onTap: () => _open(source.url),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  source.title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: _linkBlue,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.open_in_new, size: 14, color: _linkBlue),
            ],
          ),
        ),
      ],
    );
  }
}

// ─── Product identity card ──────────────────────────────────────────────────

class ProductIdentityCard extends StatelessWidget {
  final ProductIdentity identity;
  const ProductIdentityCard({super.key, required this.identity});

  Widget _list(String title, List<String> items) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: Colors.black54,
          ),
        ),
        Text(
          items.join(', '),
          style: const TextStyle(fontSize: 14, color: Colors.black),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final id = identity;
    return Container(
      key: const Key('productIdentityCard'),
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: _card(_softGreen, FATTheme.scanGreen.withValues(alpha: 0.4)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                id.kind == ProductIdentityKind.cultivated
                    ? Icons.science_outlined
                    : Icons.eco_outlined,
                color: FATTheme.scanGreen,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  id.kind.title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: Colors.black,
                  ),
                ),
              ),
            ],
          ),
          if (id.labelQuote != null) ...[
            const SizedBox(height: 8),
            EvidencePart(
              letter: 'A',
              title: 'What the label says',
              text: '“${id.labelQuote}”',
              note:
                  'Exact words as the scanner read them (line breaks removed).',
            ),
          ],
          const SizedBox(height: 8),
          EvidencePart(letter: 'B', title: 'What it means', text: id.meaning),
          if (id.animalIngredients.isNotEmpty)
            _list('Animal ingredients named', id.animalIngredients),
          if (id.eggDairyIngredients.isNotEmpty)
            _list('Egg or dairy ingredients named', id.eggDairyIngredients),
          if (id.plantProteins.isNotEmpty)
            _list('Plant proteins named', id.plantProteins),
          if (id.alternativeProteins.isNotEmpty)
            _list('Alternative proteins named', id.alternativeProteins),
          const SizedBox(height: 8),
          EvidencePart(
            letter: 'C',
            title: 'What the label cannot establish',
            text: id.cannotEstablish,
          ),
          const SizedBox(height: 8),
          EvidenceSourceLink(source: id.source),
        ],
      ),
    );
  }
}

// ─── Plant-based / alternative-protein result (not scored) ──────────────────

class PlantBasedResultScreen extends StatelessWidget {
  final String scannedText;
  final List<String> imagePaths;
  const PlantBasedResultScreen({
    super.key,
    required this.scannedText,
    required this.imagePaths,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        title: const Text('Not Scored as Meat'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (imagePaths.isNotEmpty) ...[
              SizedBox(
                height: 140,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: imagePaths.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (_, i) => ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.file(File(imagePaths[i]), fit: BoxFit.cover),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            const Text(
              'FAT’s 16 categories describe how animals were raised and processed. This label names no meat, poultry or seafood ingredient, so those categories aren’t applied. Here is what the label does disclose.',
              style: TextStyle(fontSize: 15, color: Colors.black, height: 1.3),
            ),
            const SizedBox(height: 16),
            LabelEvidenceSection(
              scannedText: scannedText,
              productType: ProductType.meat,
            ),
          ],
        ),
      ),
    );
  }
}

// ─── State cultivated-meat lookup ───────────────────────────────────────────

class CultivatedStateLookupCard extends StatefulWidget {
  final bool showsAllLink;
  const CultivatedStateLookupCard({super.key, this.showsAllLink = true});

  @override
  State<CultivatedStateLookupCard> createState() =>
      _CultivatedStateLookupCardState();
}

class _CultivatedStateLookupCardState extends State<CultivatedStateLookupCard> {
  String _selected = '';

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(
        () => _selected =
            p.getString(CultivatedMeatStates.selectedStateKey) ?? '',
      );
    });
  }

  Future<void> _choose(String? code) async {
    setState(() => _selected = code ?? '');
    final p = await SharedPreferences.getInstance();
    await p.setString(CultivatedMeatStates.selectedStateKey, code ?? '');
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: _card(_cardGray, _borderGray),
      child: FutureBuilder<CultivatedStateDatabase>(
        future: CultivatedMeatStates.load(),
        builder: (context, snap) {
          final db = snap.data;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.map_outlined, color: _darkBlue),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Cultivated-Meat Rules in Your State',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (db == null)
                Text(
                  snap.hasError
                      ? 'State information isn’t available in this build.'
                      : 'Loading…',
                  style: const TextStyle(
                    fontSize: 13,
                    color: FATTheme.textSecondary,
                  ),
                )
              else ...[
                DropdownButton<String>(
                  key: const Key('cultivatedStatePicker'),
                  isExpanded: true,
                  value: _selected.isEmpty ? '' : _selected,
                  items: [
                    const DropdownMenuItem(
                      value: '',
                      child: Text('Choose a state'),
                    ),
                    for (final s in db.states)
                      DropdownMenuItem(value: s.code, child: Text(s.name)),
                  ],
                  onChanged: _choose,
                ),
                if (db.rule(_selected) case final rule?) ...[
                  const SizedBox(height: 6),
                  CultivatedStateRuleView(rule: rule),
                ],
                const SizedBox(height: 8),
                Text(
                  'Last verified ${db.verifiedDate}. Laws change — check the official source before relying on this.',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: FATTheme.textSecondary,
                  ),
                ),
                if (widget.showsAllLink)
                  TextButton(
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const CultivatedStatesScreen(),
                      ),
                    ),
                    child: const Text(
                      'See all 50 states and DC',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: _linkBlue,
                      ),
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class CultivatedStateRuleView extends StatelessWidget {
  final CultivatedStateRule rule;
  const CultivatedStateRuleView({super.key, required this.rule});

  @override
  Widget build(BuildContext context) {
    final dates = [
      if (rule.effective != null) 'Effective ${rule.effective}',
      if (rule.expires != null) 'Expires ${rule.expires}',
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          rule.statusLabel,
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: rule.restricts ? FATTheme.fatOrange : FATTheme.scanGreen,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          rule.summary,
          style: const TextStyle(
            fontSize: 14,
            color: Colors.black,
            height: 1.3,
          ),
        ),
        if (dates.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            dates,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
        ],
        if (rule.litigation != null && rule.litigation!.isNotEmpty) ...[
          const SizedBox(height: 6),
          const Text(
            'Litigation',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: Colors.black54,
            ),
          ),
          Text(
            rule.litigation!,
            style: const TextStyle(
              fontSize: 13.5,
              color: Colors.black,
              height: 1.3,
            ),
          ),
          if (rule.litigationURL != null)
            InkWell(
              onTap: () => _open(rule.litigationURL!),
              child: const Text(
                'Court record / coverage',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _linkBlue,
                ),
              ),
            ),
        ],
        if (rule.sourceURL != null) ...[
          const SizedBox(height: 6),
          InkWell(
            onTap: () => _open(rule.sourceURL!),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    rule.citation ?? 'Official source',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: _linkBlue,
                    ),
                  ),
                ),
                const Icon(Icons.open_in_new, size: 14, color: _linkBlue),
              ],
            ),
          ),
        ],
        if (rule.confidence == 'partially_confirmed')
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text(
              'Some details could not be fully confirmed from an official source.',
              style: TextStyle(fontSize: 11.5, color: FATTheme.textSecondary),
            ),
          ),
      ],
    );
  }
}

/// Body of the state list without its own scroll view (Learn embeds it).
class CultivatedStatesContent extends StatelessWidget {
  const CultivatedStatesContent({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<CultivatedStateDatabase>(
      future: CultivatedMeatStates.load(),
      builder: (context, snap) {
        final db = snap.data;
        final withRules =
            db?.states.where((s) => s.status != 'none_identified').toList() ??
            [];
        final without =
            db?.states.where((s) => s.status == 'none_identified').toList() ??
            [];
        const label = TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: FATTheme.textSecondary,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Which states restrict the manufacture, sale or labeling of cell-cultivated (lab-grown) meat, with effective dates, expirations, court challenges and official sources. Federal approval by FDA and USDA is separate from these state rules.',
              style: TextStyle(
                fontSize: 14.5,
                color: Colors.black,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 14),
            const CultivatedStateLookupCard(showsAllLink: false),
            if (db != null) ...[
              const SizedBox(height: 14),
              Text('STATES WITH RULES (${withRules.length})', style: label),
              const SizedBox(height: 8),
              for (final r in withRules)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: _card(_cardGray, _cardGray),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 4),
                      CultivatedStateRuleView(rule: r),
                    ],
                  ),
                ),
              const SizedBox(height: 6),
              Text(
                'NO STATE-SPECIFIC LAW IDENTIFIED (${without.length})',
                style: label,
              ),
              const SizedBox(height: 6),
              Text(
                without.map((s) => s.name).join(', '),
                style: const TextStyle(fontSize: 14, color: Colors.black),
              ),
              const SizedBox(height: 8),
              Text(
                'Last verified ${db.verifiedDate}.',
                style: const TextStyle(
                  fontSize: 12,
                  color: FATTheme.textSecondary,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class CultivatedStatesScreen extends StatelessWidget {
  const CultivatedStatesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        title: const Text('Cultivated Meat: State-by-State'),
      ),
      body: const SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: CultivatedStatesContent(),
      ),
    );
  }
}

// ─── Learn: ingredient & processing glossary ────────────────────────────────

class IngredientGlossaryContent extends StatelessWidget {
  const IngredientGlossaryContent({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'When a scan finds one of these on the label, FAT shows the exact words, what they mean, what the label can’t establish, and the official source. A disclosed ingredient or process is explained — never penalized — and it doesn’t change the 16-category count. A label that says “no added water” or “no nitrites added” is an absence claim: the processor’s own statement, which FAT shows separately from a label that simply doesn’t mention it.',
          style: TextStyle(fontSize: 15, color: Colors.black, height: 1.3),
        ),
        for (final group in LabelFindingGroup.values) ...[
          Padding(
            padding: const EdgeInsets.only(top: 14, bottom: 8),
            child: Text(
              group.heading.toUpperCase(),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: FATTheme.textSecondary,
              ),
            ),
          ),
          for (final rule in LabelEvidence.rules.where((r) => r.group == group))
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: _card(_cardGray, _cardGray),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    rule.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 6),
                  EvidencePart(
                    letter: 'B',
                    title: 'What it means',
                    text: rule.meaning,
                  ),
                  const SizedBox(height: 8),
                  EvidencePart(
                    letter: 'C',
                    title: 'What the label cannot establish',
                    text: rule.cannotEstablish,
                  ),
                  const SizedBox(height: 8),
                  EvidenceSourceLink(source: rule.source),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

class IngredientGlossaryScreen extends StatelessWidget {
  const IngredientGlossaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        title: const Text('Ingredients & Processing Explained'),
      ),
      body: const SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: IngredientGlossaryContent(),
      ),
    );
  }
}
