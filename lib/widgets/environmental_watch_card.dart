import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/environmental_watch_service.dart';
import '../theme/fat_theme.dart';

/// Environmental Watch card — active environmental litigation/settlement
/// matters involving the product's owner or processor. INFORMATIONAL ONLY:
/// never a score input, and the copy must keep allegations distinct from
/// adjudicated findings. Shared by meat and seafood results screens.
/// Mirrors iOS EnvironmentalWatchCard.
class EnvironmentalWatchCard extends StatelessWidget {
  final List<EnvWatchMatter> matters;
  const EnvironmentalWatchCard({super.key, required this.matters});

  static const _darkBlue = FATTheme.navy;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: FATTheme.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(children: [
            Icon(Icons.balance, size: 18, color: _darkBlue),
            SizedBox(width: 6),
            Text('Environmental Watch',
                style: TextStyle(
                    fontFamily: FATTheme.headingFont, fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: _darkBlue)),
          ]),
          const SizedBox(height: 8),
          const Text(
            'A company connected to this product is a party or subject in an '
            'environmental matter FAT tracks:',
            style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: Colors.black),
          ),
          for (final m in matters) ...[
            const SizedBox(height: 10),
            Text(m.title,
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.black)),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                  color: _darkBlue, borderRadius: BorderRadius.circular(999)),
              child: Text(m.classification,
                  style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: Colors.white)),
            ),
            const SizedBox(height: 4),
            Text(m.status,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.black)),
            const SizedBox(height: 4),
            Text(m.summary,
                style: const TextStyle(fontSize: 13, color: Colors.black)),
            const SizedBox(height: 4),
            GestureDetector(
              onTap: () => launchUrl(Uri.parse(m.url),
                  mode: LaunchMode.externalApplication),
              child: const Text('Follow this matter on the FAT website',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: FATTheme.actionBlue)),
            ),
          ],
          const SizedBox(height: 10),
          const Text(
            'Informational only — this never changes the disclosure count. '
            'Matters classified as litigation pending are allegations; no court '
            'has adjudicated them.',
            style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: FATTheme.textSecondary),
          ),
        ],
      ),
    );
  }
}
