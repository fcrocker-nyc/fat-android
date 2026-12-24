import 'dart:convert';
import '../interpreter/prepared_food.dart';
import '../widgets/ask_the_brand_card.dart';
import '../widgets/label_image_viewer.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import '../widgets/label_evidence_cards.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import '../models/fat_models.dart';
import '../theme/fat_theme.dart';
import '../services/scan_store.dart';
import '../services/epa_service.dart';
import '../services/environmental_watch_service.dart';
import '../widgets/environmental_watch_card.dart';
import '../services/processor_service.dart';
import '../services/establishments_service.dart';
import '../widgets/establishment_cards.dart';
import '../widgets/share_card_renderer.dart';
import '../interpreter/seafood_detail_lines.dart';
import '../interpreter/meter_card_text.dart';
import '../interpreter/disclosure_status.dart';
import '../interpreter/evidence_type.dart';

/// Seafood scan result screen — Flutter port of iOS SeafoodResultsView.
///
/// NOTE ON MODEL LIMITS: the shared FATResult model in this app exposes only
/// the meat surface (`categories: Map<FATCategory, FATCategoryResult>`). It has
/// NO seafoodCategories, productType, productionMethod, or isSiluriformes
/// fields. This screen therefore renders the seafood layout (header, blue
/// product-type banner, 3-tier disclosure summary, category section, actions)
/// using result.categories, and surfaces a note in the banner that production
/// method / siluriformes data is unavailable from the current model.
class SeafoodResultsScreen extends StatefulWidget {
  final FATResult result;
  /// Photographed label panels for this session (shown as a top carousel).
  final List<String> imagePaths;
  const SeafoodResultsScreen(
      {super.key, required this.result, this.imagePaths = const []});

  @override
  State<SeafoodResultsScreen> createState() => _SeafoodResultsScreenState();
}

class _SeafoodResultsScreenState extends State<SeafoodResultsScreen> {
  bool _didSave = false;
  bool _saving = false;
  // OSHA worker-safety penalty against the Processor (Cat 7) disclosure score —
  // relevant to catfish/Siluriformes, the only seafood with an OSHA-linkable
  // FSIS establishment. Set true after a high-confidence match with violations.
  bool _oshaViolation = false;
  // EPA (ECHO) environmental enforcement, matched to the resolved plant.
  EpaOutcome _epa = EpaOutcome.clean;
  /// Catfish plants that share the scanned number when the label didn't say
  /// which (fat/v1/establishments). No single plant's record is shown then.
  List<FatEstablishment> _sharedPlants = const [];
  // Environmental Watch litigation matters — informational, not a score input.
  List<EnvWatchMatter> _envWatch = const [];
  // FSIS record — only catfish / Siluriformes seafood has an FSIS establishment;
  // for FDA-regulated seafood the fetch simply 404s and nothing renders.
  ProcessorRecord? _processor;

  FATResult get result => widget.result;

  /// Seafood v1.1 detail lines (color added, grown in, SIMP, tripwire) shown
  /// inside existing category rows. Display only — no status or index change.
  late final Map<SeafoodCategory, List<SeafoodDetailLine>> _detailLines =
      SeafoodDetailLines.forResult(widget.result);

  List<String> get _panelPaths =>
      widget.imagePaths.isNotEmpty ? widget.imagePaths : widget.result.imagePaths;

  @override
  void initState() {
    super.initState();
    _loadOshaPenalty();
    _loadEnvWatch();
    _loadProcessorRecord();
  }

  Future<void> _loadEnvWatch() async {
    final m = await EnvironmentalWatchService.matches(
        result.detectedEstablishmentNumber, [result.scannedText]);
    if (m.isNotEmpty && mounted) setState(() => _envWatch = m);
  }

