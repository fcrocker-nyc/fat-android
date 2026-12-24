// Color, icon and chip for the six meter statuses, shared by the results
// screens and the share card so a status looks the same everywhere. Every use
// carries the status label or icon, so color is never the only cue.

import 'package:flutter/material.dart';

import '../interpreter/disclosure_status.dart';
import '../theme/fat_theme.dart';

class MeterStatusStyle {
  MeterStatusStyle._();

  static const disclosedGreen = Color(0xFF34A853);
  static const notApplicableBlue = Color(0xFF2563EB);
  static const notExaminedGray = Color(0xFF6B7280);
  static const conflictPurple = Color(0xFF7E22CE);

  static Color color(MeterStatus s) {
    switch (s) {
      case MeterStatus.fullyDisclosed:
        return disclosedGreen;
      case MeterStatus.partiallyDisclosed:
        return FATTheme.fatAmber;
      case MeterStatus.notDisclosed:
        return FATTheme.fatRed;
      case MeterStatus.notApplicable:
        return notApplicableBlue;
      case MeterStatus.notExamined:
        return notExaminedGray;
      case MeterStatus.conflictingEvidence:
        return conflictPurple;
    }
  }

  static IconData icon(MeterStatus s) {
    switch (s) {
      case MeterStatus.fullyDisclosed:
        return Icons.check_circle;
      case MeterStatus.partiallyDisclosed:
        return Icons.contrast;
      case MeterStatus.notDisclosed:
        return Icons.remove_circle;
      case MeterStatus.notApplicable:
        return Icons.block;
      case MeterStatus.notExamined:
        return Icons.visibility_off;
      case MeterStatus.conflictingEvidence:
        return Icons.warning_rounded;
    }
  }
}

/// Small pill naming a category's status, shown under the category name.
class MeterStatusChip extends StatelessWidget {
  final MeterStatus status;
  const MeterStatusChip(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    final color = MeterStatusStyle.color(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(MeterStatusStyle.icon(status), size: 13, color: color),
        const SizedBox(width: 5),
        Flexible(
          child: Text(status.label,
              style: TextStyle(
                  fontSize: 12.5, fontWeight: FontWeight.bold, color: color)),
        ),
      ]),
    );
  }
}
