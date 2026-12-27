import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/brand_resolver.dart';
import '../interpreter/ask_the_brand.dart';
import '../models/fat_models.dart';
import '../theme/fat_theme.dart';

/// Results-screen card that opens the "Ask the brand" message screen. Shows
/// nothing when the scan left no question worth asking. Mirrors iOS
/// AskTheBrandCard.
class AskTheBrandCard extends StatelessWidget {
  final FATResult result;
  const AskTheBrandCard({super.key, required this.result});

  /// The card, or null when there is nothing to ask (keeps list spacing even).
  static AskTheBrandCard? maybeFrom(FATResult result) =>
      AskTheBrand.questions(result).isEmpty
          ? null
          : AskTheBrandCard(result: result);

  void _open(BuildContext context) {
    final brand = AskTheBrand.brandName(result,
        resolvedBrand:
            BrandResolver.instance.resolve(result.scannedText)?.matchedBrand);
    Navigator.of(context).push(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => AskTheBrandScreen(
        questions: AskTheBrand.questions(result),
        brand: brand,
        wholeLabel: result.wholeLabelPhotographed,
        establishment: result.detectedEstablishmentNumber,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(FATTheme.cornerRadius),
        border: Border.all(color: FATTheme.actionBlue, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(children: [
            Icon(Icons.question_answer_outlined, color: Colors.black, size: 24),
            SizedBox(width: 8),
            Expanded(
              child: Text(AskTheBrand.cardTitle,
                  style: TextStyle(
                      fontFamily: FATTheme.headingFont, fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Colors.black)),
            ),
          ]),
          const SizedBox(height: 10),
          const Text(AskTheBrand.cardBody,
              style: TextStyle(
                  fontSize: 15,
                  height: 1.3,
                  fontWeight: FontWeight.w600,
                  color: Colors.black)),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: const Key('askTheBrand.open'),
              onPressed: () => _open(context),
              style: _filled,
              child: const Text(AskTheBrand.button, style: _buttonText),
            ),
          ),
        ],
      ),
    );
  }
}

const _buttonText = TextStyle(fontSize: 17, fontWeight: FontWeight.bold);
final _shape =
    RoundedRectangleBorder(borderRadius: BorderRadius.circular(FATTheme.cornerRadius));
final _filled = FilledButton.styleFrom(
  backgroundColor: FATTheme.actionBlue,
  foregroundColor: Colors.white,
  minimumSize: const Size.fromHeight(48),
  shape: _shape,
);
final _outlined = OutlinedButton.styleFrom(
  foregroundColor: FATTheme.actionBlue,
  minimumSize: const Size.fromHeight(48),
  side: const BorderSide(color: FATTheme.actionBlue, width: 1.5),
  shape: _shape,
);

/// Choose the questions, read the message, then email, share or copy it.
class AskTheBrandScreen extends StatefulWidget {
  final List<BrandQuestion> questions;
  final String? brand;
  final bool wholeLabel;
  final String? establishment;
  const AskTheBrandScreen({
    super.key,
    required this.questions,
    required this.brand,
    required this.wholeLabel,
    required this.establishment,
  });

  @override
  State<AskTheBrandScreen> createState() => _AskTheBrandScreenState();
}

class _AskTheBrandScreenState extends State<AskTheBrandScreen> {
  late final Set<String> _selected = {
    for (final q in widget.questions.take(AskTheBrand.preselected)) q.id
  };
  bool _copied = false;

  String get _message => AskTheBrand.message(
        brand: widget.brand,
        questions: [
          for (final q in widget.questions)
            if (_selected.contains(q.id)) q
        ],
        wholeLabel: widget.wholeLabel,
        establishment: widget.establishment,
      );

  void _toggle(String id) => setState(() {
        if (!_selected.remove(id)) _selected.add(id);
        _copied = false;
      });

  Future<void> _email() async {
    final uri = Uri.parse(
        'mailto:?subject=${Uri.encodeComponent(AskTheBrand.subject(widget.brand))}'
        '&body=${Uri.encodeComponent(_message)}');
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('No email app found. Copy or share the message instead.')));
    }
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _message));
    if (mounted) setState(() => _copied = true);
  }

  Widget _heading(String text) => Semantics(
        header: true,
        child: Text(text,
            style: const TextStyle(
                fontFamily: FATTheme.headingFont, fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.black)),
      );

  Widget _questionRow(BrandQuestion q) {
    return CheckboxListTile(
      key: Key('askTheBrand.q.${q.id}'),
      value: _selected.contains(q.id),
      onChanged: (_) => _toggle(q.id),
      activeColor: FATTheme.actionBlue,
      controlAffinity: ListTileControlAffinity.leading,
      contentPadding: const EdgeInsets.symmetric(horizontal: 6),
      title: Text(q.topic,
          style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: Colors.black.withValues(alpha: 0.65))),
      subtitle: Text(q.text,
          style: const TextStyle(
              fontSize: 16,
              height: 1.3,
              fontWeight: FontWeight.w600,
              color: Colors.black)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final message = _message;
    final ready = message.isNotEmpty;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(AskTheBrand.cardTitle),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _heading('Choose what to ask'),
              const SizedBox(height: 10),
              Material(
                color: FATTheme.cardFill,
                borderRadius: BorderRadius.circular(FATTheme.cornerRadius),
                clipBehavior: Clip.antiAlias,
                child: Column(children: [
                  for (final q in widget.questions) ...[
                    if (q != widget.questions.first) const Divider(height: 1),
                    _questionRow(q),
                  ],
                ]),
              ),
              const SizedBox(height: 18),
              _heading('Your message'),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(FATTheme.cornerRadius),
                  border: Border.all(color: FATTheme.accentLine),
                ),
                child: SelectableText(
                  ready ? message : 'Choose at least one question.',
                  key: const Key('askTheBrand.message'),
                  style: const TextStyle(
                      fontSize: 16, height: 1.3, color: Colors.black),
                ),
              ),
              const SizedBox(height: 14),
              Text(AskTheBrand.whereToSend,
                  style: TextStyle(
                      fontSize: 14,
                      height: 1.3,
                      fontWeight: FontWeight.w600,
                      color: Colors.black.withValues(alpha: 0.75))),
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const Key('askTheBrand.email'),
                onPressed: ready ? _email : null,
                style: _filled,
                icon: const Icon(Icons.mail_outline),
                label: const Text('Email', style: _buttonText),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                key: const Key('askTheBrand.share'),
                onPressed: ready ? () => Share.share(message) : null,
                style: _outlined,
                icon: const Icon(Icons.share_outlined),
                label: const Text('Share or post', style: _buttonText),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                key: const Key('askTheBrand.copy'),
                onPressed: ready ? _copy : null,
                style: _outlined,
                icon: Icon(_copied ? Icons.check : Icons.copy),
                label: Text(_copied ? 'Copied' : 'Copy', style: _buttonText),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
