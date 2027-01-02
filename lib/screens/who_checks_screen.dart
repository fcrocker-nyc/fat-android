import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../interpreter/who_checks.dart';
import '../theme/fat_theme.dart';

/// Icon plus words, so the meaning never rests on the icon or color alone.
class WhoChecksBadge extends StatelessWidget {
  final WhoChecks check;
  const WhoChecksBadge(this.check, {super.key});

  static const _ink = FATTheme.navy;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: FATTheme.paleBlue,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(check.icon, size: 16, color: _ink),
        const SizedBox(width: 6),
        Text(check.label,
            style: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.bold, color: _ink)),
      ]),
    );
  }
}

/// Learn topic: every label term with its who-checks icons. Mirrors iOS
/// WhoChecksContent.
class WhoChecksScreen extends StatelessWidget {
  const WhoChecksScreen({super.key});

  static const String title = 'Label Terms: Who Checks Them';
  static const String subtitle =
      'Legally defined, government-reviewed, independently audited or unverified';

  static const _body = TextStyle(fontSize: 15, height: 1.35, color: Colors.black);

  Widget _card(List<Widget> children) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(FATTheme.cornerRadius)),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: children),
      );

  Future<void> _open(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  Widget _source(LabelTermSource s) => Semantics(
        link: true,
        child: InkWell(
          onTap: () => _open(s.url),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.open_in_new, size: 17, color: FATTheme.actionBlue),
              const SizedBox(width: 6),
              Expanded(
                child: Text(s.title,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: FATTheme.actionBlue)),
              ),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('screen.whoChecks'),
      backgroundColor: FATTheme.pageBG,
      appBar: AppBar(title: const Text(title)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _card([
              for (final c in WhoChecks.values) ...[
                WhoChecksBadge(c),
                const SizedBox(height: 4),
                Text(c.explanation, style: _body),
                const SizedBox(height: 12),
              ],
              const Text(WhoChecks.notARanking,
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.black)),
            ]),
            for (final (heading, terms) in LabelTerms.groups) ...[
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 10),
                child: Semantics(
                  header: true,
                  child: Text(heading,
                      style: const TextStyle(
                          fontFamily: FATTheme.headingFont, fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Colors.black)),
                ),
              ),
              for (final t in terms)
                _card([
                  Text(t.term,
                      style: const TextStyle(
                          fontFamily: FATTheme.headingFont, fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Colors.black)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [for (final c in t.checks) WhoChecksBadge(c)],
                  ),
                  const SizedBox(height: 8),
                  Text(t.meaning, style: _body),
                  if (t.source != null) _source(t.source!),
                ]),
            ],
          ],
        ),
      ),
    );
  }
}
