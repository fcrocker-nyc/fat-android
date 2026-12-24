import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import '../widgets/label_evidence_cards.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import '../services/big_four_ownership.dart';
import '../widgets/corporate_structure_card.dart';
import '../models/fat_models.dart';
import '../interpreter/cell_cultivated_detail.dart';
import '../interpreter/disclosure_status.dart';
import '../interpreter/establishment_wording.dart';
import '../interpreter/evidence_type.dart';
import '../interpreter/label_certification.dart';
import '../interpreter/pasture_feed_split.dart';
import '../interpreter/shopkind_criteria.dart';
import '../interpreter/meat_seasoning_detail.dart';
import '../interpreter/meter_card_text.dart';
import '../interpreter/prepared_food.dart';
import '../theme/fat_theme.dart';
import '../data/pork_owner_database.dart';
import '../data/ground_beef_blending_registry.dart';
import '../data/montana_origin.dart';
import '../services/foreign_establishment_service.dart';
import '../services/recall_service.dart';
import '../services/scan_store.dart';
import '../services/epa_service.dart';
import '../services/beta_agonists_service.dart';
import '../services/environmental_watch_service.dart';
import '../widgets/environmental_watch_card.dart';
import '../services/nc_hog_lagoon_notice.dart';
import '../widgets/nc_hog_lagoon_card.dart';
import '../services/processor_service.dart';
import '../services/establishments_service.dart';
import '../widgets/establishment_cards.dart';
import '../services/feedlot_proximity_service.dart';
import '../services/swine_permit_service.dart';
import '../widgets/nearby_farms_section.dart';
import '../widgets/share_card_renderer.dart';
import '../widgets/market_concentration_block.dart';
import '../data/market_concentration.dart';
import '../data/brand_resolver.dart';
import 'certification_result_cards.dart';
import 'shopkind_screen.dart';
import '../widgets/ask_the_brand_card.dart';
import '../widgets/label_image_viewer.dart';

/// Meat / poultry scan result screen — Flutter port of iOS ResultsView.
/// Mirrors the spec section-by-section (A1–A11), constrained to the fields
/// that actually exist on FATResult / FATCategoryResult.
class ResultsScreen extends StatefulWidget {
  final FATResult result;
  /// File paths of the label panels the user photographed this session. Shown
  /// as a carousel at the top, matching iOS. Empty when opened from History
  /// (images are not persisted across sessions).
  final List<String> imagePaths;
  /// True only in a live scan session: enables the missing-EST card's
  /// "add another scan & re-evaluate" link (pops back with a sentinel the
  /// scan screen acts on). False when opened from History.
  final bool canAddScan;
  /// Sample-screen mode: an invented plant record shown in place of the
  /// network lookups. Null in normal use.
  final ProcessorRecord? sampleProcessor;
  const ResultsScreen(
      {super.key,
      required this.result,
      this.imagePaths = const [],
      this.canAddScan = false,
      this.sampleProcessor});

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  bool _didSave = false;
  bool _saving = false;
  // OSHA worker-safety penalty against the Processor (Cat 7) disclosure score.
  // Set true after the live OSHA fetch confirms a high-confidence match with
  // violations on record; the score/grade then recompute with −2 applied.
  bool _oshaViolation = false;
  // EPA (ECHO) environmental enforcement, matched to the resolved plant
  // (number + city/state) after the processor resolves. Display only on
  // Android — the disclosure count takes no penalties.
  EpaOutcome _epa = EpaOutcome.clean;

  // AMS Never Fed Beta Agonists (ractopamine) verified record — POSITIVE, plant-
  // level disclosure, NOT a score input. Null until the jsDelivr fetch resolves.
  BetaAgonistsInfo? _betaAgonists;
  // Environmental Watch litigation matters — informational, not a score input.
  List<EnvWatchMatter> _envWatch = const [];
  // FSIS public enforcement record fetched from the FAT backend (recalls,
  // humane-handling, Salmonella category, residues). Null until it loads.
  ProcessorRecord? _processor;
  /// Several FSIS plants share the scanned number and the label didn't say
  /// which (fat/v1/establishments). When non-empty, no single plant's identity
  /// or enforcement record is shown.
  List<FatEstablishment> _sharedPlants = const [];
  /// Who ultimately owns the plant: the site's parent-company database first,
  /// the on-device crosswalk second. Null when neither can attribute it.
  OwnershipDisclosure? _ownership;
  /// True once Who/Owner was written from an ownership resolution rather than
  /// from the label, so the later API result may replace the earlier local one.
  bool _whoSetFromOwnership = false;
  bool _processorLoading = true;
  // Nearby EPA-ECHO CAFO/feedlot violators (beef → feedlots 50mi; pork → hog
  // CAFOs 50mi). Fetched once the processor record supplies coordinates.
  ProximityResult? _proximity;
  String _proximityKind = ''; // 'feedlot' | 'hog CAFO'
  bool _proximityLoading = false;
  bool _proximityFinished = false;
  // State swine permit records within 50 mi of a pork plant (informational;
  // never a status/count input). Null until the dataset resolves.
  SwinePermitSummary? _swinePermits;

  @override
  void initState() {
    super.initState();
    if (widget.sampleProcessor != null) {
      // Invented sample data: nothing to look up.
      _processor = widget.sampleProcessor;
      return;
    }
    _loadOshaPenalty();
    _loadBetaAgonists();
    _loadEnvWatch();
    _loadProcessorRecord(); // chains the plant-specific recall check
    _loadForeignEstablishment();
  }

  /// Resolve a foreign establishment mark to the plant FSIS lists as eligible
  /// to export to the U.S. Additive only: a miss leaves the card as-is.
  Future<void> _loadForeignEstablishment() async {
    if (result.foreignLookupKeys.isEmpty) return;
    final rec = await ForeignEstablishmentService.instance
        .resolve(result.foreignLookupKeys);
    if (rec != null && mounted) setState(() => _foreignPlant = rec);
  }

  /// FSIS recall check, keyed by the domestic establishment number when the
  /// label has one and by the foreign establishment mark when it does not.
  /// Purely additive: a lookup failure leaves the card hidden and never
  /// changes the disclosure count.
  Future<void> _loadRecalls(
      ProcessorRecord? rec, List<FatEstablishment> shared) async {
    final token = result.recallLookupToken;
    if (token == null || token.isEmpty) return;
    // Domestic EST: keyed by the resolved plant (FSIS reuses digits across
    // plants). Foreign marks are unchanged.
    final domestic = result.detectedEstablishmentNumber != null;
    final plant = rec?.resolvedPlant;
    final check = (domestic && shared.isNotEmpty)
        ? null
        : await RecallService.instance.check(
            domestic ? RecallResolver.lookupKey(token, plant) : token);
    final d = RecallResolver.display(check,
        domestic: domestic, plant: plant, shared: shared);
    if (!mounted) return;
    if (d.kind == RecallDisplayKind.records) {
      setState(() => _recalls = d.check);
    } else if (d.kind == RecallDisplayKind.sharedOnFile) {
      setState(() => _recallsSharedOnFile = true);
    }
  }

  Future<void> _loadEnvWatch() async {
    final m = await EnvironmentalWatchService.matches(
        result.detectedEstablishmentNumber, [
      result.scannedText,
      result.categories[FATCategory.who]?.value,
      result.categories[FATCategory.brand]?.value,
    ]);
    if (m.isNotEmpty && mounted) setState(() => _envWatch = m);
  }

  Future<void> _loadBetaAgonists() async {
    final info =
        await BetaAgonistsService.lookup(result.detectedEstablishmentNumber);
    if (info != null && mounted) setState(() => _betaAgonists = info);
  }

  /// Establishment's registered owner/parent from the FSIS directory record.
  /// The DBA field lists doing-business-as / parent entities (e.g. "JBS USA
  /// Food Company; Swift Beef Company"); the first entry differing from the
  /// plant name is the parent. With no distinct parent, the operating company
  /// (the establishment name) is the owner the record discloses.
  String? _ownerFromDirectory(ProcessorRecord p) {
    final name = (p.directoryName ?? '').trim();
    final dba = p.dba;
    if (dba != null && dba.trim().isNotEmpty) {
      final parts = dba
          .split(';')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
      final parent = parts.firstWhere(
          (s) => s.toLowerCase() != name.toLowerCase(),
          orElse: () => '');
      if (parent.isNotEmpty) return parent;
    }
    return name.isEmpty ? null : name;
  }

  /// Overlay the FSIS-directory owner onto Who/Owner when the label didn't
  /// already disclose a brand owner. The EST number on the label makes this a
  /// public-record disclosure, so it counts toward the 16 (USDA Process Verified Program) —
  /// consistent with how Processor counts from the EST number. Mutates the
  /// (modifiable) categories map in place; caller wraps this in setState.
  void _applyDirectoryOwner(ProcessorRecord rec) {
    if (result.isSeafood) return;
    // Never override an owner the label itself disclosed. One we wrote from a
    // previous (local-crosswalk) resolution may be replaced by the API result.
    if (result.categories[FATCategory.who]?.status == DisclosureStatus.known &&
        !_whoSetFromOwnership) {
      return;
    }
    final est = result.detectedEstablishmentNumber ?? rec.estNumber;
    // Prefer the resolved ultimate parent. The raw DBA heuristic below returns
    // whichever entity FSIS lists first, which for EST 245 is "IBP, inc." — a
    // name retired in 2001 — rather than Tyson Foods.
    final res = _ownership;
    if (res != null) {
      var note =
          'Ultimate parent of the establishment printed on this label. ${res.basis}';
      final op = res.operatingCompany;
      if (op != null &&
          op.isNotEmpty &&
          op.toLowerCase() != res.parentName.toLowerCase()) {
        note += ' Operating company on the record: $op.';
      }
      result.categories[FATCategory.who] = FATCategoryResult(
        status: DisclosureStatus.known,
        value: res.parentName,
        credibility: ClaimCredibility.usdaApproved,
        credibilityNote: note,
      );
      _whoSetFromOwnership = true;
      return;
    }
    final owner = _ownerFromDirectory(rec);
    if (owner == null) return;
    result.categories[FATCategory.who] = FATCategoryResult(
      status: DisclosureStatus.known,
      value: owner,
      credibility: ClaimCredibility.usdaApproved,
      credibilityNote:
          'Owner/operator on record in the USDA establishment directory '
          'for EST $est. Identified from the establishment number printed on '
          'the label.',
    );
  }

