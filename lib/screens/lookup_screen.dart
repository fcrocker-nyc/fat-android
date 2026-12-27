import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'dart:convert';
import '../theme/fat_theme.dart';
import '../data/brand_resolver.dart';
import '../data/meat_brand_database.dart';
import '../data/seafood_brand_database.dart';
import '../data/pork_owner_database.dart';
import '../data/montana_origin.dart';
import '../data/seafood_enforcement_database.dart';
import '../interpreter/fish_name_lookup.dart';
import '../interpreter/seafood_detail_lines.dart';
import '../cuts/cut_screens.dart';
import '../models/lookup_record.dart';
import '../services/scan_store.dart';
import '../services/processor_service.dart';
import '../services/establishments_service.dart';
import '../widgets/establishment_cards.dart';
import '../services/fsis_plant_names.dart';

/// A lookup request handed from the Home "Quick Lookup" card to the Lookup tab.
class LookupRequest {
  final int tab; // 0=EST, 1=Meat Brand, 2=Seafood Brand
  final String query;
  const LookupRequest(this.tab, this.query);
}

class LookupScreen extends StatefulWidget {
  /// Optional cross-tab request from the Home screen. When set, the Lookup tab
  /// adopts the tab + query, runs the search, then calls [onConsumed].
  final LookupRequest? pending;
  final VoidCallback? onConsumed;
  const LookupScreen({super.key, this.pending, this.onConsumed});

  @override
  State<LookupScreen> createState() => _LookupScreenState();
}

class _LookupScreenState extends State<LookupScreen> {
  int _selectedTab = 0; // 0=EST, 1=Meat Brand, 2=Seafood Brand, 3=Seafood FDA, 4=Cut
  final _estController = TextEditingController();
  final _meatController = TextEditingController();
  final _seafoodController = TextEditingController();

  bool _isLoading = false;

  // EST
  Map<String, dynamic>? _processorData;
  Map<String, dynamic>? _workerSafety; // OSHA worker-safety (fat/v1/osha)
  PorkOwnerResult? _porkOwner;
  /// fat/v1/establishments result — every plant behind the number (or name).
  /// Null when the endpoint was unreachable (falls back to _processorData).
  EstablishmentsResponse? _estResponse;
  bool _estSearched = false;
  bool _lookupFailed = false;

  // Brand searches
  List<MeatBrandResult>? _meatResults;
  List<SeafoodBrandResult>? _seafoodResults;

  // Seafood tab: 0 = Brand search, 1 = Fish-name search (loose / service-case
  // fish). Mirrors iOS LookupView.SeafoodSearchKind.
  static const _seafoodKinds = ['Brand', 'Fish name'];
  int _seafoodKind = 0;
  final _fishController = TextEditingController();
  FishNameResult? _fishResult;

  /// Seafood tab explainer paragraph for the fish-name search (iOS parity).
  static const fishNameExplainer =
      "No brand? For loose or service-case fish, switch to Fish name and type a market name (e.g. grouper) to see whether NOAA's Seafood Import Monitoring Program covers it, any marine-mammal bycatch import bans, and what the counter must tell you.";

  // Seafood FDA enforcement
  final _enforcementController = TextEditingController();
  final _cutController = TextEditingController();
  int _cutSearchTrigger = 0;
  List<SeafoodEnforcementEntity>? _enforcementResults;

  /// Full mode names (match History's LookupCategory.shortName).
  static const _tabs = ['EST', 'Meat Brand', 'Seafood Brand', 'Seafood FDA', 'Cut'];

  /// Short labels for the segmented control so it fits a phone-width screen
  /// without truncation. Mirrors iOS LookupMode.pickerLabel.
  static const _tabLabels = ['EST', 'Meat', 'Seafood', 'FDA', 'Cut'];

  static const _tabIcons = [
    Icons.tag,
    Icons.apartment,
    Icons.set_meal,
    Icons.report,
    Icons.restaurant,
  ];

  /// One-line descriptions for the "Five ways to look up" card.
  /// Mirrors iOS LookupMode.overviewBlurb.
  static const _tabBlurbs = [
    'Find the USDA-inspected processing plant behind a meat or poultry label by its EST number or processing plant name.',
    'Search a meat brand or company to see who owns it, with processing plant locations and related brands for major companies.',
    'Enter a seafood brand name. The result shows who owns the brand, any sustainability seals it carries (MSC, ASC, BAP), and where its fish come from. No brand? Enter a loose fish\'s name instead.',
    'Search public FDA seafood enforcement (warning letters, import alerts, import refusals) by firm, country, product, or alert number.',
    'Type a cut of beef, pork or chicken (ribeye, pork butt, thighs) to see where on the animal it comes from and its other names.',
  ];

