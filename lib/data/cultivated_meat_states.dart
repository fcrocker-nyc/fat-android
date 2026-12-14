// State-by-state cell-cultivated meat rules (all 50 states + DC).
//
// Data lives in assets/data/cultivated_meat_states.json — the same file the
// iOS app bundles (FATAppMVP2/cultivated_meat_states.json). Update the JSON,
// not this code, when a law changes, and bump `verifiedDate`.
// Mirrors iOS CultivatedMeatStates.swift.

import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

class CultivatedStateRule {
  final String code;
  final String name;
  final String
  status; // ban | moratorium | labeling | purchasing | pending | none_identified
  final String summary;
  final String? effective;
  final String? expires;
  final String? citation;
  final String? sourceURL;
  final String? litigation;
  final String? litigationURL;
  final String? confidence;

  const CultivatedStateRule({
    required this.code,
    required this.name,
    required this.status,
    required this.summary,
    this.effective,
    this.expires,
    this.citation,
    this.sourceURL,
    this.litigation,
    this.litigationURL,
    this.confidence,
  });

  factory CultivatedStateRule.fromJson(Map<String, dynamic> j) =>
      CultivatedStateRule(
        code: j['code'] as String,
        name: j['name'] as String,
        status: j['status'] as String,
        summary: j['summary'] as String,
        effective: j['effective'] as String?,
        expires: j['expires'] as String?,
        citation: j['citation'] as String?,
        sourceURL: j['sourceURL'] as String?,
        litigation: j['litigation'] as String?,
        litigationURL: j['litigationURL'] as String?,
        confidence: j['confidence'] as String?,
      );

  String get statusLabel => switch (status) {
    'ban' => 'Sale or manufacture banned',
    'moratorium' => 'Temporary ban (moratorium)',
    'labeling' => 'Labeling rules',
    'purchasing' => 'State purchasing limits',
    'pending' => 'Pending / enjoined',
    _ => 'No state-specific law identified',
  };

  bool get restricts => status == 'ban' || status == 'moratorium';
}

class CultivatedStateDatabase {
  final String verifiedDate;
  final List<CultivatedStateRule> states;
  const CultivatedStateDatabase(this.verifiedDate, this.states);

  static CultivatedStateDatabase fromJsonString(String s) {
    final j = jsonDecode(s) as Map<String, dynamic>;
    final states =
        (j['states'] as List)
            .map((e) => CultivatedStateRule.fromJson(e as Map<String, dynamic>))
            .toList()
          ..sort((a, b) => a.name.compareTo(b.name));
    return CultivatedStateDatabase(j['verifiedDate'] as String, states);
  }

  CultivatedStateRule? rule(String code) =>
      states.where((s) => s.code == code).firstOrNull;
}

class CultivatedMeatStates {
  CultivatedMeatStates._();

  static const String assetPath = 'assets/data/cultivated_meat_states.json';

  /// SharedPreferences key for the shopper's chosen state. Stays on device.
  static const String selectedStateKey = 'cultivatedMeat.selectedState';

  static Future<CultivatedStateDatabase>? _future;

  static Future<CultivatedStateDatabase> load() => _future ??= rootBundle
      .loadString(assetPath)
      .then(CultivatedStateDatabase.fromJsonString);
}