  /// Catfish (Siluriformes) plants are FSIS establishments, so the scanned
  /// mark resolves through fat/v1/establishments exactly like meat: one plant
  /// → its record; a shared number the label didn't resolve → the neutral
  /// candidate list. Offline → the digits-keyed website record.
  Future<void> _loadProcessorRecord() async {
    final est = result.detectedEstablishmentNumber;
    final website = await ProcessorService.fetch(est);
    ScanOutcome outcome = ScanOutcome(website, const []);
    var numberShared = false;
    if (est != null && est.isNotEmpty) {
      final mark = EstablishmentsService.labelMark(est, result.scannedText);
      final resp = await EstablishmentsService.lookup(mark);
      outcome = EstablishmentsService.scanOutcome(website, mark, resp);
      numberShared = (resp?.count ?? 0) > 1;
    }
    if (mounted) {
      setState(() {
        _processor = outcome.record;
        _sharedPlants = outcome.shared;
      });
    }
    final rec = outcome.record;
    final o = await EpaService.outcome(est,
        plant: rec == null ? null : EpaPlant.fromRecord(rec),
        numberShared: numberShared,
        sharedPlants:
            outcome.shared.map(EpaPlant.fromEstablishment).toList());
    if (mounted) setState(() => _epa = o);
  }