  Future<void> _loadProcessorRecord() async {
    final est = result.detectedEstablishmentNumber;
    final website = await ProcessorService.fetch(est);
    // Collision-safe identity: FSIS reuses some numbers across plants, so
    // resolve the label's mark (keeping a "P-" prefix or letter suffix)
    // against fat/v1/establishments. Offline / error → null → the
    // digits-keyed website record as before.
    ScanOutcome outcome = ScanOutcome(website, const []);
    var numberShared = false;
    if (est != null && est.isNotEmpty) {
      final mark = EstablishmentsService.labelMark(est, result.scannedText);
      final resp = await EstablishmentsService.lookup(mark);
      outcome = EstablishmentsService.scanOutcome(website, mark, resp);
      numberShared = (resp?.count ?? 0) > 1;
    }
    final rec = outcome.record;
    final shared = outcome.shared;
    // Owner attribution in the ambiguous case only when every plant behind the
    // number maps to the same parent company.
    ProcessorRecord? ownerSource = rec;
    if (shared.isNotEmpty) {
      final parents =
          shared.map((p) => (p.parentCompany ?? '').toLowerCase()).toSet();
      ownerSource = (parents.length == 1 && parents.first.isNotEmpty)
          ? website
          : null;
    }
    if (mounted) {
      setState(() {
        _processor = rec;
        _sharedPlants = shared;
        _processorLoading = false;
        if (ownerSource == null && shared.isNotEmpty && !result.isSeafood) {
          // Different parents behind the number: Who/Owner Partial, never Known.
          EstablishmentsService.applySharedOwner(result.categories, shared);
        }
        final o = ownerSource;
        if (o != null) {
          // Local crosswalk first so the card is populated immediately; the
          // API result replaces it below when one comes back.
          _ownership = BigFourOwnership.resolveLocal(
            establishmentNumber: o.estNumber,
            name: o.directoryName ?? '',
            dba: o.dba,
            species: BigFourOwnership.speciesFor(
                o.primarySpecies, '${o.directoryName ?? ''} ${o.dba ?? ''}'),
          );
          _applyDirectoryOwner(o);
        }
      });
    }
    _loadEpa(rec, shared, numberShared);
    _loadRecalls(rec, shared);
    // Then the site's parent-company database, which is authoritative, covers
    // parents the crosswalk does not, and can be corrected without an app
    // release. A miss or a network failure leaves the local result standing.
    final o = ownerSource;
    if (o != null) {
      // Key the parent lookup by the resolved plant's own number (M969G, not
      // 969 — FSIS reuses digits across plants).
      final full = shared.isEmpty ? rec?.fullEstNumber : null;
      final api = await ParentCompanyService.lookup(full != null
          ? full.split('+').first
          : (result.detectedEstablishmentNumber ?? o.estNumber));
      if (api != null && mounted) {
        setState(() {
          _ownership = api;
          _applyDirectoryOwner(o);
        });
      }
    }
    // Chain the environmental-proximity lookup off the resolved plant's
    // coordinates (endpoint latitude/longitude, else the website geolocation
    // when that record is confirmed as this plant). A shared number guesses
    // no location unless every candidate sits within 10 miles.
    final pt = EstablishmentsService.proximityPoint(rec, shared);
    if (pt != null) {
      final (lat, lon) = pt;
      final labelSpecies =
          (result.categories[FATCategory.species]?.value ?? '').toLowerCase();
      final sp = [rec?.primarySpecies, website?.primarySpecies, labelSpecies]
          .whereType<String>()
          .firstWhere((s) => s.trim().isNotEmpty, orElse: () => '')
          .toLowerCase();
      final isBeef = sp.contains('beef') || sp.contains('cattle');
      final isPork =
          !isBeef && (sp.contains('pork') || sp.contains('hog') || sp.contains('swine'));
      if ((isBeef || isPork) && mounted) {
        // Show the section (heading + explainer + loading row) while the
        // lookup runs; a null result then shows the "couldn't be loaded" card.
        setState(() {
          _proximityKind = isBeef ? 'feedlot' : 'hog CAFO';
          _proximityLoading = true;
        });
        final prox = isBeef
            ? await FeedlotProximityService.feedlot(lat, lon)
            : await FeedlotProximityService.hog(lat, lon);
        if (mounted) {
          setState(() {
            _proximity = prox;
            _proximityLoading = false;
            _proximityFinished = true;
          });
        }
      }
      // State permit records: pork meat-lane scans only.
      if (result.productType == ProductType.meat &&
          !result.isPreparedFood &&
          (sp.contains('pork') || sp.contains('hog') || sp.contains('swine'))) {
        final data = await SwinePermitService.load();
        if (data != null && mounted) {
          final parent = shared.isNotEmpty
              ? (shared.map((p) => p.parentCompany ?? '').toSet().length == 1
                  ? shared.first.parentCompany
                  : null)
              : (_ownership?.parentName ?? rec?.resolvedPlant?.parentCompany);
          final summary = data.summaryFor(
              SwinePermitData.plantKey(rec, shared),
              plantParentName: parent);
          if (summary != null && !summary.isEmpty) {
            setState(() {
              _swinePermits = summary;
              if (_proximityKind.isEmpty) {
                _proximityKind = 'hog CAFO';
                _proximityFinished = true;
              }
            });
          }
        }
      }
    }
  }