  /// "Five ways to look up" card: expanded by default, user can collapse it.
  bool _overviewExpanded = true;

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _lookupEst() async {
    final est = _estController.text.trim().replaceAll(
        RegExp(r'^est\.?\s*', caseSensitive: false), '');
    if (est.isEmpty) return;
    setState(() {
      _isLoading = true;
      _processorData = null;
      _workerSafety = null;
      _porkOwner = null;
      _estResponse = null;
      _estSearched = true;
      _lookupFailed = false;
    });
    // Collision-safe endpoint first: returns every plant behind a shared
    // number, or a plant-name search. Offline / error → old per-digits path.
    final resp = await EstablishmentsService.lookup(est);
    if (resp != null) {
      final single = resp.mode == 'number' && resp.count == 1;
      Map<String, dynamic>? osha;
      if (single) {
        try {
          final oshaResp = await http
              .get(Uri.parse(
                  'https://farmanimaltransparency.com/wp-json/fat/v1/osha/${resp.establishments.first.digits}'))
              .timeout(const Duration(seconds: 10));
          if (oshaResp.statusCode == 200) {
            final od = jsonDecode(oshaResp.body);
            if (od is Map && od['found'] == true) {
              osha = Map<String, dynamic>.from(od);
            }
          }
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() {
        _estResponse = resp;
        _workerSafety = osha;
        _porkOwner = single
            ? PorkOwnerDatabase.detectOwnerAnySpeciesForEstablishment(
                resp.establishments.first.digits)
            : null;
        _isLoading = false;
      });
      _recordEstResponse(est, resp);
      return;
    }
    try {
      // Same per-establishment FSIS JSON the Results screen (and iOS
      // LookupView) reads. The old fat-fsis-data.php endpoint now 404s.
      // Blank website names/city/state are filled from the bundled FSIS
      // directory during parse.
      final rec = await ProcessorService.fetch(est);
      if (rec != null) {
        _processorData = <String, dynamic>{
          'establishmentName': rec.resolvedName,
          'fullAddress': rec.fullAddress,
          'city': rec.city,
          'state': rec.state,
          'dba': rec.dba,
        };
      } else {
        _lookupFailed = true;
      }
      // OSHA worker-safety (separate REST endpoint, keyed by the same EST digits)
      try {
        final oshaResp = await http
            .get(Uri.parse(
                'https://farmanimaltransparency.com/wp-json/fat/v1/osha/$est'))
            .timeout(const Duration(seconds: 10));
        if (oshaResp.statusCode == 200) {
          final od = jsonDecode(oshaResp.body);
          if (od is Map && od['found'] == true) {
            _workerSafety = Map<String, dynamic>.from(od);
          }
        }
      } catch (_) {}
    } catch (_) {
      _lookupFailed = true;
    } finally {
      _porkOwner =
          PorkOwnerDatabase.detectOwnerAnySpeciesForEstablishment(est);
      if (mounted) setState(() => _isLoading = false);
      _recordEstLookup(est);
    }
  }

  void _recordEstResponse(String query, EstablishmentsResponse resp) {
    final plants = resp.establishments;
    String title;
    String? subtitle;
    if (plants.length == 1) {
      final p = plants.first;
      title = p.name.isEmpty ? FsisPlantNames.notOnFileText : p.name;
      subtitle = p.fullAddress.isEmpty
          ? 'EST. ${p.establishmentNumber}'
          : 'EST. ${p.establishmentNumber} · ${p.fullAddress}';
    } else if (plants.isEmpty) {
      title = 'No establishment found';
    } else {
      title = '${plants.length} USDA-inspected processing plants';
      subtitle = plants
          .map((p) => '${p.establishmentNumber} ${p.cityState}')
          .join(' · ');
    }
    ScanStore.instance.saveLookup(LookupRecord(
      id: '${DateTime.now().microsecondsSinceEpoch}-est',
      date: DateTime.now(),
      category: LookupCategory.establishment,
      query: query,
      resultTitle: title,
      resultSubtitle: subtitle,
      matchCount: plants.length,
      flagged: plants.any((p) => p.hasRecords) || _workerSafety != null,
    ));
  }

  /// All plants the endpoint returned, as cards; the shared-number note first.
  List<Widget> _estResponseWidgets(EstablishmentsResponse resp) {
    return [
      if (resp.note != null) ...[
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.info, size: 18, color: FATTheme.navy),
          const SizedBox(width: 8),
          Expanded(
            child: Text(resp.note!,
                style: const TextStyle(
                    fontSize: 14.5, fontWeight: FontWeight.w600)),
          ),
        ]),
        const SizedBox(height: 14),
      ],
      if (resp.establishments.isEmpty)
        _notFoundCard('No USDA establishment matched \u201C${resp.query}\u201D.',
            'Check the number on the USDA mark of inspection (e.g. EST. 245C or P-39928), or try part of the processing plant name.'),
      for (final p in resp.establishments) ...[
        EstablishmentPlantCard(plant: p),
        ...[
          MontanaOriginCard.maybeFrom(MontanaOrigin.detect(
            state: p.state ?? '',
            establishmentName: p.name,
            city: p.city,
            establishmentNumber: p.digits,
            ocrText: '',
          )),
        ].whereType<Widget>().expand((w) => [const SizedBox(height: 14), w]),
        const SizedBox(height: 14),
      ],
    ];
  }

  void _recordEstLookup(String est) {
    final pd = _processorData;
    String? subtitle;
    if (pd != null) {
      final addr = pd['fullAddress'] as String? ?? '';
      subtitle = addr.isEmpty ? 'EST. $est' : 'EST. $est · $addr';
    }
    ScanStore.instance.saveLookup(LookupRecord(
      id: '${DateTime.now().microsecondsSinceEpoch}-est',
      date: DateTime.now(),
      category: LookupCategory.establishment,
      query: est,
      resultTitle: pd == null
          ? 'No establishment found'
          : (pd['establishmentName'] as String? ?? FsisPlantNames.notOnFileText),
      resultSubtitle: subtitle,
      matchCount: pd != null ? 1 : 0,
      flagged: _workerSafety != null,
    ));
  }

  void _searchMeat() {
    FocusScope.of(context).unfocus();
    final query = _meatController.text.trim();
    final results = [...MeatBrandDatabase.search(_meatController.text)];
    // Unify with the scanner: also search the shared brand crosswalk.
    final have = results.map((r) => r.brandName.toLowerCase()).toSet();
    results.addAll(BrandResolver.instance
        .searchBrands(query)
        .where((cw) => !have.contains((cw['brand'] as String).toLowerCase()))
        .map(MeatBrandResult.fromCrosswalk));
    setState(() => _meatResults = results);
    final top = results.isNotEmpty ? results.first : null;
    ScanStore.instance.saveLookup(LookupRecord(
      id: '${DateTime.now().microsecondsSinceEpoch}-meat',
      date: DateTime.now(),
      category: LookupCategory.meatBrand,
      query: query,
      resultTitle: top?.brandName ?? 'No brand found',
      resultSubtitle: top?.corporateParent,
      matchCount: results.length,
      flagged: results.any((b) => b.isForeignOwned || b.regulatoryNotes != null),
    ));
  }

  void _searchSeafood() {
    FocusScope.of(context).unfocus();
    final query = _seafoodController.text.trim();
    final results = [...SeafoodBrandDatabase.search(_seafoodController.text)];
    // Unify with the scanner (see _searchMeat).
    final have = results.map((r) => r.brandName.toLowerCase()).toSet();
    results.addAll(BrandResolver.instance
        .searchBrands(query)
        .where((cw) => !have.contains((cw['brand'] as String).toLowerCase()))
        .map(SeafoodBrandResult.fromCrosswalk));
    setState(() => _seafoodResults = results);
    final top = results.isNotEmpty ? results.first : null;
    ScanStore.instance.saveLookup(LookupRecord(
      id: '${DateTime.now().microsecondsSinceEpoch}-seafood',
      date: DateTime.now(),
      category: LookupCategory.seafoodBrand,
      query: query,
      resultTitle: top?.brandName ?? 'No brand found',
      resultSubtitle: top?.corporateParent,
      matchCount: results.length,
      flagged: results.any((b) => b.isForeignOwned || b.regulatoryNotes != null),
    ));
  }

  void _searchFishName() {
    FocusScope.of(context).unfocus();
    final r = FishNameLookup.resolve(_fishController.text);
    if (r.query.isEmpty) return;
    setState(() => _fishResult = r);
    ScanStore.instance.saveLookup(LookupRecord(
      id: '${DateTime.now().microsecondsSinceEpoch}-fish',
      date: DateTime.now(),
      category: LookupCategory.seafoodBrand,
      query: r.query,
      resultTitle: r.historyTitle,
      resultSubtitle: FishNameLookup.historySubtitle,
      matchCount: r.recognized ? 1 : 0,
      flagged: r.hasBycatch || r.hasMisbrandingNote,
    ));
  }

  void _searchEnforcement() {
    FocusScope.of(context).unfocus();
    final query = _enforcementController.text.trim();
    final results = SeafoodEnforcementDatabase.search(_enforcementController.text);
    setState(() => _enforcementResults = results);
    final top = results.isNotEmpty ? results.first : null;
    ScanStore.instance.saveLookup(LookupRecord(
      id: '${DateTime.now().microsecondsSinceEpoch}-fda',
      date: DateTime.now(),
      category: LookupCategory.seafoodFDA,
      query: query,
      resultTitle: top?.entity ?? 'No match in the public record',
      resultSubtitle: top == null
          ? null
          : (top.country.isEmpty ? 'United States (domestic)' : top.country),
      matchCount: results.length,
      flagged: results.any((e) => e.hasImportAlert),
    ));
  }

  @override
  void initState() {
    super.initState();
    if (widget.pending != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _consumePending());
    }
  }

  @override
  void didUpdateWidget(LookupScreen old) {
    super.didUpdateWidget(old);
    if (widget.pending != null && !identical(widget.pending, old.pending)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _consumePending());
    }
  }

  /// Adopt a Home "Quick Lookup" request: switch tab, fill the field, run it.
  void _consumePending() {
    final req = widget.pending;
    if (req == null || !mounted) return;
    final q = req.query.trim();
    setState(() => _selectedTab = req.tab);
    switch (req.tab) {
      case 1:
        _meatController.text = q;
        if (q.isNotEmpty) _searchMeat();
        break;
      case 2:
        _seafoodKind = 0;
        _seafoodController.text = q;
        if (q.isNotEmpty) _searchSeafood();
        break;
      case 4:
        _cutController.text = q;
        if (q.isNotEmpty) _cutSearchTrigger++;
        break;
      default:
        _estController.text = q;
        if (q.isNotEmpty) _lookupEst();
    }
    widget.onConsumed?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      // Keeps the page from scrolling under the status bar.
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _hero()),
            SliverToBoxAdapter(child: _topRule()),
            SliverToBoxAdapter(child: _segmentedControl()),
            SliverToBoxAdapter(child: _lookupOverviewCard()),
            SliverToBoxAdapter(child: _tabContent()),
            const SliverToBoxAdapter(child: SizedBox(height: 40)),
          ],
        ),
      ),
    );
  }

  // ── Hero ──────────────────────────────────────────────────────────────
  Widget _hero() {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(FATTheme.cornerRadius),
          child: SizedBox(
            height: 140,
            width: double.infinity,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                    child:
                        Image.asset('assets/images/hero.jpg', fit: BoxFit.cover)),
                const Text('LOOKUP',
                    style: TextStyle(
                        fontFamily: FATTheme.headingFont, fontSize: 36,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        shadows: [Shadow(blurRadius: 3, color: Colors.black54)])),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _topRule() => Container(
      height: 2,
      margin: const EdgeInsets.fromLTRB(16, 18, 16, 0),
      color: FATTheme.accentLine);

  Widget _segmentedControl() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          color: FATTheme.cardFill,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Row(
          children: List.generate(_tabs.length, (i) {
            final selected = i == _selectedTab;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _selectedTab = i),
                child: Container(
                  margin: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: selected ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(7),
                    boxShadow: selected
                        ? [
                            BoxShadow(
                                color: Colors.black.withValues(alpha: 0.12),
                                blurRadius: 3)
                          ]
                        : null,
                  ),
                  child: Center(
                    child: Text(_tabLabels[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: selected ? Colors.black : Colors.black54)),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  /// Compact card under the picker explaining all five modes. The current
  /// mode is highlighted; tapping a row switches to that mode.
  Widget _lookupOverviewCard() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Container(
        key: const Key('lookupOverviewCard'),
        padding: const EdgeInsets.all(12),
        decoration: FATTheme.card,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              key: const Key('lookupOverviewToggle'),
              onTap: () =>
                  setState(() => _overviewExpanded = !_overviewExpanded),
              child: Row(
                children: [
                  const Expanded(
                    child: Text('Five ways to look up',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w700)),
                  ),
                  Icon(
                      _overviewExpanded
                          ? Icons.keyboard_arrow_up
                          : Icons.keyboard_arrow_down,
                      size: 20,
                      color: Colors.black54),
                ],
              ),
            ),
            if (_overviewExpanded)
              for (int i = 0; i < _tabs.length; i++) ...[
                const SizedBox(height: 4),
                _lookupOverviewRow(i),
              ],
          ],
        ),
      ),
    );
  }

  Widget _lookupOverviewRow(int i) {
    final selected = i == _selectedTab;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        key: Key('lookupOverviewRow_$i'),
        borderRadius: BorderRadius.circular(10),
        onTap: () => setState(() => _selectedTab = i),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
                color: selected ? FATTheme.actionBlue : Colors.transparent,
                width: 1.5),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 22,
                child: Icon(_tabIcons[i],
                    size: 17,
                    color: selected ? FATTheme.actionBlue : Colors.black54),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text.rich(
                  TextSpan(children: [
                    TextSpan(
                        text: _tabs[i],
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, color: Colors.black)),
                    TextSpan(
                        text: '  ${_tabBlurbs[i]}',
                        style: TextStyle(
                            color: Colors.black.withValues(alpha: 0.8))),
                  ]),
                  style: const TextStyle(fontSize: 13, height: 1.25),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tabContent() {
    switch (_selectedTab) {
      case 1:
        return _meatTab();
      case 2:
        return _seafoodTab();
      case 3:
        return _seafoodFdaTab();
      case 4:
        return CutLookupTab(controller: _cutController, searchTrigger: _cutSearchTrigger);
      default:
        return _estTab();
    }
  }

  // ── EST tab ───────────────────────────────────────────────────────────
  Widget _estTab() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Enter USDA Establishment Number or Processing Plant Name',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          _searchField(_estController, 'e.g. 969, 245C, P-39928, or Godshall',
              keyboard: TextInputType.text, onSubmit: _lookupEst),
          const SizedBox(height: 14),
          _actionButton('Look Up', _isLoading ? null : _lookupEst),
          const SizedBox(height: 20),
          if (_estSearched && _estResponse != null)
            ..._estResponseWidgets(_estResponse!),
          if (_estSearched && _processorData != null)
            _processorCard(_processorData!),
          // Montana call-out — fires when this establishment is located in MT.
          if (_estSearched && _processorData != null)
            ...[
              MontanaOriginCard.maybeFrom(_montanaFromMap(_processorData!)),
            ].whereType<Widget>().expand((w) => [const SizedBox(height: 14), w]),
          if (_estSearched && _workerSafety != null && _oshaHasData(_workerSafety!)) ...[
            const SizedBox(height: 14),
            _oshaCard(_workerSafety!),
          ],
          if (_porkOwner != null) ...[
            const SizedBox(height: 14),
            _porkOwnerCard(_porkOwner!),
          ],
          if (_estSearched && _lookupFailed && _processorData == null)
            _estFailureCard(),
          if (!_estSearched) _estInfoSection(),
        ],
      ),
    );
  }

  // ── Meat tab ──────────────────────────────────────────────────────────
  Widget _meatTab() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Search Meat Brand or Company',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          _searchField(_meatController, 'e.g. Tyson, Smithfield, Perdue',
              onSubmit: _searchMeat),
          const SizedBox(height: 14),
          _actionButton('Search', _searchMeat),
          const SizedBox(height: 20),
          if (_meatResults != null) ...[
            if (_meatResults!.isEmpty)
              _notFoundCard('Brand Not Found',
                  'No results for "${_meatController.text}". Try searching by parent company, subsidiary brand, or processor name.')
            else
              for (final b in _meatResults!) ...[
                _meatBrandCard(b),
                const SizedBox(height: 14),
              ],
          ] else
            _meatInfoSection(),
        ],
      ),
    );
  }

  // ── Seafood tab ───────────────────────────────────────────────────────
  Widget _seafoodTab() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _seafoodKindToggle(),
          const SizedBox(height: 16),
          if (_seafoodKind == 1) _fishNameSearch() else _seafoodBrandSearch(),
        ],
      ),
    );
  }

  Widget _seafoodBrandSearch() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Search Seafood Brand',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        const SizedBox(height: 12),
        _searchField(_seafoodController, "e.g. Gorton's, SeaPak, StarKist",
            onSubmit: _searchSeafood),
        const SizedBox(height: 14),
        _actionButton('Search', _searchSeafood),
        const SizedBox(height: 20),
        if (_seafoodResults != null) ...[
          if (_seafoodResults!.isEmpty)
            _notFoundCard('Brand Not Found',
                'No results for "${_seafoodController.text}". This brand may not be in our database yet. Try searching by parent company name or a different spelling.')
          else
            for (final b in _seafoodResults!) ...[
              _seafoodBrandCard(b),
              const SizedBox(height: 14),
            ],
        ] else
          _seafoodInfoSection(),
      ],
    );
  }

  /// Brand | Fish name toggle inside the Seafood tab (same look as the
  /// top-level segmented control).
  Widget _seafoodKindToggle() {
    return Container(
      key: const Key('seafoodSearchKindToggle'),
      height: 40,
      decoration: BoxDecoration(
        color: FATTheme.cardFill,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        children: List.generate(_seafoodKinds.length, (i) {
          final selected = i == _seafoodKind;
          return Expanded(
            child: GestureDetector(
              key: Key('seafoodSearchKind_$i'),
              onTap: () => setState(() => _seafoodKind = i),
              child: Container(
                margin: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: selected ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(7),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                              color: Colors.black.withValues(alpha: 0.12),
                              blurRadius: 3)
                        ]
                      : null,
                ),
                child: Center(
                  child: Text(_seafoodKinds[i],
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: selected ? Colors.black : Colors.black54)),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  // ── Fish-name search (loose / service-case fish) ──────────────────────
  Widget _fishNameSearch() {
    final r = _fishResult;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(FishNameLookup.searchHeader,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        const SizedBox(height: 12),
        _searchField(_fishController, FishNameLookup.searchPlaceholder,
            onSubmit: _searchFishName, capitalize: false),
        const SizedBox(height: 14),
        _actionButton('Search', _searchFishName),
        const SizedBox(height: 20),
        if (r != null) _fishNameCard(r) else _seafoodInfoSection(),
      ],
    );
  }

  Widget _fishNameCard(FishNameResult r) {
    return _greenCard(
      Column(
        key: const Key('fishNameResultCard'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(r.recognized ? Icons.set_meal : Icons.search,
                color: r.recognized ? Colors.black : FATTheme.warning),
            const SizedBox(width: 8),
            Expanded(
              child: Text(r.title,
                  style: const TextStyle(
                      fontFamily: FATTheme.headingFont, fontSize: 22, fontWeight: FontWeight.w700)),
            ),
          ]),
          if (r.recognized) ...[
            const SizedBox(height: 4),
            Text(FishNameLookup.subtitle,
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.black.withValues(alpha: 0.65))),
          ],
          for (int i = 0; i < r.sections.length; i++) ...[
            if (i > 0) _cardDivider() else const SizedBox(height: 12),
            _label(r.sections[i].title),
            const SizedBox(height: 6),
            for (final line in r.sections[i].lines) _fishLineRow(line),
          ],
          if (r.recognized) ...[
            const SizedBox(height: 8),
            Text(FishNameLookup.footer,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    fontStyle: FontStyle.italic,
                    color: Colors.black.withValues(alpha: 0.6))),
          ],
        ],
      ),
    );
  }

  /// Same row + link pattern as the seafood results detail lines.
  Widget _fishLineRow(SeafoodDetailLine line) {
    final isFlag = line.kind == SeafoodDetailKind.flag;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(isFlag ? Icons.error : Icons.subdirectory_arrow_right,
                size: 14, color: isFlag ? FATTheme.warning : Colors.black54),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(line.text,
                    style: const TextStyle(
                        fontSize: 13.5, fontWeight: FontWeight.w600)),
                if (line.link != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: GestureDetector(
                      onTap: () => _openUrl(line.link!.url),
                      child: Text(line.link!.label,
                          style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: FATTheme.actionBlue)),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Seafood FDA enforcement tab ───────────────────────────────────────
  Widget _seafoodFdaTab() {
    final results = _enforcementResults;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Search FDA Seafood Enforcement',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          _searchField(_enforcementController,
              'Entity, country, product, or alert #',
              onSubmit: _searchEnforcement),
          const SizedBox(height: 14),
          _actionButton('Search', _searchEnforcement),
          const SizedBox(height: 20),
          if (results != null) ...[
            if (results.isEmpty)
              _notFoundCard('No Match in the Public Record',
                  'No FDA seafood enforcement entity matched "${_enforcementController.text}". This registry covers public 2023–2025 warning letters, import alerts, and refusals tracked by FAT. Absence here does not mean a firm is clean — the FDA public record is incomplete, especially for foreign firms.')
            else ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 12, left: 2),
                child: Text(
                    '${results.length} ${results.length == 1 ? 'entity' : 'entities'} in the public FDA record',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.black.withValues(alpha: 0.6))),
              ),
              for (final e in results) ...[
                _enforcementCard(e),
                const SizedBox(height: 14),
              ],
            ],
          ] else
            _seafoodFdaInfoSection(),
        ],
      ),
    );
  }

  Widget _enforcementCard(SeafoodEnforcementEntity e) {
    final stage = e.publicLifecycle ?? e.visibleStage;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(FATTheme.cornerRadius),
        border: Border.all(color: FATTheme.accentLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(e.entity,
              style:
                  const TextStyle(fontFamily: FATTheme.headingFont, fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.public,
                  size: 14, color: Colors.black.withValues(alpha: 0.7)),
              const SizedBox(width: 6),
              Text(e.country.isEmpty ? 'United States (domestic)' : e.country,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.bold)),
              if (e.hasImportAlert) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                      color: FATTheme.fatRed,
                      borderRadius: BorderRadius.circular(20)),
                  child: const Text('IMPORT ALERT',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Colors.white)),
                ),
              ],
            ],
          ),
          if (stage != null) ...[
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.arrow_circle_right,
                    size: 14, color: FATTheme.actionBlue),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(stage,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ],
          _cardDivider(),
          if (e.firstWarningDate != null)
            _enfRow('FDA warning letter',
                '${e.firstWarningDate}${e.warningYear != null ? ' (${e.warningYear})' : ''}'),
          if (e.warningIssue != null)
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 4),
              child: Text(e.warningIssue!,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.black.withValues(alpha: 0.6))),
            ),
          if (e.firstFollowupType != null && e.firstFollowupDate != null)
            _enfRow('First visible follow-up',
                '${e.firstFollowupType} — ${e.firstFollowupDate}'),
          if (e.latestActionType != null && e.latestActionDate != null)
            _enfRow('Latest public action',
                '${e.latestActionType} — ${e.latestActionDate}'),
          if (e.hasImportAlert) ...[
            _cardDivider(),
            if (e.importAlertNumber != null && e.importAlertDate != null)
              _enfRow('Import Alert',
                  '${e.importAlertNumber} — ${e.importAlertDate}'),
            if (e.importAlertProduct != null)
              _enfRow('Product focus', e.importAlertProduct!),
            if (e.hazardPrimary != null)
              _enfRow('Primary hazard', e.hazardPrimary!),
            if (e.laterRefusalDate != null)
              _enfRow('Later import refusal', e.laterRefusalDate!),
            if (e.lifecycleBucket != null)
              _enfRow('Lifecycle speed', e.lifecycleBucket!),
          ],
          if (e.noaaImportValueUSD != null)
            _enfRow('NOAA 2024 edible import value',
                _formatUsd(e.noaaImportValueUSD!)),
          const SizedBox(height: 8),
          Text(
              'Public FDA record only. Absence of further action is not equivalent to a clean record. This is entity-level enforcement, not a verdict on any specific consumer brand.',
              style: TextStyle(
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                  color: Colors.black.withValues(alpha: 0.55))),
          if (e.warningSourceURL != null) ...[
            const SizedBox(height: 10),
            _sourceLink('FDA warning letter', e.warningSourceURL!),
          ],
          if (e.hasImportAlert && e.alertSourceURL != null) ...[
            const SizedBox(height: 8),
            _sourceLink('FDA import alert', e.alertSourceURL!),
          ],
        ],
      ),
    );
  }

  Widget _enfRow(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.black.withValues(alpha: 0.6))),
            const SizedBox(height: 1),
            Text(value,
                style:
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          ],
        ),
      );

  Widget _sourceLink(String label, String url) => GestureDetector(
        onTap: () => _openUrl(url),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.public, size: 16, color: FATTheme.actionBlue),
          const SizedBox(width: 6),
          Text(label,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: FATTheme.actionBlue)),
        ]),
      );

  String _formatUsd(int v) {
    final s = v.toString();
    final b = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
      b.write(s[i]);
    }
    return '\$$b';
  }

  Widget _seafoodFdaInfoSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('About the Seafood FDA Lookup',
            style: TextStyle(fontFamily: FATTheme.headingFont, fontSize: 22, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        const Text(
            'Roughly 80% of the seafood Americans eat is imported, and the public enforcement record is organized by regulated firm — not by the brand on the package. This registry surfaces FDA-visible seafood enforcement entities from the 2023–2025 public record: warning letters, import alerts, and import refusals, with their lifecycle timing and NOAA trade context.',
            style: TextStyle(fontSize: 16, height: 1.3)),
        const SizedBox(height: 16),
        _iconInfoBox('What you can find:', const [
          (Icons.description, 'FDA warning letters and the issue cited'),
          (Icons.report, 'Import alerts and import refusals'),
          (Icons.schedule, 'Lifecycle timing: warning → alert → refusal'),
          (Icons.public, 'Country and NOAA edible-import value'),
          (Icons.link, 'Direct links to the FDA source pages'),
        ]),
        const SizedBox(height: 14),
        Text(
            'Source: FAT FDA Seafood Reporting Package v2 (June 17, 2026), built from FDA warning letters, import alerts, and NOAA Foreign Fishery Trade Data. The public record is incomplete, especially for foreign firms; this is enforcement context, not a verdict on any consumer brand.',
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                fontStyle: FontStyle.italic,
                color: Colors.black.withValues(alpha: 0.6))),
      ],
    );
  }

  // ── Shared input widgets ──────────────────────────────────────────────
  Widget _searchField(TextEditingController c, String hint,
      {TextInputType? keyboard,
      VoidCallback? onSubmit,
      bool capitalize = true}) {
    return TextField(
      controller: c,
      keyboardType: keyboard,
      textCapitalization: keyboard == TextInputType.number || !capitalize
          ? TextCapitalization.none
          : TextCapitalization.words,
      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFFB0B0B0)),
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: FATTheme.accentLine)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: FATTheme.accentLine)),
      ),
      onSubmitted: (_) => onSubmit?.call(),
    );
  }

  Widget _actionButton(String label, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.5 : 1,
        child: Container(
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: FATTheme.actionBlue,
            borderRadius: BorderRadius.circular(FATTheme.cornerRadius),
          ),
          child: _isLoading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white))
              : Text(label,
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white)),
        ),
      ),
    );
  }

  // ── EST processor card ────────────────────────────────────────────────
  // ── OSHA Worker-Safety card ───────────────────────────────────────────
  bool _oshaHasData(Map<String, dynamic> d) {
    final s = d['summary'];
    return d['found'] == true &&
        s is Map &&
        (((s['inspection_count'] ?? 0) as num).toInt() > 0);
  }

  String _money(num n) {
    final digits = n.round().toString();
    final buf = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buf.write(',');
      buf.write(digits[i]);
    }
    return '\$$buf';
  }

  Widget _oshaStat(String value, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(7)),
      child: Column(children: [
        Text(value,
            style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: FATTheme.warning)),
        Text(label,
            style: const TextStyle(
                fontSize: 9, fontWeight: FontWeight.w600, color: Colors.grey)),
      ]),
    );
  }

  Widget _oshaCard(Map<String, dynamic> d) {
    const amber = FATTheme.warning;
    final s = (d['summary'] as Map?) ?? {};
    int gi(String k) => ((s[k] ?? 0) as num).toInt();
    final penalties = ((s['current_penalties'] ?? 0) as num).toDouble();
    final possible = (d['match_confidence'] ?? 'high') != 'high';
    final fatal = s['fatality_or_severe'] == true;

    final Map<String, int> hc = {};
    for (final v in (d['violations'] as List? ?? const [])) {
      final h = (v is Map) ? v['hazard_category'] as String? : null;
      if (h != null && h.isNotEmpty) hc[h] = (hc[h] ?? 0) + 1;
    }
    final top = (hc.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value)))
        .take(3)
        .map((e) => e.key)
        .toList();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8F0),
        borderRadius: BorderRadius.circular(FATTheme.cornerRadius),
        border: Border.all(color: amber, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.shield_outlined, color: amber, size: 18),
            const SizedBox(width: 6),
            const Expanded(
              child: Text('OSHA — Worker Safety',
                  style: TextStyle(
                      color: amber, fontWeight: FontWeight.bold, fontSize: 16)),
            ),
            if (fatal)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                    color: const Color(0xFFFDE68A),
                    borderRadius: BorderRadius.circular(10)),
                child: const Text('Fatality / severe injury',
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF7C2D12))),
              ),
          ]),
          const SizedBox(height: 6),
          const Text(
              'Workplace-safety enforcement, separate from food-safety records — conditions for processing plant workers, not product safety.',
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF7C5410))),
          if (possible) ...[
            const SizedBox(height: 4),
            const Text(
                'Possible match — shares this processing plant\'s company name but is not address-confirmed to this specific facility.',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF7C5410))),
          ],
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            _oshaStat('${gi('inspection_count')}', 'Inspections'),
            _oshaStat('${gi('total_violations')}', 'Violations'),
            _oshaStat('${gi('serious')}', 'Serious'),
            _oshaStat('${gi('willful')}', 'Willful'),
            _oshaStat('${gi('repeat')}', 'Repeat'),
            _oshaStat(_money(penalties), 'Current \$'),
          ]),
          if (top.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('Top hazards: ${top.join(' · ')}',
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.black)),
          ],
          const SizedBox(height: 8),
          const Text(
              'Worker injury/illness reports are not violations unless OSHA issued a citation. Figures can change after contests or settlements. Source: OSHA / U.S. DOL.',
              style: TextStyle(fontSize: 10, color: Color(0xFF7C5410))),
        ],
      ),
    );
  }

  MontanaOriginResult _montanaFromMap(Map<String, dynamic> data) {
    final rawState = (data['state'] as String?)?.trim() ?? '';
    final addr = (data['fullAddress'] as String?) ?? '';
    final state = rawState.isNotEmpty
        ? rawState
        : (MontanaOrigin.stateFromAddress(addr) ?? '');
    return MontanaOrigin.detect(
      state: state,
      establishmentName: data['establishmentName'] as String?,
      city: data['city'] as String?,
      establishmentNumber: _estController.text.trim(),
      ocrText: '',
    );
  }

  Widget _processorCard(Map<String, dynamic> data) {
    final resolved = data['establishmentName'] as String?;
    final name = resolved ?? FsisPlantNames.notOnFileText;
    final address = data['fullAddress'] as String? ?? '';
    final est = _estController.text.trim();
    return _greenCard(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name,
              style: TextStyle(
                  fontFamily: FATTheme.headingFont, fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: resolved == null ? Colors.grey : null)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(20)),
            child: Text('USDA EST. $est',
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.bold)),
          ),
          if (address.isNotEmpty) ...[
            const SizedBox(height: 12),
            _iconLine(Icons.location_on, address),
          ],
          const SizedBox(height: 14),
          GestureDetector(
            onTap: () => _openUrl(
                'https://farmanimaltransparency.com/processor/$est'),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.public, size: 16, color: FATTheme.actionBlue),
                SizedBox(width: 6),
                Text('View Full Profile',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: FATTheme.actionBlue)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _porkOwnerCard(PorkOwnerResult r) {
    final o = r.owner;
    return _greenCard(
      Column(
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
                  const TextStyle(fontFamily: FATTheme.headingFont, fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text('${o.country} · ${o.marketSharePct.toStringAsFixed(0)}% market share'
              '${o.isTop3 ? ' · Top 3' : ''}',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text(o.note, style: const TextStyle(fontSize: 13)),
        ],
      ),
    );
  }

  Widget _estFailureCard() {
    final est = _estController.text.trim();
    return _greenCard(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: const [
            Icon(Icons.error_outline, color: FATTheme.warning),
            SizedBox(width: 8),
            Text('Establishment Not Found',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 8),
          Text(
              'No data found for EST. $est. This establishment may not be in our database yet, or the number may be incorrect.',
              style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: () => _openUrl(
                'https://farmanimaltransparency.com/processor/$est'),
            child: const Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.public, size: 16, color: FATTheme.actionBlue),
              SizedBox(width: 6),
              Text('Search on FAT Website',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: FATTheme.actionBlue)),
            ]),
          ),
        ],
      ),
    );
  }

  // ── Meat brand card ───────────────────────────────────────────────────
  Widget _meatBrandCard(MeatBrandResult b) {
    final locations = b.keyPlantLocations.take(8).toList();
    final extra = b.keyPlantLocations.length - locations.length;
    return _greenCard(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(b.brandName,
              style:
                  const TextStyle(fontFamily: FATTheme.headingFont, fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text.rich(TextSpan(children: [
            TextSpan(
                text: '${b.parentCountry}  ',
                style: const TextStyle(fontSize: 16)),
            TextSpan(
                text: b.corporateParent,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold)),
          ])),
          if (b.isForeignOwned) ...[
            const SizedBox(height: 8),
            _foreignWarning(b.parentCountry),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [for (final s in b.species) _speciesTag(s)],
          ),
          _cardDivider(),
          Text(b.marketPosition,
              style:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          Row(children: [
            const Icon(Icons.apartment, size: 14, color: FATTheme.actionBlue),
            const SizedBox(width: 6),
            Expanded(
              child: Text('Facilities: ${b.plantCount}',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.black.withValues(alpha: 0.65))),
            ),
          ]),
          const SizedBox(height: 4),
          for (final loc in locations)
            Padding(
              padding: const EdgeInsets.only(left: 20, top: 2),
              child: Text('• $loc',
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600)),
            ),
          if (extra > 0)
            Padding(
              padding: const EdgeInsets.only(left: 20, top: 2),
              child: Text('+ $extra more locations',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.black.withValues(alpha: 0.55))),
            ),
          if (b.relatedBrands.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(children: [
              const Icon(Icons.sell, size: 14, color: FATTheme.actionBlue),
              const SizedBox(width: 6),
              Text('Related Brands',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.black.withValues(alpha: 0.65))),
            ]),
            const SizedBox(height: 2),
            Text(b.relatedBrands.join(', '),
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ],
          _cardDivider(),
          Text(b.ownershipNotes,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.black.withValues(alpha: 0.7))),
          if (b.regulatoryNotes != null) ...[
            const SizedBox(height: 10),
            _regulatoryBox(b.regulatoryNotes!),
          ],
        ],
      ),
    );
  }

  // ── Seafood brand card ────────────────────────────────────────────────
  Widget _seafoodBrandCard(SeafoodBrandResult b) {
    return _greenCard(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(b.brandName,
              style:
                  const TextStyle(fontFamily: FATTheme.headingFont, fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text.rich(TextSpan(children: [
            TextSpan(
                text: '${b.parentCountry}  ',
                style: const TextStyle(fontSize: 16)),
            TextSpan(
                text: b.corporateParent,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold)),
          ])),
          if (b.isForeignOwned) ...[
            const SizedBox(height: 8),
            _foreignWarning(b.parentCountry),
          ],
          _cardDivider(),
          if (b.certifications.isEmpty)
            Row(children: [
              Icon(Icons.info_outline,
                  size: 14, color: Colors.black.withValues(alpha: 0.5)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                    'No third-party sustainability certifications identified',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.black.withValues(alpha: 0.6))),
              ),
            ])
          else ...[
            _label('Certifications'),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final c in b.certifications) _certTag(c),
              ],
            ),
          ],
          const SizedBox(height: 10),
          _label('Primary Species'),
          const SizedBox(height: 2),
          Text(b.primarySpecies.join(', '),
              style:
                  const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          if (b.plantLocations.isNotEmpty) ...[
            const SizedBox(height: 10),
            _iconLabel(Icons.apartment, 'Processing Plants'),
            for (final p in b.plantLocations)
              Padding(
                padding: const EdgeInsets.only(left: 20, top: 2),
                child: Text('• $p',
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600)),
              ),
          ],
          if (b.fleetInfo != null) ...[
            const SizedBox(height: 10),
            _iconLabel(Icons.directions_boat, 'Fleet / Vessels'),
            const SizedBox(height: 2),
            Text(b.fleetInfo!,
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ],
          if (b.sourcingRegions.isNotEmpty) ...[
            const SizedBox(height: 10),
            _iconLabel(Icons.public, 'Sourcing Regions'),
            const SizedBox(height: 2),
            Text(b.sourcingRegions.join(' • '),
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ],
          if (b.farmSourcing != null) ...[
            const SizedBox(height: 10),
            _iconLabel(Icons.eco, 'Aquaculture / Farm Sourcing'),
            const SizedBox(height: 2),
            Text(b.farmSourcing!,
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ],
          _cardDivider(),
          _label('Sourcing Overview'),
          const SizedBox(height: 2),
          Text(b.sourcingNotes,
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text(b.ownershipNotes,
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.black.withValues(alpha: 0.7))),
          if (b.regulatoryNotes != null) ...[
            const SizedBox(height: 10),
            _regulatoryBox(b.regulatoryNotes!),
          ],
          if (b.fdaEnforcementURL != null) ...[
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () => _openUrl(b.fdaEnforcementURL!),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.public, size: 16, color: FATTheme.actionBlue),
                SizedBox(width: 6),
                Text('View FDA Enforcement History',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: FATTheme.actionBlue)),
              ]),
            ),
          ],
        ],
      ),
    );
  }

  // ── Info sections ─────────────────────────────────────────────────────
  Widget _estInfoSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('About the EST Lookup',
            style: TextStyle(fontFamily: FATTheme.headingFont, fontSize: 22, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        const Text('USDA Establishment Numbers',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 14),
        const Text(
            'Many meat and poultry labels include a USDA establishment number, often shown as "EST. ####" near the inspection legend.',
            style: TextStyle(fontSize: 16, height: 1.3)),
        const SizedBox(height: 14),
        const Text(
            "This number identifies the federally inspected facility where the product was processed, as listed by the U.S. Department of Agriculture's Food Safety and Inspection Service.",
            style: TextStyle(fontSize: 16, height: 1.3)),
        const SizedBox(height: 16),
        _infoBox('What you can find:', const [
          'Processor name and location',
          'Processing activities and size',
          'Administrative actions and violations',
          'Recall history',
          'Pathogen testing results',
        ]),
      ],
    );
  }

  Widget _meatInfoSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('About the Meat Brand Lookup',
            style: TextStyle(fontFamily: FATTheme.headingFont, fontSize: 22, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        const Text(
            'Search by brand name or parent company to see corporate ownership, market position, processing plant locations, related brands, and regulatory history for major US meat companies.',
            style: TextStyle(fontSize: 16, height: 1.3)),
        const SizedBox(height: 16),
        _iconInfoBox('What you can find:', const [
          (Icons.apartment, 'Corporate parent and ownership'),
          (Icons.public, 'Foreign vs. domestic ownership'),
          (Icons.place, 'Processing plant locations'),
          (Icons.sell, 'Related brands and subsidiaries'),
          (Icons.bar_chart, 'Market position and concentration'),
          (Icons.warning_amber, 'Regulatory and legal history'),
        ]),
        const SizedBox(height: 14),
        Text(
            'Four companies (Tyson, JBS, Cargill, National Beef) control approximately 85% of US beef processing. Two of the four — JBS (Brazil) and National Beef (Brazil via Marfrig) — are foreign-owned.',
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                fontStyle: FontStyle.italic,
                color: Colors.black.withValues(alpha: 0.6))),
      ],
    );
  }

  Widget _seafoodInfoSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('About the Seafood Lookup',
            style: TextStyle(fontFamily: FATTheme.headingFont, fontSize: 22, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        const Text(
            'Unlike meat and poultry, most retail seafood packaging does not include a federal establishment number. FDA facility registration numbers are internal administrative records and do not appear on consumer labels.',
            style: TextStyle(fontSize: 16, height: 1.3)),
        const SizedBox(height: 12),
        const Text(
            'Search by brand name to find corporate ownership, sourcing information, and sustainability certifications for major US retail seafood brands.',
            style: TextStyle(fontSize: 16, height: 1.3)),
        const SizedBox(height: 12),
        const Text(fishNameExplainer,
            style: TextStyle(fontSize: 16, height: 1.3)),
        const SizedBox(height: 16),
        _iconInfoBox('What you can find:', const [
          (Icons.apartment, 'Corporate parent company'),
          (Icons.public, 'Foreign vs. domestic ownership'),
          (Icons.verified, 'Sustainability certifications (MSC, ASC, BAP)'),
          (Icons.set_meal, 'Primary species sold'),
          (Icons.inventory_2, 'Sourcing regions and methods'),
        ]),
        const SizedBox(height: 14),
        Text(
            'This database covers major US retail seafood brands. FAT does not rate, endorse, or certify any brand or product.',
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                fontStyle: FontStyle.italic,
                color: Colors.black.withValues(alpha: 0.6))),
      ],
    );
  }

  // ── Small building blocks ─────────────────────────────────────────────
  Widget _greenCard(Widget child) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: FATTheme.card,
        child: child,
      );

  Widget _cardDivider() => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Container(height: 1, color: Colors.black.withValues(alpha: 0.12)),
      );

  Widget _label(String t) => Text(t,
      style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.black.withValues(alpha: 0.65)));

  Widget _iconLabel(IconData icon, String t) => Row(children: [
        Icon(icon, size: 13, color: FATTheme.actionBlue),
        const SizedBox(width: 6),
        Text(t,
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.black.withValues(alpha: 0.65))),
      ]);

  Widget _iconLine(IconData icon, String t) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: FATTheme.actionBlue),
          const SizedBox(width: 8),
          Expanded(
            child: Text(t,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600)),
          ),
        ],
      );

  Widget _speciesTag(String s) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
            color: FATTheme.actionBlue, borderRadius: BorderRadius.circular(20)),
        child: Text(s,
            style: const TextStyle(
                fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
      );

  Widget _certTag(String s) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
            color: FATTheme.actionBlue, borderRadius: BorderRadius.circular(20)),
        child: Text(s,
            style: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white)),
      );

  Widget _foreignWarning(String country) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.warning_amber, size: 16, color: FATTheme.warning),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
                'Foreign-owned: this US brand is ultimately owned by a company headquartered in $country.',
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.black.withValues(alpha: 0.7))),
          ),
        ],
      );

  Widget _regulatoryBox(String text) => Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
            color: FATTheme.gold.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.error_outline, size: 14, color: FATTheme.warning),
            const SizedBox(width: 6),
            Expanded(
              child: Text(text,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.black.withValues(alpha: 0.7))),
            ),
          ],
        ),
      );

  Widget _notFoundCard(String title, String body) => _greenCard(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Icon(Icons.search, color: FATTheme.warning),
              const SizedBox(width: 8),
              Text(title,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 8),
            Text(body, style: const TextStyle(fontSize: 16)),
          ],
        ),
      );

  Widget _infoBox(String title, List<String> items) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: FATTheme.card,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    fontFamily: FATTheme.headingFont, fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            for (final it in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(it,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600)),
              ),
          ],
        ),
      );

  Widget _iconInfoBox(String title, List<(IconData, String)> items) =>
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: FATTheme.card,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            for (final it in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(children: [
                  Icon(it.$1, size: 18, color: Colors.black),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Text(it.$2,
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600))),
                ]),
              ),
          ],
        ),
      );

  @override
  void dispose() {
    _estController.dispose();
    _meatController.dispose();
    _seafoodController.dispose();
    _fishController.dispose();
    _enforcementController.dispose();
    super.dispose();
  }
}
