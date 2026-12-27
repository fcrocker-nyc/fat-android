import 'package:flutter/material.dart';
import '../theme/fat_theme.dart';

/// The name at the top of a main tab, such as LOOKUP or LEARN.
class PageTitle extends StatelessWidget {
  const PageTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: Center(
          child: Text(text,
              style: const TextStyle(
                  fontFamily: FATTheme.headingFont,
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  color: FATTheme.navy)),
        ),
      ),
    );
  }
}
