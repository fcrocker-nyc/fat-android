import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/fat_models.dart';
import '../models/lookup_record.dart';
import '../menu/menu_models.dart';

/// Lightweight persistence for scan history — mirrors iOS ScanStore.
/// Stores results as JSON in SharedPreferences.
///
/// A [ChangeNotifier] so live screens can react to writes: the tab bar keeps
/// every screen alive in an IndexedStack, and History only loaded in
/// initState — a scan saved mid-session never appeared until app restart.
class ScanStore extends ChangeNotifier {
  ScanStore._();
  static final ScanStore instance = ScanStore._();

  static const _key = 'fat_scan_history';
  static const _lookupKey = 'fat_lookup_history';
  static const _menuKey = 'fat_menu_history';

  Future<void> saveResult(FATResult result) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getStringList(_key) ?? [];
    // Upsert by id: scans are auto-saved at evaluate time, so the results
    // screen's Save button re-saving the same result must not duplicate it.
    existing.removeWhere((s) {
      try { return (jsonDecode(s) as Map<String, dynamic>)['id'] == result.id; }
      catch (_) { return false; }
    });
    final encoded = jsonEncode(_resultToMap(result));
    existing.insert(0, encoded);
    // Keep last 200
    if (existing.length > 200) existing.removeRange(200, existing.length);
    await prefs.setStringList(_key, existing);
    notifyListeners();
  }

  Future<List<FATResult>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? [];
    return raw
        .map((s) {
          try { return _resultFromMap(jsonDecode(s) as Map<String, dynamic>); }
          catch (_) { return null; }
        })
        .whereType<FATResult>()
        .toList();
  }

  Future<void> deleteAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
    notifyListeners();
  }

  // ── Lookup history ─────────────────────────────────────────────────────────

  /// Records a lookup event to History. Newest first. Deduplicates against an
  /// identical back-to-back search (same category + query + result) so
  /// re-tapping Search without changing anything doesn't stack duplicates.
  Future<void> saveLookup(LookupRecord record) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getStringList(_lookupKey) ?? [];
    if (existing.isNotEmpty) {
      try {
        final last = LookupRecord.fromMap(
            jsonDecode(existing.first) as Map<String, dynamic>);
        if (last.category == record.category &&
            last.query.toLowerCase() == record.query.toLowerCase() &&
            last.resultTitle == record.resultTitle) {
          return;
        }
      } catch (_) {}
    }
    existing.insert(0, jsonEncode(record.toMap()));
    if (existing.length > 200) existing.removeRange(200, existing.length);
    await prefs.setStringList(_lookupKey, existing);
    notifyListeners();
  }

  Future<List<LookupRecord>> loadLookups() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_lookupKey) ?? [];
    return raw
        .map((s) {
          try { return LookupRecord.fromMap(jsonDecode(s) as Map<String, dynamic>); }
          catch (_) { return null; }
        })
        .whereType<LookupRecord>()
        .toList();
  }

  Future<void> deleteLookup(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_lookupKey) ?? [];
    raw.removeWhere((s) {
      try { return (jsonDecode(s) as Map<String, dynamic>)['id'] == id; }
      catch (_) { return false; }
    });
    await prefs.setStringList(_lookupKey, raw);
    notifyListeners();
  }

  Future<void> deleteAllLookups() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_lookupKey);
    notifyListeners();
  }

  // ── Menu history ───────────────────────────────────────────────────────────

  /// Saves a menu read (newest first). Page photos are copied into the app's
  /// documents folder: picker and camera files live in a cache Android may
  /// clear. Returns the saved record.
  Future<MenuRecord> saveMenu(MenuResult result, List<String> pagePaths) async {
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/menu_history/$id');
    await dir.create(recursive: true);
    final kept = <String>[];
    for (var i = 0; i < pagePaths.length && i < 6; i++) {
      final src = File(pagePaths[i]);
      if (!await src.exists()) continue;
      final ext = pagePaths[i].contains('.') ? pagePaths[i].split('.').last : 'jpg';
      kept.add((await src.copy('${dir.path}/page_${i + 1}.$ext')).path);
    }
    final record = MenuRecord(id: id, savedAt: DateTime.now(), result: result, imagePaths: kept);
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getStringList(_menuKey) ?? [];
    existing.insert(0, jsonEncode(record.toMap()));
    await prefs.setStringList(_menuKey, existing);
    notifyListeners();
    return record;
  }

  /// Keeps a saved menu's edits (dismissed dishes, fixed proteins) current.
  Future<void> updateMenu(String id, MenuResult result) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_menuKey) ?? [];
    for (var i = 0; i < raw.length; i++) {
      try {
        final m = jsonDecode(raw[i]) as Map<String, dynamic>;
        if (m['id'] != id) continue;
        m['result'] = result.toMap();
        raw[i] = jsonEncode(m);
        await prefs.setStringList(_menuKey, raw);
        return;
      } catch (_) {}
    }
  }

  Future<List<MenuRecord>> loadMenus() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_menuKey) ?? [];
    return raw
        .map((s) {
          try { return MenuRecord.fromMap(jsonDecode(s) as Map<String, dynamic>); }
          catch (_) { return null; }
        })
        .whereType<MenuRecord>()
        .toList();
  }

  Future<void> deleteMenu(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_menuKey) ?? [];
    raw.removeWhere((s) {
      try { return (jsonDecode(s) as Map<String, dynamic>)['id'] == id; }
      catch (_) { return false; }
    });
    await prefs.setStringList(_menuKey, raw);
    await _deleteMenuPhotos(id);
    notifyListeners();
  }

  Future<void> deleteAllMenus() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_menuKey);
    await _deleteMenuPhotos(null);
    notifyListeners();
  }

  Future<void> _deleteMenuPhotos(String? id) async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory('${docs.path}/menu_history${id == null ? '' : '/$id'}');
      if (await dir.exists()) await dir.delete(recursive: true);
    } catch (_) {}
  }

  // ── Serialization ────────────────────────────────────────────────────────

  /// Test seams for the saved-scan round trip (old records must still decode).
  @visibleForTesting
  Map<String, dynamic> debugResultToMap(FATResult r) => _resultToMap(r);
  @visibleForTesting
  FATResult debugResultFromMap(Map<String, dynamic> m) => _resultFromMap(m);

  Map<String, dynamic> _resultToMap(FATResult r) => {
    'id':           r.id,
    'scannedText':  r.scannedText,
    'scannedAt':    r.scannedAt.toIso8601String(),
    'estNumber':    r.detectedEstablishmentNumber,
    'estMissing':   r.estMissing,
    'retailExempt': r.retailExempt,
    'retailExemptStoreName': r.retailExemptStoreName,
    'imagePaths':   r.imagePaths,
    'categories':   r.categories.map((k, v) => MapEntry(k.name, _catResultToMap(v))),
    // Seafood identity — without these a saved seafood scan silently
    // round-tripped as a meat record with zero categories in History.
    'productType':      r.productType.name,
    'seafoodCategories': r.seafoodCategories.map((k, v) => MapEntry(k.name, _catResultToMap(v))),
    'isSiluriformes':   r.isSiluriformes,
    'productionMethod': r.productionMethod?.name,
    'productionSystem': r.productionSystem?.name,
    'estSpeciesMismatch':     r.estSpeciesMismatch,
    'estSpeciesMismatchNote': r.estSpeciesMismatchNote,
    'speciesClaimMisuseNote': r.speciesClaimMisuseNote,
    'isRevised':              r.isRevised,
    'wholeLabelPhotographed': r.wholeLabelPhotographed,
    'foreignEstablishment':      r.foreignEstablishment,
    'foreignEstablishmentToken': r.foreignEstablishmentToken,
    'foreignCountry':            r.foreignCountry,
    'foreignLookupKeys':         r.foreignLookupKeys,
    'isPreparedFood':         r.isPreparedFood,
    'preparedFsisJurisdiction': r.preparedFsisJurisdiction,
  };

  Map<String, dynamic> _catResultToMap(FATCategoryResult r) => {
    'status':          r.status.name,
    'value':           r.value,
    'credibility':     r.credibility?.name,
    'credibilityNote': r.credibilityNote,
    'captivity':       r.captivityStatus?.name,
  };

  FATResult _resultFromMap(Map<String, dynamic> m) {
    final catRaw = m['categories'] as Map<String, dynamic>? ?? {};
    final categories = <FATCategory, FATCategoryResult>{};
    for (final entry in catRaw.entries) {
      final cat = FATCategory.values.firstWhere((c) => c.name == entry.key,
          orElse: () => FATCategory.species);
      categories[cat] = _catResultFromMap(entry.value as Map<String, dynamic>);
    }
    final seaRaw = m['seafoodCategories'] as Map<String, dynamic>? ?? {};
    final seafoodCategories = <SeafoodCategory, FATCategoryResult>{};
    for (final entry in seaRaw.entries) {
      final cat = SeafoodCategory.values.firstWhere((c) => c.name == entry.key,
          orElse: () => SeafoodCategory.speciesIdentity);
      seafoodCategories[cat] = _catResultFromMap(entry.value as Map<String, dynamic>);
    }
    final typeStr = m['productType'] as String?;
    final methodStr = m['productionMethod'] as String?;
    // Seafood v1.1: absent on scans saved before v1.1 (and unknown names from a
    // newer build) decode to null rather than failing the whole record.
    final systemStr = m['productionSystem'] as String?;
    SeafoodProductionSystem? productionSystem;
    for (final p in SeafoodProductionSystem.values) {
      if (p.name == systemStr) productionSystem = p;
    }
    return FATResult(
      id:                         m['id'] as String?,
      scannedText:                m['scannedText'] as String? ?? '',
      scannedAt:                  DateTime.tryParse(m['scannedAt'] as String? ?? ''),
      categories:                 categories,
      detectedEstablishmentNumber: m['estNumber'] as String?,
      estMissing:                 m['estMissing'] as bool? ?? false,
      retailExempt:               m['retailExempt'] as bool? ?? false,
      retailExemptStoreName:      m['retailExemptStoreName'] as String?,
      estSpeciesMismatch:         m['estSpeciesMismatch'] as bool? ?? false,
      estSpeciesMismatchNote:     m['estSpeciesMismatchNote'] as String?,
      speciesClaimMisuseNote:     m['speciesClaimMisuseNote'] as String?,
      foreignEstablishment:       m['foreignEstablishment'] as String?,
      foreignEstablishmentToken:  m['foreignEstablishmentToken'] as String?,
      foreignCountry:             m['foreignCountry'] as String?,
      foreignLookupKeys:          (m['foreignLookupKeys'] as List?)?.cast<String>() ?? const [],
      isPreparedFood:             m['isPreparedFood'] as bool? ?? false,
      preparedFsisJurisdiction:   m['preparedFsisJurisdiction'] as bool? ?? false,
      productType: ProductType.values.firstWhere((t) => t.name == typeStr,
          orElse: () => ProductType.meat),
      seafoodCategories:          seafoodCategories,
      isSiluriformes:             m['isSiluriformes'] as bool? ?? false,
      isRevised:                  m['isRevised'] as bool? ?? false,
      // Absent on scans saved before this field existed (and tolerated if a
      // future build stores something else): decode to false, never throw.
      wholeLabelPhotographed:     m['wholeLabelPhotographed'] == true,
      productionMethod: methodStr == null
          ? null
          : SeafoodProductionMethod.values.firstWhere((p) => p.name == methodStr,
              orElse: () => SeafoodProductionMethod.wildCaught),
      productionSystem:           productionSystem,
      imagePaths:                 (m['imagePaths'] as List?)?.cast<String>() ?? const [],
    );
  }

  FATCategoryResult _catResultFromMap(Map<String, dynamic> m) {
    final statusStr = m['status'] as String? ?? 'missing';
    final status = DisclosureStatus.values.firstWhere((s) => s.name == statusStr,
        orElse: () => DisclosureStatus.missing);
    final credStr = m['credibility'] as String?;
    final cred = credStr == null ? null
        : ClaimCredibility.values.firstWhere((c) => c.name == credStr,
            orElse: () => ClaimCredibility.labelClaimOnly);
    final capStr = m['captivity'] as String?;
    final cap = capStr == null ? null
        : CaptivityStatus.values.firstWhere((c) => c.name == capStr,
            orElse: () => CaptivityStatus.undisclosed);
    return FATCategoryResult(
      status:          status,
      value:           m['value'] as String?,
      credibility:     cred,
      credibilityNote: m['credibilityNote'] as String?,
      captivityStatus: cap,
    );
  }
}
