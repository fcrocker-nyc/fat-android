import 'package:flutter/material.dart';
import '../theme/fat_theme.dart';

/// The website's header: logo, name in capitals, and the line under it.
class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key});

  static const String logoAsset = 'assets/images/fat_logo.png';
  static const String name = 'FARM ANIMAL TRANSPARENCY';
  static const String tagline = 'What the Label or the Menu Doesn’t Tell You';

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Farm Animal Transparency. $tagline',
      excludeSemantics: true,
      child: Row(children: [
        Image.asset(logoAsset, width: 44, height: 44),
        const SizedBox(width: 12),
        const Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: TextStyle(
                        fontFamily: FATTheme.headingFont,
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        color: FATTheme.navy)),
                Text(tagline,
                    style: TextStyle(fontSize: 14, color: FATTheme.ink)),
              ],
            ),
          ),
        ),
      ]),
    );
  }
}
