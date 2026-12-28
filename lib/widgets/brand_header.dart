import 'package:flutter/material.dart';
import '../theme/fat_theme.dart';

/// The website's header: logo, name in capitals, and the line under it.
/// On the navy band of Home it uses the white and gold logo of the app icon.
class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key, this.onNavy = false});

  final bool onNavy;

  static const String logoAsset = 'assets/images/fat_logo.png';
  static const String logoOnNavyAsset = 'assets/images/fat_logo_on_navy.png';
  static const String name = 'FARM ANIMAL TRANSPARENCY';
  static const String tagline = 'What the Label or the Menu Doesn’t Tell You';

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Farm Animal Transparency. $tagline',
      excludeSemantics: true,
      child: Row(children: [
        Image.asset(onNavy ? logoOnNavyAsset : logoAsset, width: 44, height: 44),
        const SizedBox(width: 12),
        Expanded(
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
                        color: onNavy ? Colors.white : FATTheme.navy)),
                Text(tagline,
                    style: TextStyle(
                        fontSize: 14,
                        color: onNavy ? Colors.white : FATTheme.ink)),
              ],
            ),
          ),
        ),
      ]),
    );
  }
}
