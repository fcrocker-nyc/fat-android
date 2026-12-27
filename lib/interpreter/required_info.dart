// USDA-required information FAT could not find.
//
// Limited to the two required items the App can read with any confidence: the
// establishment number and the inspection mark. Other required features (net
// weight, handling statement, ingredients, company address) are not checked,
// so nothing is said about them.
//
// Reports what FAT could not find. It is never a finding against the company,
// and it changes no status or count.
//
// Mirrors iOS RequiredInfo.swift; identical strings.

import '../models/fat_models.dart';
import 'foreign_establishment.dart';
import 'prepared_food.dart';
import 'retail_exemption.dart';

class RequiredInfoNotice {
  /// Named as the shopper would look for them on the package.
  final List<String> items;

  /// True when the shopper marked the photos as showing the whole label.
  /// Only then is the notice red and placed first on the screen.
  final bool isWarning;

  const RequiredInfoNotice({required this.items, required this.isWarning});

  static const String establishmentNumber =
      'Establishment number (EST. or P- and a number)';
  static const String inspectionMark = 'USDA inspection mark';

  String get title => isWarning
      ? 'Required USDA information not found'
      : 'Required USDA information not visible';

  String get explanation => isWarning
      ? 'USDA requires this on the package. The photos were marked as showing the whole label, and FAT could not find it in them. FAT can miss small, curved or faint print, so check the package. This is not a finding that the company broke a rule.'
      : 'USDA requires this on the package, but FAT did not see it in the photos. It may be on a part that was not photographed.';

  /// Null when nothing is missing or when the app knows the package does not
  /// have to carry a USDA number: store-packed, imported, or a prepared food
  /// without a USDA mark.
  static RequiredInfoNotice? check(FATResult result) {
    final bool numberMissing;
    final bool markFound;
    if (result.isSeafood) {
      numberMissing = _domesticCatfishNumberMissing(result);
      markFound = result
              .seafoodCategories[SeafoodCategory.regulatoryRequiredLanguage]
              ?.status ==
          DisclosureStatus.known;
    } else {
      // estMissing is already false for the exempt cases above.
      numberMissing =
          result.estMissing || _markedPreparedFoodWithoutNumber(result);
      markFound = result.regulatoryPassed || result.isPreparedFood;
    }
    if (!numberMissing) return null;
    return RequiredInfoNotice(
      items: [establishmentNumber, if (!markFound) inspectionMark],
      isWarning: result.wholeLabelPhotographed,
    );
  }

  /// A food with little meat is FDA-regulated and carries neither a USDA mark
  /// nor a number, so a missing mark says nothing. A mark without a number
  /// does: the two go together.
  static bool _markedPreparedFoodWithoutNumber(FATResult result) =>
      result.isPreparedFood &&
      result.detectedEstablishmentNumber == null &&
      !result.isImported &&
      !result.retailExempt &&
      PreparedFoodDetector.hasFsisLegend(result.scannedText);

  /// Catfish is the only seafood USDA inspects. Most swai and basa is imported
  /// and carries a foreign mark instead, so this applies only when the label
  /// states a U.S. origin.
  static bool _domesticCatfishNumberMissing(FATResult result) {
    final origin =
        result.seafoodCategories[SeafoodCategory.countryOrigin]?.value;
    if (!result.isSiluriformes ||
        result.detectedEstablishmentNumber != null ||
        result.isPreparedFood ||
        origin == null ||
        !(origin.contains('USA') || origin.contains('United States')) ||
        ForeignEstablishmentDetector.detect(result.scannedText) != null) {
      return false;
    }
    return !RetailExemptionDetector.detect(result.scannedText.toLowerCase(),
            estFound: false, isMeat: true)
        .isExempt;
  }
}
