import 'package:flutter/material.dart';
import '../theme/fat_theme.dart';

/// The light blue header box at the top of a main tab, like Home's.
class PageTitle extends StatelessWidget {
  const PageTitle(this.text, {
    super.key,
    this.subtitle,
    this.actions,
    this.margin = const EdgeInsets.fromLTRB(16, 8, 16, 0),
  });

  final String text;
  final String? subtitle;

  /// Buttons at the right; the name then moves to the left.
  final List<Widget>? actions;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) {
    final title = Text(text,
        style: const TextStyle(
            fontFamily: FATTheme.headingFont,
            fontSize: 36,
            fontWeight: FontWeight.w900,
            color: FATTheme.navy));
    return SafeArea(
      bottom: false,
      child: Container(
        width: double.infinity,
        margin: margin,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: FATTheme.lightBlue,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(children: [
          if (actions == null)
            title
          else
            Row(children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: title,
                ),
              ),
              ...actions!,
            ]),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, color: FATTheme.ink)),
          ],
        ]),
      ),
    );
  }
}
