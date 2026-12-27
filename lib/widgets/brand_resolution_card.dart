import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/brand_resolver.dart';
import '../data/seafood_brand_database.dart';

/// "Responsible company" card, shown under Who when the label text matches a
/// brand in the bundled crosswalk. Mirrors iOS BrandResolutionCard; identical
/// strings.
class BrandResolutionCard extends StatelessWidget {
  final BrandResolution resolution;
  const BrandResolutionCard({super.key, required this.resolution});

  static final Color _secondary = Colors.black.withValues(alpha: 0.6);

  /// The enforcement link of the matched seafood company, only where the data
  /// ties this entity to FDA records. Otherwise null, so a private label is
  /// never shown as having FDA history.
  String? get _fdaEnforcementUrl {
    if (!resolution.existingFdaBridge) return null;
    final candidates = [
      resolution.primaryResponsibleCompany.toLowerCase(),
      resolution.normalizedEntity.toLowerCase(),
    ].where((c) => c.isNotEmpty);
    for (final brand in SeafoodBrandDatabase.all) {
      final url = brand.fdaEnforcementURL;
      if (url == null || url.isEmpty) continue;
      final name = brand.brandName.toLowerCase();
      final parent = brand.corporateParent.toLowerCase();
      if (candidates.any((c) => parent.contains(c) || name.contains(c))) {
        return url;
      }
    }
    return null;
  }

  (String, Color) get _priority {
    switch ((resolution.priorityBand, resolution.existingFdaBridge)) {
      case ('P1', true):
        return ('FDA records available for this entity', Colors.green);
      case ('P1', false):
        return ('Direct entity match · FDA bridge pending', Colors.amber);
      case ('P2', _):
        return ('Private-label brand · no direct FDA bridge', Colors.orange);
      case ('P3', _):
        return ('Third-party brand · no direct FDA bridge', Colors.orange);
      default:
        return ('Brand match · no direct FDA bridge', Colors.grey);
    }
  }

  (String, Color) get _confidence {
    switch (resolution.confidenceLabel.toLowerCase()) {
      case 'high':
        return ('HIGH', const Color(0xFF15803D));
      case 'medium-high':
        return ('MEDIUM-HIGH', const Color(0xFF0F766E));
      case 'medium':
        return ('MEDIUM', const Color(0xFFC2410C));
      case 'low':
        return ('LOW', const Color(0xFFB91C1C));
      default:
        return ('UNRATED', const Color(0xFF4B5563));
    }
  }

  Widget _link(String label, String url, Color color) => InkWell(
        onTap: () => launchUrl(Uri.parse(url),
            mode: LaunchMode.externalApplication),
        child: Text(label, style: TextStyle(fontSize: 13, color: color)),
      );

  @override
  Widget build(BuildContext context) {
    final (confidence, confidenceColor) = _confidence;
    final (priority, priorityColor) = _priority;
    final caveat = resolution.appDisplayCaveat;
    final source = resolution.brandOwnerSourceURL;
    final fda = _fdaEnforcementUrl;
    return Container(
      key: const Key('card.brandResolution'),
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F2F7),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text('RESPONSIBLE COMPANY',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.5,
                      color: _secondary)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: confidenceColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(confidence,
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: confidenceColor)),
            ),
          ]),
          const SizedBox(height: 10),
          Text(resolution.primaryResponsibleCompany,
              style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black)),
          const SizedBox(height: 10),
          Text(
              'Brand on label: ${resolution.matchedAlias} → ${resolution.matchedBrand}',
              style: TextStyle(fontSize: 15, color: _secondary)),
          if (caveat != null && caveat.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(caveat, style: TextStyle(fontSize: 13, color: _secondary)),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text.rich(TextSpan(children: [
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Icon(Icons.circle, size: 9, color: priorityColor),
                  ),
                ),
                TextSpan(text: priority),
              ]), style: TextStyle(fontSize: 13, color: _secondary)),
              if (source != null && source.isNotEmpty)
                _link('Source', source, Colors.blue),
              if (fda != null)
                _link('FDA enforcement', fda, const Color(0xFFB91C1C)),
            ],
          ),
        ],
      ),
    );
  }
}