  Future<void> _loadEpa(ProcessorRecord? rec, List<FatEstablishment> shared,
      bool numberShared) async {
    final o = await EpaService.outcome(result.detectedEstablishmentNumber,
        plant: rec == null ? null : EpaPlant.fromRecord(rec),
        numberShared: numberShared,
        sharedPlants: shared.map(EpaPlant.fromEstablishment).toList());
    if (mounted) setState(() => _epa = o);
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
      // Penalty fires only on a high-confidence match with actual violations.
      final hasViolations = d['found'] == true &&
          d['match_confidence'] == 'high' &&
          s is Map &&
          (((s['total_violations'] ?? 0) as num).toInt() > 0);
      if (hasViolations && mounted) {
        setState(() => _oshaViolation = true);
      }
    } catch (_) {
      // Network/parse failure → no penalty applied (fail-open).
    }
  }

  FATResult get result => widget.result;

  /// Cat. 2 cell-cultivated awareness line, derived from the saved scanned
  /// text (display-only; no status or count change).
  List<String> get _cellCultivatedLines => CellCultivatedDetail.meatLines(result);

  /// Cat. 14 "seasoned / marinated" detail lines, derived from the saved
  /// scanned text (display-only; no status or count change).
  List<String> get _seasoningLines => MeatSeasoningDetail.forResult(result);

  /// Panel image paths to show: the ones passed in this session if present,
  /// else the paths persisted on the result (History re-open).
  List<String> get _panelPaths =>
      widget.imagePaths.isNotEmpty ? widget.imagePaths : widget.result.imagePaths;

  // ── Palette (spec section D) ───────────────────────────────────────────
  static const _disclosureGreen = Color(0xFF34A853); // ✓ disclosed
  RecallCheck? _recalls;
  /// Shared number the label didn't resolve and a candidate plant has
  /// recalls or public health alerts on file.
  bool _recallsSharedOnFile = false;
  ForeignEstablishmentRecord? _foreignPlant;

  static const _disclosureBlue = Color(0xFF2563EB); //  ⓘ not applicable (exemption)
  static const _fatAmber = FATTheme.fatAmber; //         ⚠ partial / USDA-reviewed
  static const _fatRed = FATTheme.fatRed; //             ✗ missing
  static const _fatGreen = FATTheme.primaryGreen; //     sage card BG
  static const _fatGreenLight = Color(0xFFDEE1D7); //    nested card BG
  static const _orange = FATTheme.fatOrange;

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  String _formattedDate(DateTime d) =>
      '${_months[d.month - 1]} ${d.day}, ${d.year}';

  static const _conflictPurple = Color(0xFF7E22CE);
  static const _notExaminedGray = Color(0xFF6B7280);

  /// One color per displayed status; every use also carries the status label
  /// or icon, so color is never the only cue.
  Color _statusColor(DisclosureDisplayStatus s) {
    switch (s) {
      case DisclosureDisplayStatus.fullyDisclosed:
        return _disclosureGreen;
      case DisclosureDisplayStatus.partiallyDisclosed:
        return _fatAmber;
      case DisclosureDisplayStatus.notDisclosed:
        return _fatRed;
      case DisclosureDisplayStatus.notApplicable:
        // Neutral blue — not applicable under an exemption, never a failure.
        return _disclosureBlue;
      case DisclosureDisplayStatus.notExamined:
        return _notExaminedGray;
      case DisclosureDisplayStatus.conflictingEvidence:
        return _conflictPurple;
    }
  }

  IconData _statusIcon(DisclosureDisplayStatus s) {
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

  /// Icons for the five evidence types. One neutral color is used for all of
  /// them: they are kinds of evidence, not ranks.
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

  Color _captivityColor(CaptivityStatus c) {
    switch (c) {
      case CaptivityStatus.packerOwned:
        return _fatRed;
      case CaptivityStatus.packerContracted:
        return _orange;
      case CaptivityStatus.independent:
        return _disclosureGreen;
      case CaptivityStatus.undisclosed:
        return Colors.grey;
    }
  }

  IconData _captivityIcon(CaptivityStatus c) {
    switch (c) {
      case CaptivityStatus.packerOwned:
        return Icons.lock;
      case CaptivityStatus.packerContracted:
        return Icons.link;
      case CaptivityStatus.independent:
        return Icons.handshake_outlined;
      case CaptivityStatus.undisclosed:
        return Icons.help_outline;
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────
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
              // 1. Red flags lead: a record-backed finding (active recall,
              //    delisted foreign plant, or a missing establishment number
              //    on a whole-label scan). Each line jumps to its detail card.
              if (_redFlags.isNotEmpty) _redFlagBanner(_redFlags),
              // 2. The disclosure meter — the one-glance answer.
              _atAGlanceCard(),
              // 3. What the label says, then the evidence behind its claims.
              _scanResultCard(),
              _disclosureSummary(),
              // 4. What FAT matched from public records.
              if (_concentration != null)
                MarketConcentrationBlock(
                  summary: _concentration!,
                  onSeeDetails: result.detectedEstablishmentNumber != null
                      ? _scrollToOwnership
                      : null,
                ),
              // Montana call-out — processed-in-MT and/or Abundant Montana brand.
              ...[MontanaOriginCard.maybeFrom(_montanaResult())].whereType<Widget>(),
              ..._estWarnings(),
              if (result.detectedEstablishmentNumber != null) _processorSection(),
              if (_proximityKind.isNotEmpty)
                NearbyFarmsSection(
                  isHog: _proximityKind == 'hog CAFO',
                  isLoading: _proximityLoading,
                  lookupFinished: _proximityFinished,
                  result: _proximity,
                  permitLines: _swinePermits?.cardLines ?? const [],
                  onOpenUrl: _openUrl,
                ),
              // Informational only — no status, count, index or penalty change.
              if (_showsNcHogLagoonCard) const NcHogLagoonCard(),
              _categorySection(),
              if (_pastureFeedSplit.hasFindings) _pastureFeedCard(),
              ...[AskTheBrandCard.maybeFrom(result)].whereType<Widget>(),
              _shopKindCard(),
              // Certification result cards (grass-fed / welfare cert / pasture /
              // regenerative) — each renders only when detected on the label.
              ...[
                CertificationResultCard.maybeFrom(result, result.scannedText),
                GrassFedResultCard.maybeFrom(result, result.scannedText),
                PoultryChillCard.maybeFrom(result, result.scannedText),
                MechanicalTenderizationCard.maybeFrom(result, result.scannedText),
                GroundBeefContextCard.maybeFrom(result, result.scannedText),
                PastureResultCard.maybeFrom(result, result.scannedText),
                RegenerativeResultCard.maybeFrom(result, result.scannedText),
              ].whereType<Widget>(),
              // Ingredient / additive / processing / product-identity evidence
              // cards (label_evidence.dart). Display only — no status or count change.
              LabelEvidenceSection(
                  scannedText: result.scannedText,
                  productType: ProductType.meat,
                  chillCardShown:
                      PoultryChillCard.maybeFrom(result, result.scannedText) !=
                          null),
              if (_envWatch.isNotEmpty)
                EnvironmentalWatchCard(matters: _envWatch),
              _actions(context),
            ]),
          ),
        ),
      ),
    );
  }

  /// Insert [gap] between non-null children (mirrors VStack spacing).
  List<Widget> _withSpacing(double gap, List<Widget> children) {
    final out = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      out.add(children[i]);
      if (i != children.length - 1) out.add(SizedBox(height: gap));
    }
    return out;
  }

  /// Scanned label panels, horizontally scrollable (mirrors iOS imageSection).
  Widget _imageCarousel() {
    return SizedBox(
      height: 200,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _panelPaths.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, i) => GestureDetector(
          onTap: () => LabelImageViewer.open(context, _panelPaths,
              initialIndex: i),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(
              File(_panelPaths[i]),
              height: 200,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
  }

  // ── A1. Header ─────────────────────────────────────────────────────────
  Widget _header() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Label Analysis',
            style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900)),
        const SizedBox(height: 6),
        Row(children: [
          Text(_formattedDate(result.scannedAt),
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black)),
          if (result.isRevised) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text('REVISED',
                  style: TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w900, color: Colors.black)),
            ),
          ],
        ]),
      ],
    );
  }

  // ── Disclosure meter card (Appendix F, F.2) ────────────────────────────
  // Sixteen segments, one per FAT category, each in the color of that
  // category's displayed status; the caption under the headline (never
  // "of 16"); the rating disclaimer directly under the count; and a legend of
  // all six statuses. Reports counts, not a verdict — no letter grade.

  List<FATCategory> _categoriesWith(DisclosureDisplayStatus status) =>
      FATCategory.values
          .where((c) => result.disclosureStatusFor(c) == status)
          .toList();

  String _glanceLabel(FATCategory c) {
    switch (c) {
      case FATCategory.usdaFsisRequiredLanguage: return 'required basics';
      case FATCategory.species:                  return 'species';
      case FATCategory.breed:                    return 'breed';
      case FATCategory.countryOrigin:            return 'origin';
      case FATCategory.farmRanch:                return 'farm';
      case FATCategory.ageAtSlaughter:           return 'age at slaughter';
      case FATCategory.processor:                return 'processor';
      case FATCategory.who:                      return 'owner';
      case FATCategory.brand:                    return 'brand';
      case FATCategory.feed:                     return 'feed';
      case FATCategory.animalWelfare:            return 'animal welfare';
      case FATCategory.medicine:                 return 'antibiotics';
      case FATCategory.hormones:                 return 'hormones';
      case FATCategory.qualityPalatability:      return 'quality';
      case FATCategory.organic:                  return 'organic';
      case FATCategory.supplyChainIntermediary:  return 'supply chain';
    }
  }

  String _silentSummary(List<FATCategory> cats) {
    final labels = cats.map(_glanceLabel).toList();
    final head = labels.take(4).toList();
    var s = head.join(', ');
    final rest = labels.length - head.length;
    if (rest > 0) s += ' — and $rest more';
    return s;
  }

  Widget _atAGlanceCard() {
    final tally = result.disclosureTally;
    final notExamined = _categoriesWith(DisclosureDisplayStatus.notExamined);
    final notDisclosed = _categoriesWith(DisclosureDisplayStatus.notDisclosed);
    final moreInformation = tally.moreInformation;
    final naLine = MeterCardText.notApplicableLine(result.categories);
    final ingredientLine = MeterCardText.ingredientStatementLine(
      isPreparedFood: result.isPreparedFood,
      scannedText: result.scannedText,
    );
    const categories = FATCategory.values;

    return Container(
      key: const Key('card.disclosureMeter'),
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
          const Text('Disclosure meter',
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: Colors.black)),
          const SizedBox(height: 12),
          // Prepared / multi-ingredient lane: lead with the ingredients
          // statement (9 CFR 317.2(c)(2), 381.118). Informational only — it
          // changes no count or status.
          if (ingredientLine != null) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.list_alt, size: 16, color: _disclosureBlue),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(ingredientLine,
                      style: const TextStyle(
                          fontSize: 13.5, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          // Sixteen segments, one per FAT category, in category order. Each
          // takes the color of that category's status.
          Semantics(
            label: tally.accessibilitySummary,
            child: Row(
              key: const Key('disclosureMeter'),
              children: [
                for (var i = 0; i < categories.length; i++)
                  Expanded(
                    child: Container(
                      height: 14,
                      margin: EdgeInsets.only(
                          right: i == categories.length - 1 ? 0 : 3),
                      decoration: BoxDecoration(
                        color: _statusColor(
                            result.disclosureStatusFor(categories[i])),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Headline: how many categories are fully disclosed. The line
          // under it gives the categories that are applicable AND were
          // examined — never "of 16".
          Text(tally.headline,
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
          const SizedBox(height: 12),
          // Legend: each status this label has, with its label, color and
          // count. A zero-count red or purple row reads as a finding.
          for (final status in DisclosureDisplayStatus.values)
            if (tally.count(status) > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 20,
                    child: Icon(_statusIcon(status),
                        size: 16, color: _statusColor(status)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(status.label,
                        style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.black)),
                  ),
                  const SizedBox(width: 8),
                  Text('${tally.count(status)}',
                      style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.bold,
                          color: Colors.black)),
                ],
              ),
            ),
          if (naLine != null) ...[
            const SizedBox(height: 5),
            Text(naLine,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _disclosureBlue)),
          ],
          // What the photo did not show — never reported as missing from the
          // package.
          if (notExamined.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
                '${DisclosureWording.notVisible}: ${_silentSummary(notExamined)}',
                style: TextStyle(
                    fontSize: 13.5,
                    color: Colors.black.withValues(alpha: 0.75))),
          ],
          if (notDisclosed.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
                '${DisclosureDisplayStatus.notDisclosed.label}: ${_silentSummary(notDisclosed)}',
                style: TextStyle(
                    fontSize: 13.5,
                    color: Colors.black.withValues(alpha: 0.75))),
          ],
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
          if (moreInformation != null) ...[
            const SizedBox(height: 10),
            Text(moreInformation,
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

  // OSHA is keyed by the number's digits, so when several plants share the
  // number it can't be attributed to one plant: not shown. EPA is matched to
  // the resolved plant; a shared number never reports a violation.
  bool get _hasEnforcement =>
      (_sharedPlants.isEmpty && _oshaViolation) ||
      _epa == EpaOutcome.violation;

  // ── Red flags (lead the report) ────────────────────────────────────────
  // A finding serious enough to sit above the disclosure meter. Each one is
  // backed by a public record; information the label simply does not show is
  // never a red flag — the meter reports that. `key` is the card that carries
  // the detail.

  final GlobalKey _recallKey = GlobalKey();
  final GlobalKey _importedKey = GlobalKey();
  final GlobalKey _estMissingKey = GlobalKey();

  List<({GlobalKey key, String text})> get _redFlags {
    final flags = <({GlobalKey key, String text})>[];
    final active = _recalls?.activeMatches.length ?? 0;
    if (active > 0) {
      flags.add((
        key: _recallKey,
        text: active == 1
            ? 'Active USDA recall on this establishment'
            : '$active active USDA recalls on this establishment',
      ));
    }
    final plant = _foreignPlant;
    if (result.isImported && plant != null && !plant.eligible) {
      flags.add((
        key: _importedKey,
        text: 'USDA has delisted the foreign establishment on this label',
      ));
    }
    // Only when the shopper said the photos show the whole label. Otherwise
    // the number is "not visible", which is not evidence it is missing.
    if (result.estMissing && result.wholeLabelPhotographed) {
      flags.add((
        key: _estMissingKey,
        text: 'No establishment number found on the label',
      ));
    }
    return flags;
  }

  void _scrollToCard(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(ctx,
          duration: const Duration(milliseconds: 400), alignment: 0.0);
    }
  }

  Widget _redFlagBanner(List<({GlobalKey key, String text})> flags) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: _fatRed.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _fatRed.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final flag in flags)
            Semantics(
              button: true,
              hint: 'Shows the details further down',
              child: InkWell(
                onTap: () => _scrollToCard(flag.key),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.warning_rounded, size: 20, color: _fatRed),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(flag.text,
                            style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.black)),
                      ),
                      const SizedBox(width: 8),
                      Icon(Icons.keyboard_arrow_down, size: 20, color: _fatRed),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ── A5. EST Warnings ───────────────────────────────────────────────────

  /// Small schematic of the round USDA inspection legend — where the
  /// establishment number officially lives. Drawn, not an asset.
  Widget _inspectionLegendSchematic() {
    Widget line(String t, double size, FontWeight w) => Text(t,
        style: TextStyle(fontSize: size, fontWeight: w, color: Colors.black, height: 1.1));
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: 78,
        height: 78,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.black, width: 2),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          line('U.S.', 9, FontWeight.w900),
          line('INSPECTED', 7, FontWeight.w700),
          line('AND PASSED BY', 5.5, FontWeight.w600),
          line('DEPARTMENT OF', 5.5, FontWeight.w600),
          line('AGRICULTURE', 7, FontWeight.w700),
          line('EST. 38', 8, FontWeight.w900),
        ]),
      ),
      const Text('(schematic)',
          style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: Colors.black54)),
    ]);
  }

  /// Brand clue for the missing-EST card: recognized brand → owning company →
  /// establishments this database attributes to that company. A lead, never
  /// an identification.
  (String, String, List<String>)? _estBrandClue() {
    final r = PorkOwnerDatabase.detectOwnerAnySpeciesInText(
        result.scannedText.toLowerCase());
    if (r != null) {
      return (r.detectedBrand, r.owner.name,
          PorkOwnerDatabase.establishmentsForOwner(r.owner.id));
    }
    final brand = result.categories[FATCategory.brand]?.value;
    final company = result.categories[FATCategory.who]?.value;
    if (brand != null && company != null) {
      final lc = company.toLowerCase();
      for (final o in PorkOwnerDatabase.allOwners) {
        final key = o.name.toLowerCase().split(RegExp(r'[(,]')).first;
        final token = key
            .split(' ')
            .where((t) => t.length > 3 && t != 'the')
            .toList();
        if (token.isNotEmpty && lc.contains(token.first)) {
          return (brand, company, PorkOwnerDatabase.establishmentsForOwner(o.id));
        }
      }
      return (brand, company, const []);
    }
    return null;
  }

  Widget _estMissingCard() {
    const bodyStyle = TextStyle(
        fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black, height: 1.25);
    final clue = _estBrandClue();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _fatRed.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _fatRed.withValues(alpha: 0.5)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.dangerous, color: _fatRed, size: 22),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
                result.wholeLabelPhotographed
                    ? 'No Establishment Number Found'
                    : 'Establishment number: ${DisclosureWording.notVisible}',
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold, color: _fatRed)),
            const SizedBox(height: 8),
            const Text(
                'A USDA establishment number (EST. #) is required on all federally inspected meat and poultry labels under 9 CFR 317.2 and 381.96.',
                style: bodyStyle),
            const SizedBox(height: 8),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Expanded(
                child: Text(
                    'The number’s official home is the round USDA inspection seal — “U.S. INSPECTED AND PASSED BY DEPARTMENT OF AGRICULTURE,” with “EST. (number)” for meat or “P-(number)” for poultry in its center.',
                    style: bodyStyle),
              ),
              const SizedBox(width: 10),
              _inspectionLegendSchematic(),
            ]),
            const SizedBox(height: 8),
            const Text(
                'If it is not inside the seal, the regulations permit it elsewhere only “in a prominent and legible manner” — for example on a lid, a closure clip, or an insert visible through the packaging, always with the EST prefix (9 CFR 317.2(i); for poultry, 9 CFR 381.123(b)).',
                style: bodyStyle),
            const SizedBox(height: 4),
            GestureDetector(
              onTap: () => _openUrl('https://www.law.cornell.edu/cfr/text/9/317.2'),
              child: const Text('(full regulation text — 9 CFR 317.2)',
                  style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.bold, color: Colors.blue)),
            ),
            const SizedBox(height: 8),
            const Text(
                'In practice, notwithstanding that language, processors often print the bare number somewhere else — on a fold of the packaging, along a seam, or in small print — with no explanation of its significance. FAT is not aware of USDA ever declaring this camouflage practice a violation. It is nonetheless a transparency problem: a number you cannot find makes it harder to check the processor’s USDA enforcement record, its role in economic concentration, its environmental record, or its OSHA worker-safety history.',
                style: bodyStyle),
            const SizedBox(height: 8),
            Text(
                result.wholeLabelPhotographed
                    ? 'The photos were marked as showing the whole label, and FAT found no establishment number in them. One could examine the package — its folds, seams, sideways and small print — for the EST.'
                    : 'FAT did not find an establishment number in the submitted image. That is not evidence the package lacks one: it may be on a part of the package that was not photographed. One could examine the package — its folds, seams, sideways and small print — for the EST.',
                style: bodyStyle),
            if (widget.canAddScan) ...[
              const SizedBox(height: 8),
              const Text(
                  'Found the EST on the package? You can add another scan of that spot — FAT will re-evaluate this label with the establishment number included, and the new evaluation will be marked “Revised” in History.',
                  style: bodyStyle),
              const SizedBox(height: 6),
              GestureDetector(
                onTap: () => Navigator.pop(context, 'fat_add_scan'),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: FATTheme.scanGreen.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_a_photo, size: 18, color: Colors.black),
                      SizedBox(width: 6),
                      Text('Add another scan & re-evaluate',
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Colors.black)),
                    ],
                  ),
                ),
              ),
            ],
            if (clue != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _orange.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Icon(Icons.lightbulb, color: _orange, size: 16),
                    const SizedBox(width: 6),
                    const Text('Brand clue',
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w900, color: Colors.black)),
                  ]),
                  const SizedBox(height: 4),
                  Text(
                      clue.$3.isEmpty
                          ? 'The brand “${clue.$1}” on this label is sold by ${clue.$2}. Brands routinely use multiple processing plants, so the processing plant that produced this package can be confirmed only from the number printed on it.'
                          : 'The brand “${clue.$1}” on this label is sold by ${clue.$2}. Establishments known to pack for ${clue.$2} include ${clue.$3.take(6).map((e) => 'EST. $e').join(', ')}. Brands routinely use multiple processing plants, so the processing plant that produced this package can be confirmed only from the number printed on it.',
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black, height: 1.25)),
                ]),
              ),
            ],
          ]),
        ),
      ]),
    );
  }

  List<Widget> _estWarnings() {
    final widgets = <Widget>[];
    if (result.estMissing) {
      widgets.add(KeyedSubtree(key: _estMissingKey, child: _estMissingCard()));
    }
    // Retail exemption — a NEUTRAL note (not a violation) when the item was
    // cut/ground/packed in-store under 9 CFR 303.1(d). Mutually exclusive with the
    // red banner above (estMissing is false when the exemption applies).
    if (result.retailExempt) {
      widgets.add(_warningBanner(
        icon: Icons.storefront_outlined,
        iconColor: _disclosureBlue,
        bgColor: _disclosureBlue.withValues(alpha: 0.07),
        borderColor: _disclosureBlue.withValues(alpha: 0.45),
        title: result.retailExemptStoreName != null
            ? 'Retail Exemption — ${result.retailExemptStoreName}'
            : 'Retail Exemption',
        titleColor: _disclosureBlue,
        body:
            'This item appears to have been cut, ground, or packed in-store. Under the USDA retail store exemption (21 U.S.C. 661(c)(2); 9 CFR 303.1(d)), a store doing traditional retail cutting and grinding is not an official establishment and has no establishment number to display — so the missing EST number is not a compliance failure. The Processor, USDA inspection mark, and Supply-Chain categories are marked “not applicable” rather than “not disclosed”: the information was never required to travel from the source processing plant to the store scale label. For ground beef, the store must still keep the supplier establishment numbers in its grinder’s log (9 CFR 320.1) — ask at the counter.',
      ));
    }
    // Imported product — the label carries a foreign establishment mark
    // instead of a USDA establishment number. NEUTRAL: that is the legal
    // state for an imported package, not a compliance failure.
    if (result.isImported) {
      final plant = _foreignPlant;
      widgets.add(_warningBanner(
        key: _importedKey,
        icon: Icons.public,
        iconColor: _disclosureBlue,
        bgColor: _disclosureBlue.withValues(alpha: 0.07),
        borderColor: _disclosureBlue.withValues(alpha: 0.45),
        title: 'Imported — ${result.foreignCountry} Establishment '
            '${result.foreignEstablishment}',
        titleColor: _disclosureBlue,
        extra: plant == null
            ? null
            : _foreignPlantBlock(plant),
        body:
            'This package carries ${result.foreignCountry}’s mark of inspection '
            '(${result.foreignEstablishment}) rather than a USDA establishment '
            'number — which is what an imported USDA-regulated product bears, so '
            'the absence of a USDA number here is not a compliance failure. FAT’s '
            'processor lookup decodes domestic establishment numbers from the USDA '
            'MPI directory and cannot resolve a foreign one; USDA publishes the '
            'eligible foreign establishments by country in its Import & Export '
            'Library. Imported meat is re-inspected by USDA at the port before it '
            'enters commerce — that re-inspection is where problems with imported '
            'product are usually caught.',
      ));
    }
    // FSIS recall / public-health alert matching this establishment.
    if (_recalls != null && _recalls!.matchCount > 0) {
      widgets.add(KeyedSubtree(key: _recallKey, child: _recallBanner(_recalls!)));
    } else if (_recallsSharedOnFile) {
      widgets.add(Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(14)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.info, size: 20, color: Color(0xFF2C3E50)),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(RecallResolver.sharedOnFileText,
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
          ),
        ]),
      ));
    }
    // Prepared / Multi-Ingredient lane — a NEUTRAL context banner. The blue
    // "not applicable" lights and the reduced "of N applicable" meter come
    // from the notRequired mechanics; this card explains why.
    if (result.isPreparedFood) {
      widgets.add(_warningBanner(
        icon: Icons.ramen_dining_outlined,
        iconColor: _disclosureBlue,
        bgColor: _disclosureBlue.withValues(alpha: 0.07),
        borderColor: _disclosureBlue.withValues(alpha: 0.45),
        title: 'Prepared / Multi-Ingredient Product',
        titleColor: _disclosureBlue,
        body: result.preparedFsisJurisdiction
            ? 'This looks like a multi-ingredient prepared food under USDA jurisdiction (it carries a USDA legend or establishment number). On a prepared food the establishment number identifies the final assembler — the cannery or processing plant that made the product — not the slaughterhouse of the meat inside. The per-animal categories (breed, farm, age, feed, welfare, medicine, hormones) are marked “not applicable” rather than “not disclosed”: no U.S. labeling regulation requires a prepared-food maker to disclose them for ingredient meat — a regulatory gap, not a brand failure. Anything the brand voluntarily discloses (e.g., “made with organic chicken”) still counts and still earns its credibility tier.'
            : PreparedFoodDetector.fdaBannerText,
      ));
    }
    if (result.estSpeciesMismatch && result.estSpeciesMismatchNote != null) {
      widgets.add(_warningBanner(
        icon: Icons.warning_amber_rounded,
        iconColor: _orange,
        bgColor: _orange.withValues(alpha: 0.10),
        borderColor: _orange.withValues(alpha: 0.4),
        title: 'Establishment Number May Be Incorrect',
        titleColor: Colors.black,
        body: result.estSpeciesMismatchNote!,
      ));
    }
    if (result.speciesClaimMisuseNote != null) {
      widgets.add(_warningBanner(
        icon: Icons.help_outline,
        iconColor: _orange,
        bgColor: _orange.withValues(alpha: 0.10),
        borderColor: _orange.withValues(alpha: 0.4),
        title: "Claim Doesn't Match the Species",
        titleColor: Colors.black,
        body: result.speciesClaimMisuseNote!,
      ));
    }
    return widgets;
  }

  /// Recall / public-health-alert card. Red when an ACTIVE notice matches the
  /// establishment on the label; neutral grey when every match is closed —
  /// a closed recall is history, not a live warning.
  Widget _recallBanner(RecallCheck check) {
    final active = check.activeMatches;
    final live = active.isNotEmpty;
    final shown = live ? active : check.matches.take(2).toList();
    final color = live ? FATTheme.fatRed : Colors.black54;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: live
            ? FATTheme.fatRed.withValues(alpha: 0.08)
            : Colors.black.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(live ? Icons.warning_rounded : Icons.history,
                  size: 20, color: color),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  live
                      ? (active.length == 1
                          ? 'Active USDA recall on this establishment'
                          : '${active.length} active USDA recalls on this establishment')
                      : 'Past USDA recall on this establishment (closed)',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w800, color: color),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final r in shown) ...[
            Text(
              [
                if (r.classification.isNotEmpty) r.classification,
                if (r.date.isNotEmpty) r.date,
                if (r.recallNumber.isNotEmpty) 'Recall ${r.recallNumber}',
              ].join(' · '),
              style: const TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w700, color: Colors.black87),
            ),
            const SizedBox(height: 2),
            Text(r.title,
                style: const TextStyle(fontSize: 14, color: Colors.black87)),
            if (r.reason.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text('Reason: ${r.reason.join(', ')}',
                    style: const TextStyle(fontSize: 13, color: Colors.black54)),
              ),
            if (r.states.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text('Distribution: ${r.states.join(', ')}',
                    style: const TextStyle(fontSize: 13, color: Colors.black54)),
              ),
            if (r.url.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 8),
                child: GestureDetector(
                  onTap: () => _openUrl(r.url),
                  child: const Text('Read the USDA recall notice →',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: FATTheme.scanGreen)),
                ),
              ),
          ],
          Text(
            live
                ? 'Matched on the establishment identifier printed on this label. Check the lot number and use-by date in the USDA notice against your package — a recall covers specific production lots, not everything the processing plant makes.'
                : 'This notice is closed. It is shown as history for the establishment on this label, not a current warning.',
            style: const TextStyle(fontSize: 12.5, color: Colors.black54),
          ),
          const Text(
            'Source: USDA Recall & Public Health Alert API.',
            style: TextStyle(fontSize: 11.5, color: Colors.black45),
          ),
        ],
      ),
    );
  }

  Widget _warningBanner({
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required Color borderColor,
    required String title,
    required Color titleColor,
    required String body,
    Widget? extra,
    Key? key,
  }) {
    return Container(
      key: key,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: iconColor),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: titleColor)),
                const SizedBox(height: 4),
                ?extra,
                Text(body,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// The plant behind a foreign establishment mark, resolved against FSIS's
  /// eligible-foreign-establishment lists. Shown above the explanatory copy so
  /// the identity leads.
  Widget _foreignPlantBlock(ForeignEstablishmentRecord p) {
    final delisted = !p.eligible;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Identified: ${p.name}',
              style: const TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w800, color: Colors.black)),
          Text(
            '${p.country} · est ${p.est}'
            '${p.dateListed.isNotEmpty ? " · USDA-listed ${p.dateListed}" : ""}',
            style: const TextStyle(fontSize: 13, color: Colors.black54),
          ),
          if (delisted)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'USDA DELISTED this establishment'
                '${p.dateDelisted.isNotEmpty ? " on ${p.dateDelisted}" : ""} and has not '
                'relisted it — it is not currently eligible to export to the '
                'United States. Product already in U.S. commerce may predate the '
                'delisting.',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: FATTheme.fatRed),
              ),
            ),
          const SizedBox(height: 2),
          Text(
            delisted
                ? 'Source: USDA eligible foreign establishment lists.'
                : 'Listed by USDA as eligible to export ${p.scope.toLowerCase()} to the United States. Source: USDA eligible foreign establishment lists.',
            style: const TextStyle(fontSize: 11.5, color: Colors.black45),
          ),
        ],
      ),
    );
  }

  // ── A6. Evidence supporting a claim (Appendix F, F.3) ──────────────────

  /// Claims on the label with the type of evidence behind each, in category
  /// order. Types of evidence — not a ranking, and no score is shown.
  List<({FATCategory category, String claim, EvidenceType type})>
      get _evidenceItems {
    final out = <({FATCategory category, String claim, EvidenceType type})>[];
    for (final c in FATCategory.values) {
      final r = result.categories[c];
      final type = r?.evidenceTypeFor(c);
      if (r == null || type == null) continue;
      out.add((
        category: c,
        claim: MeterCardText.shortClaimName(r.value ?? c.displayName),
        type: type,
      ));
    }
    return out;
  }

  Widget _disclosureSummary() {
    final items = _evidenceItems;
    return Container(
      key: const Key('card.evidence'),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _fatGreen,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _fatGreen),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Evidence supporting a claim',
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: Colors.black)),
          const SizedBox(height: 4),
          InkWell(
            key: const Key('evidenceTypesInfo'),
            onTap: _showEvidenceTypes,
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.help_outline, size: 15, color: Colors.blue),
                  SizedBox(width: 4),
                  Text('The five types',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.blue)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          if (items.isEmpty)
            const Text(
                'No claim with supporting evidence to describe was visible in the submitted image.',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.black))
          else
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('“${item.claim}”',
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.black)),
                    const SizedBox(height: 3),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Icon(_evidenceIcon(item.type),
                              size: 14,
                              color: Colors.black.withValues(alpha: 0.7)),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(item.type.label,
                              style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                        '${item.category.displayName} · ${EvidenceSource.label.line}',
                        style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.black.withValues(alpha: 0.65))),
                  ],
                ),
              ),
          const SizedBox(height: 4),
          const Text(EvidenceType.notARanking,
              style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.black)),
        ],
      ),
    );
  }

  /// "The five types" sheet (iOS credibilityInfoSheet).
  void _showEvidenceTypes() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        maxChildSize: 0.95,
        builder: (_, controller) => ListView(
          key: const Key('sheet.evidenceTypes'),
          controller: controller,
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('Evidence supporting a claim',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: Colors.black)),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Done',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
                'When a label makes a claim about how an animal was raised, FAT says what type of evidence stands behind it. There are five types.',
                style: TextStyle(fontSize: 16, color: Colors.black)),
            const SizedBox(height: 14),
            for (final type in EvidenceType.values) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _fatGreen,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(_evidenceIcon(type),
                            size: 20, color: Colors.black),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(type.label,
                              style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(type.explanation,
                        style: const TextStyle(
                            fontSize: 15, color: Colors.black)),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            InkWell(
              onTap: () => _openUrl(EvidenceType.processVerifiedUrl),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.open_in_new, size: 16, color: Colors.blue),
                  SizedBox(width: 6),
                  Flexible(
                    child: Text('USDA AMS Process Verified Program',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const Text(EvidenceType.notARanking,
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.black)),
            const SizedBox(height: 14),
            Text(
                'FAT never assumes what a producer sent to USDA. If FAT does not know what was submitted for a claim, the type is “${EvidenceType.unknown.label}”.',
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.black)),
          ],
        ),
      ),
    );
  }

  // ── Scan result card (Appendix F, F.1) ─────────────────────────────────

  List<LabelCertification> get _labelCertifications =>
      LabelCertificationDetector.detect(result.scannedText);

  PastureFeedSplit get _pastureFeedSplit =>
      PastureFeedSplit.detect(result.scannedText);

  ShopKindMatch? get _shopKindMatch => ShopKindCriteria.match(
        species: result.categories[FATCategory.species]?.value,
        certifications: _labelCertifications,
        namesBetterChickenProject:
            LabelCertificationDetector.namesBetterChickenProject(
                result.scannedText),
      );

  Widget _scanFact(String title, String value, {EvidenceSource? source}) {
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

  Widget _scanResultCard() {
    final certs = _labelCertifications;
    final absent = result.absentText;
    final est = result.detectedEstablishmentNumber;
    final foreign = result.foreignEstablishment;
    return Container(
      key: const Key('card.scanResult'),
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
          const Text('Scan result',
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: Colors.black)),
          const SizedBox(height: 12),
          if (certs.isEmpty)
            _scanFact('Certification', absent)
          else ...[
            for (final cert in certs) ...[
              _scanFact('Certification named on the label', cert.name,
                  source: cert.source),
              if (cert.hasTiers)
                cert.tier != null
                    ? _scanFact('Tier or step', cert.tier!, source: cert.source)
                    : _scanFact('Tier or step', absent),
              _scanFact('What the program covers', cert.scope),
            ],
            Text(LabelCertificationDetector.sourceNote,
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.black.withValues(alpha: 0.7))),
            const SizedBox(height: 8),
          ],
          Container(height: 1, color: Colors.black.withValues(alpha: 0.12)),
          const SizedBox(height: 12),
          if (est != null) ...[
            _scanFact('Establishment number',
                'EST. ${_processor?.displayEstNumber ?? est}',
                source: EvidenceSource.label),
            const Text(EstablishmentWording.whatTheNumberMeans,
                key: Key('estMeaning'),
                style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.black)),
            const SizedBox(height: 10),
            if (_sharedPlants.isEmpty && _processor?.resolvedName != null)
              _scanFact('Plant', _processor!.displayName,
                  source: EvidenceSource.publicRecord),
            _plantRecordsLink(est, linkKey: const Key('plantRecordsLink')),
          ] else if (result.retailExempt)
            _scanFact('Establishment number',
                'Not applicable — packed in the store')
          else if (foreign != null)
            _scanFact('Foreign establishment mark', foreign,
                source: EvidenceSource.label)
          else
            _scanFact('Establishment number', absent),
          // What the photo does not show is said to be not visible — never
          // that it is not on the package.
          if (_categoriesWith(DisclosureDisplayStatus.notExamined).isNotEmpty) ...[
            const Divider(height: 20),
            KeyedSubtree(
              key: const Key('scanResultNotVisible'),
              child: _scanFact(
                  DisclosureWording.notVisible,
                  _categoriesWith(DisclosureDisplayStatus.notExamined)
                      .map((c) => c.displayName)
                      .join(' · ')),
            ),
          ],
        ],
      ),
    );
  }

  /// Link to the plant's records, worded as what it is: public records FAT
  /// has matched to this plant, with the date the data was last refreshed.
  Widget _plantRecordsLink(String est, {Key? linkKey}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          key: linkKey,
          // "/processor/est-$est" returned 404 for every establishment;
          // "/processor/<number>" is the only shape the site serves.
          onTap: () => _openUrl(_processor?.recordUrl ??
              'https://farmanimaltransparency.com/processor/$est'),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.public, size: 16, color: Colors.blue),
              SizedBox(width: 6),
              Expanded(
                child: Text(EstablishmentWording.recordsLink,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 3),
        Text(EstablishmentWording.refreshedLine(_processor?.dataRefreshed),
            style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Colors.black.withValues(alpha: 0.7))),
      ],
    );
  }

  // ── Pasture and feed (Appendix F, F.4) ─────────────────────────────────

  Widget _claimColumn(String heading, String sub, List<String> claims) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(heading,
              style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: Colors.black)),
          const SizedBox(height: 5),
          Text(sub,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.black.withValues(alpha: 0.7))),
          const SizedBox(height: 5),
          if (claims.isEmpty)
            const Text(PastureFeedSplit.noneOnLabel,
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.black))
          else
            for (final claim in claims)
              Text('• $claim',
                  style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.bold,
                      color: Colors.black)),
        ],
      ),
    );
  }

  Widget _pastureFeedCard() {
    final split = _pastureFeedSplit;
    return Container(
      key: const Key('card.pastureFeed'),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _fatGreen,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(PastureFeedSplit.title,
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: Colors.black)),
          const SizedBox(height: 10),
          _claimColumn(PastureFeedSplit.environmentHeading,
              PastureFeedSplit.environmentSub, split.raisingEnvironment),
          const SizedBox(height: 10),
          _claimColumn(PastureFeedSplit.dietHeading, PastureFeedSplit.dietSub,
              split.diet),
          const SizedBox(height: 10),
          const Text(PastureFeedSplit.explainer,
              style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.black)),
          const SizedBox(height: 10),
          Text(PastureFeedSplit.creditLine,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.black.withValues(alpha: 0.75))),
        ],
      ),
    );
  }

  // ── ASPCA ShopKind (Appendix F, F.6) ───────────────────────────────────

  /// Points to ShopKind. Names a tier ONLY when the label's species and
  /// certification step match the criteria; otherwise it shows the link and
  /// says nothing about the product's tier.
  Widget _shopKindCard() {
    final match = _shopKindMatch;
    Widget link(Key key, IconData icon, String label, VoidCallback onTap) {
      return InkWell(
        key: key,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 18, color: Colors.blue),
              const SizedBox(width: 6),
              Expanded(
                child: Text(label,
                    style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue)),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      key: const Key('card.shopKind'),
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
          const Text(ShopKindCriteria.title,
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: Colors.black)),
          const SizedBox(height: 8),
          const Text(ShopKindCriteria.intro,
              style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.black)),
          if (match != null) ...[
            const SizedBox(height: 8),
            Text(match.line,
                key: const Key('shopKindMatch'),
                style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.bold,
                    color: Colors.black)),
            const SizedBox(height: 8),
            Text(ShopKindCriteria.matchCaveat,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.black.withValues(alpha: 0.75))),
          ],
          const SizedBox(height: 4),
          link(
            const Key('shopKindOpen'),
            Icons.arrow_circle_right_outlined,
            ShopKindCriteria.howItWorksLabel,
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ShopKindScreen()),
            ),
          ),
          link(const Key('shopKindLink'), Icons.open_in_new,
              ShopKindCriteria.linkLabel, openShopKindCriteria),
        ],
      ),
    );
  }

  // ── A7. Processor / "Who Stands Behind the Label" ──────────────────────
  /// Montana call-out: processed-in-MT (from the resolved FSIS record) and/or a
  /// brand match in the Abundant Montana directory. Recomputes as _processor loads.
  MontanaOriginResult _montanaResult() {
    final p = _processor;
    return MontanaOrigin.detect(
      state: p?.state,
      establishmentName: p?.resolvedName,
      city: p?.city,
      establishmentNumber: result.detectedEstablishmentNumber,
      ocrText: result.scannedText,
    );
  }

  /// Market-concentration summary (informational only — no count, score or
  /// status reads it). Label species; parent from the brand resolution, then
  /// the plant's parent, then the bundled brand/EST tables.
  MarketConcentrationSummary? get _concentration {
    if (result.isSeafood) return null;
    return MarketConcentrationSummary.resolve(
      labelSpecies: result.categories[FATCategory.species]?.value,
      brandCompany:
          BrandResolver.instance.resolve(result.scannedText)?.primaryResponsibleCompany,
      estParentName: _ownership?.parentName,
      scannedText: result.scannedText,
      establishmentNumber:
          _sharedPlants.isEmpty ? result.detectedEstablishmentNumber : null,
    );
  }

  final GlobalKey _ownershipKey = GlobalKey();

  void _scrollToOwnership() {
    final ctx = _ownershipKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(ctx,
          duration: const Duration(milliseconds: 400), alignment: 0.0);
    }
  }

  Widget _processorSection() {
    final est = result.detectedEstablishmentNumber!;
    final owner = _scanCardOwner(est);

    return Column(
      key: _ownershipKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Who Stands Behind the Label',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _fatGreen,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Plant name leads the card: website name → bundled FSIS
              // directory name → DBA → neutral "Plant name not on file".
              if (_sharedPlants.isNotEmpty) ...[
                SharedNumberPlantsCard(plants: _sharedPlants),
                const SizedBox(height: 10),
              ] else if (_processor != null) ...[
                Text(_processor!.displayName,
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: _processor!.resolvedName == null
                            ? Colors.grey
                            : Colors.black)),
                if (_processor!.fullAddress.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(_processor!.fullAddress,
                      style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87)),
                ],
                const SizedBox(height: 8),
              ],
              // EST pill
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _disclosureGreen,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('USDA EST. ${_processor?.displayEstNumber ?? est}',
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
              ),
              if (owner != null) ...[
                const SizedBox(height: 12),
                _ownerBlock(owner),
              ] else if (_sharedPlants.isEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  'No corporate-owner record matched this establishment number. The processing facility is federally inspected under this EST number.',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ],
              // Honest "not found" — the number is on the label but no such
              // establishment exists in the FSIS directory (e.g. an OCR
              // misread of the inspection legend). Don't leave it blank.
              if (_processor == null &&
                  _sharedPlants.isEmpty &&
                  !_processorLoading) ...[
                const SizedBox(height: 10),
                Text(
                  'EST $est isn’t in the current USDA directory — the '
                  'number may have been misread. Re-scan the inspection legend '
                  '(“USDA / P. …” or “EST. …”) for a cleaner read.',
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.black54),
                ),
              ],
              if (_ownership != null) ...[
                const SizedBox(height: 12),
                CorporateStructureCard(disclosure: _ownership!),
              ],
              if (_sharedPlants.isEmpty) ...[
                _enforcementBlock(),
                _regulatorStatusRows(),
              ] else
                _sharedEpaRow(),
              // Ground-beef blending-operator context (roadmap Phase 3): only
              // for ground beef, and only when this establishment is documented
              // as a Big Four or named independent/QSR blending operator.
              ..._blendingOperatorNote(est),
              const SizedBox(height: 12),
              _plantRecordsLink(est),
            ],
          ),
        ),
      ],
    );
  }

  /// Ground-beef blending-operator context card — states documented industry
  /// operating pattern about the MATCHED PLANT, never a claim about the
  /// specific package in hand. Mirrors iOS groundBeefBlendingCard.
  List<Widget> _blendingOperatorNote(String est) {
    if (!GroundBeefContextCard.isGroundBeef(result, result.scannedText)) {
      return const [];
    }
    final blend = GroundBeefBlendingRegistry.lookup(
      establishmentNumber: est,
      establishmentName: _processor?.resolvedName,
      dba: _processor?.dba,
    );
    if (blend == null) return const [];
    return [
      const SizedBox(height: 10),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: _fatGreenLight,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Icon(Icons.call_split, size: 16, color: Color(0xFF1F2A44)),
              const SizedBox(width: 6),
              Expanded(
                child: Text('Documented blending operator: ${blend.operatorLabel}',
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1F2A44))),
              ),
            ]),
            const SizedBox(height: 4),
            Text(blend.note,
                style: const TextStyle(
                    fontSize: 13.5, color: Colors.black, height: 1.4)),
            if (blend.importPosture != null) ...[
              const SizedBox(height: 8),
              const Row(children: [
                Icon(Icons.inventory_2_outlined,
                    size: 15, color: Color(0xFF1F2A44)),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                      "This company's import record, from public port manifests",
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1F2A44))),
                ),
              ]),
              const SizedBox(height: 4),
              Text(blend.importPosture!,
                  style: const TextStyle(
                      fontSize: 13.5, color: Colors.black, height: 1.4)),
            ],
            const SizedBox(height: 4),
            Text(GroundBeefBlendingRegistry.sourceLine,
                style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.black54)),
          ],
        ),
      ),
    ];
  }

  /// FSIS public enforcement record (recalls, humane-handling, Salmonella
  /// category, residues) fetched from the FAT backend. Food-safety public
  /// record — kept distinct from the OSHA worker-safety axis.
  Widget _enforcementBlock() {
    if (_processorLoading) {
      return const Padding(
        padding: EdgeInsets.only(top: 12),
        child: Row(children: [
          SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: FATTheme.scanGreen)),
          SizedBox(width: 8),
          Text('Checking USDA inspection record…',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        ]),
      );
    }
    final p = _processor;
    if (p == null) return const SizedBox.shrink();
    final plant = p.endpointPlant;
    if (plant != null) {
      // The digits-keyed website record couldn't be confirmed as this plant,
      // so show this plant's FSIS counts from fat/v1/establishments.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 14),
          const Divider(height: 1, color: Colors.black26),
          const SizedBox(height: 10),
          const Text('USDA Inspection Record',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
          EstablishmentRecordRows(plant: plant),
        ],
      );
    }

    final asOf = p.generatedDate != null ? ' (as of ${p.generatedDate})' : '';
    final rows = <Widget>[];

    Widget line(IconData icon, Color color, String label, String detail) =>
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(icon, size: 16, color: color)),
            const SizedBox(width: 8),
            Expanded(
              child: RichText(
                text: TextSpan(
                  style: const TextStyle(fontSize: 13.5, color: Colors.black),
                  children: [
                    TextSpan(
                        text: '$label  ',
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    TextSpan(text: detail),
                  ],
                ),
              ),
            ),
          ]),
        );

    if (p.hasRecalls) {
      rows.add(line(Icons.warning_amber_rounded, const Color(0xFFC0392B),
          'Recalls', '${p.recallCount} on record'));
    }
    final hh = p.humaneHandling;
    if (hh.isNotEmpty) {
      final top = hh.first;
      final detail = top.taskName.isNotEmpty
          ? '${hh.length} noncompliance record(s) — e.g. ${top.taskName}${top.regs.isNotEmpty ? ' (9 CFR ${top.regs})' : ''}'
          : '${hh.length} noncompliance record(s)';
      rows.add(line(Icons.pets, const Color(0xFFEF8A2B), 'Humane handling',
          detail));
    }
    if (p.salmonellaCategory != null) {
      rows.add(line(Icons.science_outlined, const Color(0xFFEF8A2B),
          'Salmonella category', p.salmonellaCategory!));
    }
    if (p.hasResidues) {
      rows.add(line(Icons.biotech_outlined, const Color(0xFFC0392B),
          'Chemical residue', '${p.residueCount} violation(s) on record'));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 14),
        const Divider(height: 1, color: Colors.black26),
        const SizedBox(height: 10),
        const Text('USDA Inspection Record',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
        if (rows.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Padding(
                  padding: EdgeInsets.only(top: 1),
                  child: Icon(Icons.verified_outlined,
                      size: 16, color: FATTheme.scanGreen)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Clean record — no recalls, humane-handling actions, or residue violations on file$asOf.',
                  style: const TextStyle(fontSize: 13.5),
                ),
              ),
            ]),
          )
        else ...[
          ...rows,
          if (asOf.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('USDA inspection data$asOf.',
                  style: TextStyle(
                      fontSize: 11.5, color: Colors.black.withValues(alpha: 0.55))),
            ),
        ],
      ],
    );
  }

  /// Always-visible EPA (ECHO) + OSHA status for the plant. Separate regulatory
  /// axes from FSIS food-safety enforcement — each is stated explicitly so a
  /// clean plant reads "no violations on file" rather than an ambiguous blank
  /// (mirrors iOS ResultsView.regulatorStatusRows).
  Widget _regulatorStatusRows() {
    Widget row(IconData icon, Color color, String text) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(icon, size: 16, color: color)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(text,
                  style: const TextStyle(
                      fontSize: 13.5, fontWeight: FontWeight.w600)),
            ),
          ]),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _epa == EpaOutcome.violation
            ? row(Icons.warning_amber_rounded, const Color(0xFFEA580C),
                'EPA (ECHO) environmental violations in the last 3 years (12 quarters)')
            : row(Icons.verified_user_outlined, FATTheme.scanGreen,
                'No EPA (ECHO) environmental violations in the last 3 years (12 quarters)'),
        // OSHA data is the plant's full matched DOL enforcement history (not a
        // fixed rolling window) — say "full record on file," not "last N years."
        _oshaViolation
            ? row(Icons.warning_amber_rounded, const Color(0xFFEA580C),
                'OSHA worker-safety violations on record')
            : row(Icons.verified_user_outlined, FATTheme.scanGreen,
                'No OSHA worker-safety violations in the full record on file'),
        // Ractopamine / beta-agonists — POSITIVE disclosure only, and PORK ONLY:
        // the question is only relevant where the drug is actually used in the
        // supply chain, so the line is noise on chicken, turkey, lamb, and beef
        // labels (user directive 2026-08-15; mirrors iOS). Verified "never fed"
        // line when the plant is on the USDA AMS listing; otherwise state that
        // FSIS requires no label disclosure — NOT that the plant uses it (no
        // federal registry of users exists). Product-line scope, not company-wide.
        if (result.categories[FATCategory.species]?.value == 'Pork') ...[
          if (_betaAgonists != null)
            row(Icons.verified_outlined, FATTheme.scanGreen,
                'USDA Verified — Never Fed Beta Agonists (ractopamine): a verified product line at this establishment'
                '${_betaAgonists!.markets.isEmpty ? '' : ' · verified for ${_betaAgonists!.markets.join(' & ')}'}')
          else
            row(Icons.info_outline, const Color(0xFF6B7280),
                'Ractopamine (beta-agonists): no USDA “never fed” verification on file — USDA requires no label disclosure of use either way'),
        ],
      ],
    );
  }

  /// Corporate-owner block for the scan card. Keyed by the RESOLVED plant's
  /// own number tokens (full EST number from fat/v1/establishments); a shared
  /// number the label didn't resolve shows no single plant's owner. Offline
  /// (no resolution) → the detected number as before.
  PorkOwnerResult? _scanCardOwner(String est) {
    if (_sharedPlants.isNotEmpty) return null;
    final p = _processor;
    final full = p?.endpointPlant?.establishmentNumber ?? p?.fullEstNumber;
    if (full != null) {
      return PorkOwnerDatabase.detectOwnerForPlantTokens(
          full.split(RegExp(r'[+,/ ]')));
    }
    return PorkOwnerDatabase.detectOwnerAnySpeciesForEstablishment(est);
  }

  /// EPA line under the shared-number card: neutral when one of the candidate
  /// plants has violations on file, otherwise the normal clean line.
  Widget _sharedEpaRow() {
    final onFile = _epa == EpaOutcome.sharedOnFile;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(onFile ? Icons.info : Icons.verified_user_outlined,
                size: 16,
                color: onFile ? const Color(0xFF2C3E50) : FATTheme.scanGreen)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
              onFile
                  ? EpaService.sharedOnFileText
                  : 'No EPA (ECHO) environmental violations in the last 3 years (12 quarters)',
              style:
                  const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }

  Widget _ownerBlock(PorkOwnerResult r) {
    final o = r.owner;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _fatGreenLight,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Corporate Owner',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Colors.black.withValues(alpha: 0.6))),
          const SizedBox(height: 4),
          Text('${o.flag} ${o.name}',
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
          const SizedBox(height: 2),
          // Share is stated in the Market concentration block at the top when
          // that block names this owner — don't repeat it here.
          Text(
              _concentration?.ownerId == o.id
                  ? o.country
                  : '${o.country} · ${o.marketSharePct.toStringAsFixed(0)}% market share'
                      '${o.isTop3 ? ' · Top 3' : ''}',
              style:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text(o.note, style: const TextStyle(fontSize: 13)),
        ],
      ),
    );
  }

  // ── A10. "What We Checked" categories ──────────────────────────────────
  Widget _categorySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('What We Checked',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
        const SizedBox(height: 14),
        ..._withSpacing(14, FATCategory.values.map(_categoryCard).toList()),
      ],
    );
  }

  Widget _categoryCard(FATCategory category) {
    final value = result.categories[category];
    final status = value?.status ?? DisclosureStatus.missing;
    final display = result.disclosureStatusFor(category);
    // Accent bar takes the color of the category's displayed status.
    final accentColor = _statusColor(display);
    final evidence = value?.evidenceTypeFor(category);

    String statusText;
    switch (status) {
      case DisclosureStatus.known:
      case DisclosureStatus.partial:
        statusText = value?.value ?? display.label;
        break;
      case DisclosureStatus.missing:
        // Nothing found: "Not visible in submitted image" unless the shopper
        // said the photos show the whole label.
        statusText = DisclosureStatusResolver.absentLine(display);
        break;
      case DisclosureStatus.notRequired:
        // A structural explanation (e.g. "intermediaries are not used in
        // poultry") beats the generic line when one was provided.
        statusText = value?.value ?? DisclosureWording.notApplicableLine;
        break;
    }

    final isFsisDisclosed =
        category == FATCategory.usdaFsisRequiredLanguage &&
            status == DisclosureStatus.known;
    final subtitleColor = isFsisDisclosed ? _disclosureGreen : Colors.black;

    return Container(
      decoration: BoxDecoration(
        color: _fatGreen,
        borderRadius: BorderRadius.circular(16),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Container(
                width: 4,
                decoration: BoxDecoration(
                  color: accentColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(category.displayName,
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_statusIcon(display),
                              size: 13, color: _statusColor(display)),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(display.label,
                                style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.bold,
                                    color: _statusColor(display))),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(statusText,
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: subtitleColor)),
                    if (evidence != null) ...[
                      const SizedBox(height: 6),
                      _evidenceBadge(evidence, value?.credibilityNote),
                    ] else if (value?.credibilityNote != null) ...[
                      // A clarifying note with no credibility badge (e.g. the
                      // undisclosed-origin caveat, or an FSIS poultry class
                      // name — a required naming standard, not a tier) still
                      // renders on its own.
                      const SizedBox(height: 6),
                      Text(value!.credibilityNote!,
                          style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.black54)),
                    ],
                    if (category == FATCategory.supplyChainIntermediary &&
                        value?.captivityStatus != null) ...[
                      const SizedBox(height: 2),
                      _captivityBadge(value!.captivityStatus!),
                    ],
                    // State permit records held by the plant's parent —
                    // a detail line only; Cat. 16 status/count unchanged.
                    if (category == FATCategory.supplyChainIntermediary &&
                        _swinePermits?.parentLine != null)
                      _detailLine(_swinePermits!.parentLine!),
                    if (category == FATCategory.species)
                      for (final line in _cellCultivatedLines) _detailLine(line),
                    if (category == FATCategory.qualityPalatability)
                      for (final line in _seasoningLines) _detailLine(line),
                    // Same resolved name as the processor card (website →
                    // bundled FSIS directory → DBA). Mirrors iOS.
                    if (category == FATCategory.processor &&
                        _processor?.resolvedName != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text('Identified: ${_processor!.resolvedName}',
                            style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.black)),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Secondary detail line inside a category row — same look as the seafood
  /// v1.1 detail lines (seafood_results_screen.dart).
  Widget _detailLine(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(Icons.subdirectory_arrow_right,
                size: 14, color: Colors.black54),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(text,
                style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.black)),
          ),
        ],
      ),
    );
  }

  /// The type of evidence behind a claim. One neutral color for all five
  /// types: they are kinds of evidence, not ranks.
  Widget _evidenceBadge(EvidenceType evidence, String? note) {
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
                child: Icon(_evidenceIcon(evidence),
                    size: 14, color: Colors.black),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(evidence.label,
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
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.black)),
        ],
      ],
    );
  }

  Widget _captivityBadge(CaptivityStatus captivity) {
    final color = _captivityColor(captivity);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_captivityIcon(captivity), size: 13, color: color),
          const SizedBox(width: 6),
          Text(captivity.displayName,
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }

  // ── A11. Actions ───────────────────────────────────────────────────────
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

  /// North Carolina hog-lagoon informational card (pork processed in NC).
  /// The bundled-map fallback applies only once the processor lookup has
  /// finished with neither a record nor shared candidates (offline).
  bool get _showsNcHogLagoonCard {
    final est = result.detectedEstablishmentNumber;
    final offline = !_processorLoading &&
        _processor == null &&
        _sharedPlants.isEmpty &&
        est != null &&
        est.isNotEmpty;
    return NcHogLagoonNotice.applies(result,
        processor: _processor,
        shared: _sharedPlants,
        offlineMark: offline
            ? EstablishmentsService.labelMark(est, result.scannedText)
            : null);
  }

  String _summaryText() {
    final lines = <String>[
      'Farm Animal Transparency (FAT) — Label Analysis',
      'Date: ${_formattedDate(result.scannedAt)}',
      '${result.disclosureTally.summaryLine} — ${DisclosureWording.ratingDisclaimer}',
      '',
    ];
    for (final cat in FATCategory.values) {
      final r = result.categories[cat] ?? FATCategoryResult.missing;
      var line = '${cat.displayName}: ${result.disclosureStatusFor(cat).label}';
      final evidence = r.evidenceTypeFor(cat);
      if (evidence != null) line += ' [${evidence.shortLabel}]';
      lines.add(line);
      if (cat == FATCategory.species) {
        for (final d in _cellCultivatedLines) {
          lines.add('  $d');
        }
      }
      if (cat == FATCategory.qualityPalatability) {
        for (final d in _seasoningLines) {
          lines.add('  $d');
        }
      }
    }
    if (result.detectedEstablishmentNumber != null) {
      lines.add('');
      lines.add('USDA EST. ${result.detectedEstablishmentNumber}');
      final pd = _processor;
      if (_sharedPlants.isNotEmpty) {
        lines.add(EstablishmentsService.sharedHeadline(_sharedPlants.length));
        for (final p in _sharedPlants) {
          lines.add('- ${p.name} · ${p.establishmentNumber} · ${p.cityState}');
        }
        if (_epa == EpaOutcome.sharedOnFile) {
          lines.add(EpaService.sharedOnFileText);
        }
      } else if (pd != null) {
        lines.add('Name: ${pd.displayName}');
        if (pd.fullAddress.isNotEmpty) lines.add('Address: ${pd.fullAddress}');
      }
    }
    if (result.estMissing) {
      lines.add('');
      lines.add(result.wholeLabelPhotographed
          ? 'NO EST NUMBER FOUND in photos marked as showing the whole label — USDA requires an establishment number on all federally inspected meat products (9 CFR 317.2).'
          : 'Establishment number: ${DisclosureWording.notVisible}. It may be on a part of the package that was not photographed.');
    }
    if (_showsNcHogLagoonCard) {
      lines.add('');
      lines.add(NcHogLagoonNotice.shareParagraph);
    }
    lines.add('');
    lines.add('TYPES OF EVIDENCE (not a ranking):');
    for (final type in EvidenceType.values) {
      lines.add('• ${type.label}: ${type.explanation}');
    }
    // Diagnostic tail: exactly what the OCR read. Lets a shared evaluation
    // answer "why didn't it read the brand?" — a missed logo shows as absent
    // text; a crosswalk gap shows the brand present but unmatched.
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
    // Send the scanned photo(s) AND the complete written evaluation (not just a
    // one-line summary) alongside the disclosure-card image.
    final shared = await shareDisclosureCard(
      context,
      result,
      shareText: _summaryText(),
      extraImagePaths: _panelPaths,
    );
    if (shared) return;

    // Fallback: the original text / mailto share when image rendering fails.
    final subject = Uri.encodeComponent(
        'FAT Label Analysis — ${result.disclosureTally.headline}');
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
    // Attach the color disclosure card + scanned photo(s) so the question
    // reaches FAT with the full color evaluation — not a plain-text mailto,
    // which can't carry attachments on Android either.
    final questionText =
        'I have a question about this FAT App evaluation:\n\n'
        '[Please describe your question here]\n\n'
        'Please email FAT at dirkadams@farmanimaltransparency.com\n\n'
        '---\n${_summaryText()}';
    final shared = await shareDisclosureCard(
      context,
      result,
      shareText: questionText,
      extraImagePaths: _panelPaths,
    );
    if (shared) return;

    // Fallback: plain-text mailto when image rendering fails.
    final subject = Uri.encodeComponent('FAT App — Question about a label');
    final body = Uri.encodeComponent('\n\n---\n${_summaryText()}');
    final uri = Uri.parse(
        'mailto:dirkadams@farmanimaltransparency.com?subject=$subject&body=$body');
    final launched = await _launch(uri);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                'Email: dirkadams@farmanimaltransparency.com')),
      );
    }
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null) await _launch(uri);
  }

  Future<bool> _launch(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
