import 'package:flutter/widgets.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/fat_models.dart';

/// Decides when to ask for a Play Store rating: after the shopper finishes with
/// a scan that worked, never on a first scan, once per app version, and never
/// twice within [minimumDays]. Google Play applies its own limit on top and may
/// show nothing, so the app never says that it is asking. Same rules as iOS
/// ReviewPrompt.swift.
class ReviewPrompt {
  static const int scansNeeded = 3;
  static const int minimumDays = 120;

  static const _count = 'reviewPrompt.successfulScans';
  static const _lastScan = 'reviewPrompt.lastScanID';
  static const _version = 'reviewPrompt.lastVersion';
  static const _date = 'reviewPrompt.lastDate';

  final SharedPreferences prefs;
  const ReviewPrompt(this.prefs);

  /// A scan "worked" when FAT found at least one fully disclosed category.
  /// Counted once per scan.
  Future<void> recordScan(FATResult result) async {
    if (result.knownCount == 0 || prefs.getString(_lastScan) == result.id) {
      return;
    }
    await prefs.setString(_lastScan, result.id);
    await prefs.setInt(_count, (prefs.getInt(_count) ?? 0) + 1);
  }

  bool shouldAsk(FATResult result, {required String version, DateTime? now}) {
    if (result.knownCount == 0 ||
        (prefs.getInt(_count) ?? 0) < scansNeeded ||
        prefs.getString(_version) == version) {
      return false;
    }
    final last = prefs.getInt(_date);
    if (last == null) return true;
    return (now ?? DateTime.now())
            .difference(DateTime.fromMillisecondsSinceEpoch(last)) >=
        const Duration(days: minimumDays);
  }

  Future<void> markAsked({required String version, DateTime? now}) async {
    await prefs.setString(_version, version);
    await prefs.setInt(_date, (now ?? DateTime.now()).millisecondsSinceEpoch);
  }

  /// Call when the shopper leaves the results of a live scan. [stillIdle] is
  /// checked after the return animation, so the request never lands on top of
  /// another scan. A failure here must never reach the shopper.
  static Future<void> askIfAppropriate(FATResult result,
      {required bool Function() stillIdle}) async {
    try {
      final prompt = ReviewPrompt(await SharedPreferences.getInstance());
      final version = (await PackageInfo.fromPlatform()).version;
      if (!prompt.shouldAsk(result, version: version)) return;
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      if (!stillIdle() ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
        return;
      }
      final review = InAppReview.instance;
      if (!await review.isAvailable()) return;
      await prompt.markAsked(version: version);
      await review.requestReview();
    } catch (e) {
      debugPrint('ReviewPrompt: $e');
    }
  }
}