  Widget _epaRow() {
    final (IconData icon, Color color, String text) = switch (_epa) {
      EpaOutcome.sharedOnFile => (
          Icons.info,
          const Color(0xFF2C3E50),
          EpaService.sharedOnFileText
        ),
      EpaOutcome.violation => (
          Icons.warning_amber_rounded,
          const Color(0xFFEA580C),
          'EPA (ECHO) environmental violations in the last 3 years (12 quarters)'
        ),
      EpaOutcome.clean => (
          Icons.verified_user_outlined,
          FATTheme.scanGreen,
          'No EPA (ECHO) environmental violations in the last 3 years (12 quarters)'
        ),
    };
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 16, color: color)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
              style:
                  const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }

  /// Shared catfish number: the neutral candidate list + EPA line.
  Widget _sharedSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('USDA Inspection Record',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: FATTheme.primaryGreen,
              borderRadius: BorderRadius.circular(16)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SharedNumberPlantsCard(plants: _sharedPlants),
              _epaRow(),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _loadOshaPenalty() async {
    final est = result.detectedEstablishmentNumber;
    if (est == null) return;
    try {
      final resp = await http
          .get(Uri.parse(
              'https://farmanimaltransparency.com/wp-json/fat/v1/osha/$est'))
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode != 200) return;
      final d = jsonDecode(resp.body);
      if (d is! Map) return;
      final s = d['summary'];
      final hasViolations = d['found'] == true &&
          d['match_confidence'] == 'high' &&
          s is Map &&
          (((s['total_violations'] ?? 0) as num).toInt() > 0);
      if (hasViolations && mounted) {
        setState(() => _oshaViolation = true);
      }
    } catch (_) {
      // Fail-open: no penalty on network/parse error.
    }
  }

  // ── Palette ────────────────────────────────────────────────────────────
  static const _disclosureGreen = Color(0xFF34A853);
  static const _fatAmber = FATTheme.fatAmber;
  static const _fatRed = FATTheme.fatRed;
  static const _fatGreen = FATTheme.primaryGreen;
  static const _orange = FATTheme.fatOrange;

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  String _formattedDate(DateTime d) =>
      '${_months[d.month - 1]} ${d.day}, ${d.year}';

  /// Icon for the kind of evidence behind a claim. One neutral color is used
  /// for every kind: they are types of evidence, not ranks.
  IconData _credIcon(ClaimCredibility c) {
    switch (c) {
      case ClaimCredibility.verified:
        return Icons.workspace_premium_outlined;
      case ClaimCredibility.usdaApproved:
        return Icons.fact_check_outlined;
      case ClaimCredibility.producerAffidavit:
        return Icons.help_outline;
      case ClaimCredibility.labelClaimOnly:
        return Icons.chat_bubble_outline;
    }
  }

  IconData _evidenceIcon(EvidenceType t) {
    switch (t) {
      case EvidenceType.independentCertification:
        return Icons.workspace_premium_outlined;
      case EvidenceType.usdaProcessVerified:
        return Icons.fact_check_outlined;
      case EvidenceType.fsisLabelApproval:
        return Icons.description_outlined;
      case EvidenceType.producerStatement:
        return Icons.chat_bubble_outline;
      case EvidenceType.unknown:
        return Icons.help_outline;
    }
  }

  /// The evidence wording shown for a seafood category: the evidence type
  /// when one applies, else the seafood tier name (e.g. USDA / FDA program).
  ({String label, IconData icon})? _evidenceFor(
      SeafoodCategory category, FATCategoryResult? r) {
    final cred = r?.credibility;
    if (r == null || cred == null) return null;
    final type = r.seafoodEvidenceTypeFor(category);
    return type != null
        ? (label: type.label, icon: _evidenceIcon(type))
        : (label: cred.seafoodDisplayName, icon: _credIcon(cred));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: _withSpacing(18, [
              _header(),
              if (_panelPaths.isNotEmpty) _imageCarousel(),
              _productTypeBanner(),
              if (result.isPreparedFood) _preparedFoodBanner(),
              _atAGlanceCard(),
              _disclosureSummary(),
              if (_sharedPlants.isNotEmpty)
                _sharedSection()
              else if (_processor != null)
                _fsisRecordSection(),
              _categorySection(),
              // Additive / water / glaze / identity evidence cards
              // (label_evidence.dart). Display only — no status or count change.
              LabelEvidenceSection(
                  scannedText: widget.result.scannedText,
                  productType: ProductType.seafood),
              if (_envWatch.isNotEmpty)
                EnvironmentalWatchCard(matters: _envWatch),
              ...[AskTheBrandCard.maybeFrom(result)].whereType<Widget>(),
              _actions(context),
            ]),
          ),
        ),
      ),
    );
  }

  List<Widget> _withSpacing(double gap, List<Widget> children) {
    final out = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      out.add(children[i]);
      if (i != children.length - 1) out.add(SizedBox(height: gap));
    }
    return out;
  }

  // ── B1. Header ─────────────────────────────────────────────────────────
  /// FSIS public record for catfish/Siluriformes plants (USDA-inspected seafood).
  /// Mirrors the meat Results enforcement block.
  Widget _fsisRecordSection() {
    final p = _processor!;
    final asOf = p.generatedDate != null ? ' (as of ${p.generatedDate})' : '';
    final rows = <Widget>[];
    Widget line(IconData ic, Color c, String label, String detail) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(padding: const EdgeInsets.only(top: 1), child: Icon(ic, size: 16, color: c)),
            const SizedBox(width: 8),
            Expanded(
              child: RichText(
                text: TextSpan(
                  style: const TextStyle(fontSize: 13.5, color: Colors.black),
                  children: [
                    TextSpan(text: '$label  ', style: const TextStyle(fontWeight: FontWeight.w800)),
                    TextSpan(text: detail),
                  ],
                ),
              ),
            ),
          ]),
        );
    if (p.hasRecalls) {
      rows.add(line(Icons.warning_amber_rounded, const Color(0xFFC0392B), 'Recalls', '${p.recallCount} on record'));
    }
    final hh = p.humaneHandling;
    if (hh.isNotEmpty) {
      rows.add(line(Icons.pets, const Color(0xFFEF8A2B), 'Humane handling', '${hh.length} noncompliance record(s)'));
    }
    if (p.hasResidues) {
      rows.add(line(Icons.biotech_outlined, const Color(0xFFC0392B), 'Chemical residue', '${p.residueCount} violation(s) on record'));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('USDA Inspection Record',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: FATTheme.primaryGreen, borderRadius: BorderRadius.circular(16)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.displayName,
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: p.resolvedName == null ? Colors.grey : Colors.black)),
              if (p.fullAddress.isNotEmpty)
                Text(p.fullAddress,
                    style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87)),
              const SizedBox(height: 6),
              Text('USDA-inspected (catfish / Siluriformes) — EST. ${p.displayEstNumber}',
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
              if (p.endpointPlant != null)
                EstablishmentRecordRows(plant: p.endpointPlant!)
              else if (rows.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text('Clean record — no recalls, humane-handling actions, or residue violations on file$asOf.',
                      style: const TextStyle(fontSize: 13.5)),
                )
              else
                ...rows,
              _epaRow(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _imageCarousel() {
    return SizedBox(
      height: 200,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _panelPaths.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, i) => GestureDetector(
          onTap: () =>
              LabelImageViewer.open(context, _panelPaths, initialIndex: i),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(File(_panelPaths[i]),
                height: 200,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink()),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Evaluation Results',
            style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900)),
        const SizedBox(height: 6),
        Text(_formattedDate(result.scannedAt),
            style: const TextStyle(
                fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black)),
      ],
    );
  }

  // ── B3. Product Type Banner ────────────────────────────────────────────
  Widget _productTypeBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.blue.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.set_meal, size: 20, color: Colors.blue),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Seafood Product',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text(
                    result.isSiluriformes
                        ? 'Catfish / Siluriformes — USDA regulated'
                        : 'FDA regulated',
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600)),
                if (result.productionMethod != null) ...[
                  const SizedBox(height: 2),
                  Text(result.productionMethod!.displayName,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: _disclosureGreen)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Prepared / Multi-Ingredient banner ────────────────────────────────
  // Neutral context: the blue "not applicable" lights come from the
  // notRequired mechanics; this card explains why.
  Widget _preparedFoodBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.blue.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.blue.withValues(alpha: 0.45)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.ramen_dining_outlined, size: 20, color: Colors.blue),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Prepared / Multi-Ingredient Product',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue)),
                SizedBox(height: 6),
                Text(SeafoodPreparedDetector.bannerText,
                    style: TextStyle(fontSize: 14, height: 1.35)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── At-a-glance card ──────────────────────────────────────────────────
  // Mirrors the meat results screen: FSIS/FDA baseline, a single-color
  // 16-segment disclosure meter, the disclosed count, what the label is silent
  // on, and how claims are backed. Reports counts, not a grade.

  List<SeafoodCategory> get _silentSeafood => SeafoodCategory.values
      .where((c) =>
          c.isAppSupported &&
          (result.seafoodCategories[c]?.status ?? DisclosureStatus.missing) ==
              DisclosureStatus.missing)
      .toList();

  // OSHA is keyed by the number's digits — not attributable when the number
  // is shared. EPA is matched to the resolved plant only.
  bool get _hasEnforcement =>
      (_sharedPlants.isEmpty && _oshaViolation) || _epa == EpaOutcome.violation;

  String _seafoodGlanceLabel(SeafoodCategory c) {
    switch (c) {
      case SeafoodCategory.regulatoryRequiredLanguage:    return 'required basics';
      case SeafoodCategory.speciesIdentity:               return 'species';
      case SeafoodCategory.strainVariety:                 return 'strain';
      case SeafoodCategory.countryOrigin:                 return 'origin';
      case SeafoodCategory.farmVesselFishery:             return 'vessel / farm';
      case SeafoodCategory.ageAtHarvest:                  return 'harvest age';
      case SeafoodCategory.processor:                     return 'processor';
      case SeafoodCategory.who:                           return 'owner';
      case SeafoodCategory.brand:                         return 'brand';
      case SeafoodCategory.productionMethodFeed:          return 'wild vs farmed';
      case SeafoodCategory.animalWelfare:                 return 'welfare';
      case SeafoodCategory.medicineAntibioticsChemicals:  return 'antibiotics';
      case SeafoodCategory.hormones:                      return 'hormones';
      case SeafoodCategory.qualityHandling:               return 'quality';
      case SeafoodCategory.organic:                       return 'organic';
      case SeafoodCategory.supplyChainIntermediary:       return 'supply chain';
    }
  }

  String _seafoodSilentSummary(List<SeafoodCategory> cats) {
    final labels = cats.map(_seafoodGlanceLabel).toList();
    final head = labels.take(4).toList();
    var s = head.join(', ');
    final rest = labels.length - head.length;
    if (rest > 0) s += ' — and $rest more';
    return s;
  }

  Widget _atAGlanceCard() {
    final silent = _silentSeafood;
    // Applicable AND examined: a category that does not apply, or that the
    // photo did not show (unless the shopper said the photos show the whole
    // label), is not counted. Same tally as the share card.
    final tally = result.seafoodDisclosureTally;
    final total = tally.examined;
    final disclosed = tally.fullyDisclosed;
    final partial = result.partialCount;
    final segments = total < 1 ? 1 : total;
    final pillLine = MeterCardText.seafoodClaimPillText(
        result.seafoodCategories, result.scannedText);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _fatGreen, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.shield_outlined, size: 16, color: _disclosureGreen),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  SeafoodDetailLines.baselineLine(result),
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Semantics(
            label:
                '${tally.summaryLine}. ${DisclosureWording.ratingDisclaimer}',
            child: Row(
            children: List.generate(segments, (i) {
              return Expanded(
                child: Container(
                  height: 12,
                  margin: EdgeInsets.only(right: i == segments - 1 ? 0 : 3),
                  decoration: BoxDecoration(
                    color: i < disclosed
                        ? _disclosureGreen
                        : Colors.black.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              );
            }),
          ),
          ),
          const SizedBox(height: 10),
          Text(DisclosureWording.headline(disclosed),
              key: const Key('disclosureHeadline'),
              style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: Colors.black,
                  height: 1.05)),
          const SizedBox(height: 6),
          Text(tally.caption,
              key: const Key('disclosureCaption'),
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.black.withValues(alpha: 0.75))),
          const SizedBox(height: 8),
          // Rule 1 — directly under the count.
          const Text(DisclosureWording.ratingDisclaimer,
              key: Key('disclosureDisclaimer'),
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.black)),
          if (partial > 0) ...[
            const SizedBox(height: 4),
            Text('$partial more partially disclosed',
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w600, color: _fatAmber)),
          ],
          if (silent.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
                '${result.absentText}: ${_seafoodSilentSummary(silent)}',
                style: TextStyle(
                    fontSize: 13.5, color: Colors.black.withValues(alpha: 0.7))),
          ],
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.info_outline,
                    size: 13, color: Colors.black.withValues(alpha: 0.7)),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(pillLine,
                      style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.black.withValues(alpha: 0.7))),
                ),
              ],
            ),
          ),
          if (_hasEnforcement) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.gavel, size: 14, color: Color(0xFFB45309)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Processor has federal enforcement violations on record — see the processor section below.',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFFB45309)),
                  ),
                ),
              ],
            ),
          ],
          // Lead-in to the detail cards that follow.
          if (tally.moreInformation != null) ...[
            const SizedBox(height: 10),
            Text(tally.moreInformation!,
                key: const Key('disclosureMoreInformation'),
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.black)),
          ],
        ],
      ),
    );
  }

  // ── B4. Disclosure Summary (3 credibility tiers) ───────────────────────
  Widget _disclosureSummary() {
    // Count each kind of evidence by the wording its category row shows, so
    // the summary and the rows always agree.
    final evidenceCounts = <String, ({IconData icon, int count})>{};
    for (final c in SeafoodCategory.values) {
      final e = _evidenceFor(c, result.seafoodCategories[c]);
      if (e == null) continue;
      evidenceCounts[e.label] =
          (icon: e.icon, count: (evidenceCounts[e.label]?.count ?? 0) + 1);
    }
    final hasDisclosed = result.knownCount + result.partialCount > 0;
    final notRequiredCount = result.seafoodCategories.values
        .where((r) => r.status == DisclosureStatus.notRequired)
        .length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _fatGreen,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _fatGreen),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('What This Label Discloses',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          _dotRow(_disclosureGreen, DisclosureDisplayStatus.fullyDisclosed.label,
              result.knownCount),
          const SizedBox(height: 10),
          _dotRow(_fatAmber, DisclosureDisplayStatus.partiallyDisclosed.label,
              result.partialCount),
          const SizedBox(height: 10),
          // Nothing found: "Not examined" unless the shopper said the photos
          // show the whole label.
          result.wholeLabelPhotographed
              ? _dotRow(_fatRed, DisclosureDisplayStatus.notDisclosed.label,
                  result.missingCount)
              : _dotRow(const Color(0xFF6B7280),
                  DisclosureDisplayStatus.notExamined.label, result.missingCount),
          if (notRequiredCount > 0) ...[
            const SizedBox(height: 10),
            _dotRow(Colors.blue, DisclosureDisplayStatus.notApplicable.label,
                notRequiredCount),
          ],
          if (hasDisclosed) ...[
            const SizedBox(height: 12),
            Container(height: 1, color: Colors.black.withValues(alpha: 0.12)),
            const SizedBox(height: 12),
            const Text('Evidence supporting a claim',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 10),
            for (final e in evidenceCounts.entries) ...[
              _credRow(e.key, e.value.icon, e.value.count),
              const SizedBox(height: 8),
            ],
          ],
          const SizedBox(height: 4),
          const Text(
            DisclosureWording.ratingDisclaimer,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _dotRow(Color color, String label, int count) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(label,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ),
        const SizedBox(width: 8),
        Text('$count',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _credRow(String label, IconData icon, int count) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Icon(icon, size: 14, color: Colors.black.withValues(alpha: 0.7)),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(label,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        ),
        Text('$count',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ],
    );
  }

  // ── B6. Category Section ───────────────────────────────────────────────
  Widget _categorySection() {
    final appCats =
        SeafoodCategory.values.where((c) => c.isAppSupported).toList();
    final websiteCats =
        SeafoodCategory.values.where((c) => !c.isAppSupported).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Transparency Categories',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
        const SizedBox(height: 14),
        ..._withSpacing(14, appCats.map(_categoryCard).toList()),
        if (websiteCats.isNotEmpty) ...[
          const SizedBox(height: 8),
          const Text('Website Only',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
          const SizedBox(height: 14),
          ..._withSpacing(14, websiteCats.map(_websiteOnlyCard).toList()),
        ],
      ],
    );
  }

  Widget _websiteOnlyCard(SeafoodCategory category) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _fatGreen,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(category.displayName,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.grey,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text('Website',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text('Visit farmanimaltransparency.com for this category.',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _categoryCard(SeafoodCategory category) {
    final value = result.seafoodCategories[category];
    final status = value?.status ?? DisclosureStatus.missing;

    String statusText;
    switch (status) {
      case DisclosureStatus.known:
        statusText =
            value?.value ?? DisclosureDisplayStatus.fullyDisclosed.label;
        break;
      case DisclosureStatus.partial:
        statusText =
            value?.value ?? DisclosureDisplayStatus.partiallyDisclosed.label;
        break;
      case DisclosureStatus.missing:
        statusText = DisclosureStatusResolver.absentLine(
            result.seafoodDisclosureStatusFor(category));
        break;
      case DisclosureStatus.notRequired:
        statusText = value?.value ?? DisclosureWording.notApplicableLine;
        break;
    }

    final isRegulatory = category == SeafoodCategory.regulatoryRequiredLanguage;
    Color subtitleColor;
    if (status == DisclosureStatus.notRequired) {
      subtitleColor = Colors.blue;
    } else if (isRegulatory && status == DisclosureStatus.known) {
      subtitleColor = _disclosureGreen;
    } else {
      subtitleColor = Colors.black;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _fatGreen,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(category.displayName,
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          Text(statusText,
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: subtitleColor)),
          if (value?.credibility != null) ...[
            const SizedBox(height: 6),
            _credibilityBadge(
                _evidenceFor(category, value)!, value!.credibilityNote),
          ] else if (value?.credibilityNote != null) ...[
            const SizedBox(height: 4),
            Text(value!.credibilityNote!,
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w600)),
          ],
          for (final line in _detailLines[category] ?? const <SeafoodDetailLine>[])
            _detailLine(line),
        ],
      ),
    );
  }

  Widget _detailLine(SeafoodDetailLine line) {
    final isFlag = line.kind == SeafoodDetailKind.flag;
    const flagColor = Color(0xFFB45309);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
                isFlag ? Icons.flag_outlined : Icons.subdirectory_arrow_right,
                size: 14,
                color: isFlag ? flagColor : Colors.black54),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(line.text,
                    style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: isFlag ? flagColor : Colors.black)),
                // Same link pattern as NcHogLagoonCard (url_launcher, external).
                if (line.link != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: GestureDetector(
                      onTap: () => _launch(Uri.parse(line.link!.url)),
                      child: Text(line.link!.label,
                          style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue)),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// The type of evidence behind a claim — one neutral color for every type:
  /// they are kinds of evidence, not ranks.
  Widget _credibilityBadge(({String label, IconData icon}) e, String? note) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(e.icon, size: 14, color: Colors.black),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(e.label,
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
          Text(note,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        ],
      ],
    );
  }

  // ── B7. Actions ────────────────────────────────────────────────────────
  Widget _actions(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _primaryButton(
                _didSave ? 'Saved' : (_saving ? 'Saving…' : 'Save'),
                (_didSave || _saving) ? null : _save,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(child: _primaryButton('Share', _share)),
          ],
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: _questions,
          child: Container(
            width: double.infinity,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _orange,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.help_outline, color: Colors.white),
                SizedBox(width: 8),
                Text('Questions?',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Done',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black)),
        ),
      ],
    );
  }

  Widget _primaryButton(String label, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.6 : 1,
        child: Container(
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _fatGreen,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(label,
              style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black)),
        ),
      ),
    );
  }

  // ── Actions logic ──────────────────────────────────────────────────────
  Future<void> _save() async {
    if (_saving || _didSave) return;
    setState(() => _saving = true);
    await ScanStore.instance.saveResult(result);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _didSave = true;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Saved to scan history.')),
    );
  }

  String _summaryText() {
    final lines = <String>[
      'Farm Animal Transparency (FAT) — Seafood Evaluation',
      'Date: ${_formattedDate(result.scannedAt)}',
      '',
    ];
    for (final cat in SeafoodCategory.values) {
      final r = result.seafoodCategories[cat] ?? FATCategoryResult.missing;
      var line =
          '${cat.displayName}: ${result.seafoodDisclosureStatusFor(cat).label}';
      final evidence = r.seafoodEvidenceTypeFor(cat);
      if (evidence != null) line += ' [${evidence.shortLabel}]';
      if (!cat.isAppSupported) line += ' (website only)';
      lines.add(line);
      for (final d in _detailLines[cat] ?? const <SeafoodDetailLine>[]) {
        lines.add('  ${d.text}');
      }
    }
    final pd = _processor;
    if (result.detectedEstablishmentNumber != null) {
      lines.add('');
      lines.add('USDA EST. ${result.detectedEstablishmentNumber}');
    }
    if (_sharedPlants.isNotEmpty) {
      lines.add(EstablishmentsService.sharedHeadline(_sharedPlants.length));
      for (final p in _sharedPlants) {
        lines.add('- ${p.name} · ${p.establishmentNumber} · ${p.cityState}');
      }
      if (_epa == EpaOutcome.sharedOnFile) lines.add(EpaService.sharedOnFileText);
    } else if (pd != null) {
      lines.add('Name: ${pd.displayName}');
      if (pd.fullAddress.isNotEmpty) lines.add('Location: ${pd.fullAddress}');
    }
    // Diagnostic tail: exactly what the OCR read (mirrors the meat summary).
    final ocr = result.scannedText.trim();
    if (ocr.isNotEmpty) {
      lines.add('');
      lines.add('SCANNED LABEL TEXT (as read by OCR):');
      lines.add(ocr);
    }
    lines.add('');
    lines.add('Generated by the FAT App — farmanimaltransparency.com');
    return lines.join('\n');
  }

  Future<void> _share() async {
    // Primary path: render the disclosure card to a PNG and share the image.
    final shared = await shareDisclosureCard(
      context,
      result,
      shareText:
          'FAT Seafood Evaluation — ${result.seafoodDisclosureTally.summaryLine}. ${DisclosureWording.ratingDisclaimer} farmanimaltransparency.com',
    );
    if (shared) return;

    // Fallback: the original text / mailto share when image rendering fails.
    final subject =
        Uri.encodeComponent('FAT Seafood Evaluation');
    final body = Uri.encodeComponent(_summaryText());
    final uri = Uri.parse('mailto:?subject=$subject&body=$body');
    final launched = await _launch(uri);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Summary ready (${_summaryText().length} chars).')),
      );
    }
  }

  Future<void> _questions() async {
    final subject =
        Uri.encodeComponent('FAT App — Question about a seafood label');
    final body = Uri.encodeComponent('\n\n---\n${_summaryText()}');
    final uri = Uri.parse(
        'mailto:dirkadams@farmanimaltransparency.com?subject=$subject&body=$body');
    final launched = await _launch(uri);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Email: dirkadams@farmanimaltransparency.com')),
      );
    }
  }

  Future<bool> _launch(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
