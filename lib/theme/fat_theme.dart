import 'package:flutter/material.dart';

/// Single source of truth for FAT App colors — mirrors FATTheme.swift.
///
/// The palette is the one used across farmanimaltransparency.com since its
/// December 2026 redesign: navy and blue, pale blue-gray cards, one gold
/// button. The site's own names for these are in the comments.
class FATTheme {
  FATTheme._();

  // MARK: - Brand Colors
  static const Color navy           = Color(0xFF142F4B); // site nav bar, dark sections
  static const Color actionBlue     = Color(0xFF214D73); // site buttons and links
  static const Color gold           = Color(0xFFFFC633); // the owner's choice, lighter than the site's #F6AA24
  static const Color deepAmber      = Color(0xFFC07000); // Home titles on light blue; large bold text only
  static const Color accentLine     = Color(0xFFB6C2CF); // card outline, input borders
  static const Color lightBlue      = Color(0xFFE2E8F0); // light blue boxes on the site's FAT App page
  static const Color hairline       = Color(0xFFE2E8F0); // card outline
  static const Color cardFill       = Color(0xFFF1F5F9); // pale sections and cards
  static const Color cardFillLight  = Color(0xFFF8FAFC);
  static const Color paleBlue       = Color(0xFFECF3FA); // tinted notes
  static const Color ink            = Color(0xFF202830); // site headings

  // MARK: - Status and warning colors (these carry meaning; not decoration)
  static const Color disclosedGreen = Color(0xFF147A55); // site "Disclosed"
  static const Color partialAmber   = Color(0xFFAD5700); // site "Partial"
  static const Color fatRed         = Color(0xFFDC2626); // not disclosed / danger
  static const Color notApplicableBlue = Color(0xFF2563EB);
  static const Color conflictPurple = Color(0xFF7E22CE);
  static const Color notExaminedGray = Color(0xFF6B7280);
  static const Color warning        = partialAmber;      // cautions, enforcement records
  static const Color errorRed       = Color(0xFFB91C1C); // required USDA info missing
  static const Color errorBGTint    = Color(0xFFFFE6E1);

  // MARK: - Backgrounds
  static const Color pageBG         = Color(0xFFFFFFFF);

  // MARK: - Text
  static const Color textPrimary    = ink;
  static const Color textSecondary  = Color(0xFF4A5562);

  // MARK: - Credibility / Tier Colors
  static const Color usdaApprovedBlue = Color(0xFF1D4ED8); // USDA-Reviewed tier
  static const Color tierHighest    = Color(0xFF15803D); // highest welfare
  static const Color tierHigh       = Color(0xFF4D9A2A); // high welfare
  static const Color tierMeaningful = Color(0xFF84B026); // meaningful welfare
  static const Color tierModerate   = Color(0xFFCA8A04); // moderate welfare
  static const Color tierMarginal   = Color(0xFFE67E22); // marginal welfare
  static const Color tierMisleading = Color(0xFFDC2626); // potentially misleading
  static const Color porkSmall      = Color(0xFF27AE60); // unconcentrated (chicken HHI)

  // MARK: - Type and shape
  /// The site's heading typeface (bundled; SIL Open Font License).
  static const String headingFont = 'Lato';
  static const double cornerRadius = 8;

  /// The light blue box used for things to read or tap. Status colors are too
  /// faint on it; facts that carry them go on [card].
  static final Decoration box = BoxDecoration(
      color: lightBlue, borderRadius: BorderRadius.circular(cornerRadius));

  /// Pale box with a thin outline, for facts and results.
  static final Decoration card = BoxDecoration(
      color: cardFill,
      borderRadius: BorderRadius.circular(cornerRadius),
      border: Border.all(color: accentLine));

  // MARK: - ThemeData
  static ThemeData get themeData => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: actionBlue,
      brightness: Brightness.light,
      primary: actionBlue,
      surface: pageBG,
    ),
    scaffoldBackgroundColor: pageBG,
    appBarTheme: const AppBarTheme(
      backgroundColor: lightBlue,
      foregroundColor: navy,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: headingFont,
        color: navy,
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: actionBlue,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cornerRadius),
        ),
      ),
    ),
    useMaterial3: true,
  );
}
