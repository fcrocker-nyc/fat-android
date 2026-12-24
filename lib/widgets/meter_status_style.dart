// Color for each of the six displayed disclosure statuses, for screens that
// explain them. Every use also carries the status label, so color is never
// the only cue. Same values as the results screens.

import 'package:flutter/material.dart';

import '../interpreter/disclosure_status.dart';
import '../theme/fat_theme.dart';

class MeterStatusStyle {
  MeterStatusStyle._();

  static Color color(DisclosureDisplayStatus s) {
    switch (s) {
      case DisclosureDisplayStatus.fullyDisclosed:
        return const Color(0xFF34A853);
      case DisclosureDisplayStatus.partiallyDisclosed:
        return FATTheme.fatAmber;
      case DisclosureDisplayStatus.notDisclosed:
        return FATTheme.fatRed;
      case DisclosureDisplayStatus.notApplicable:
        return const Color(0xFF2563EB);
      case DisclosureDisplayStatus.notExamined:
        return const Color(0xFF6B7280);
      case DisclosureDisplayStatus.conflictingEvidence:
        return const Color(0xFF7E22CE);
    }
  }
}
