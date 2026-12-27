// What each category, and this label's result for it, means.
//
// Shown inside every category card on the results screens. `meaning` says what
// the category is; [CategoryMeaning.result] says what this scan's result tells
// the shopper. Explanation only: nothing here changes a status or the count.
//
// Mirrors iOS CategoryMeaning.swift; identical strings. The order of the cards
// is `FATCategory.displayOrder` / `SeafoodCategory.displayOrder`.

import '../models/fat_models.dart';
import 'disclosure_status.dart';
import 'result_name.dart';

extension FATCategoryMeaning on FATCategory {
  String get meaning {
    switch (this) {
      case FATCategory.usdaFsisRequiredLanguage:
        return 'The basics USDA requires on a meat or poultry label, such as the inspection mark, the establishment number and safe handling instructions.';
      case FATCategory.species:
        return 'The kind of animal the meat came from, such as beef, pork, chicken or turkey.';
      case FATCategory.breed:
        return 'The breed or genetic line of the animal, such as Angus or Berkshire. Many labels provide no breed information at all.';
      case FATCategory.countryOrigin:
        return 'Where the animal was born, raised and processed. Some labels state each step; others use a general phrase or give no origin.';
      case FATCategory.farmRanch:
        return 'The farm, ranch or group of farms that raised the animal.';
      case FATCategory.ageAtSlaughter:
        return 'How old the animal was at slaughter. On chicken, a class name such as Broiler or Roaster sets a maximum age, not the actual age.';
      case FATCategory.processor:
        return 'The plant that produced this package, identified by its USDA establishment number. It may be a packing plant, not the slaughter plant.';
      case FATCategory.who:
        return 'The company that owns the brand or the plant, including any parent company above it.';
      case FATCategory.brand:
        return 'The name the product is sold under. A brand is often a product line of a much larger company.';
      case FATCategory.feed:
        return 'What the animal ate, such as grass or grain. A feed claim may cover only part of the animal’s life.';
      case FATCategory.animalWelfare:
        return 'How the animal was housed, handled and slaughtered. “Humane” has no single federal definition, so it helps to see whether a certifier is named.';
      case FATCategory.medicine:
        return 'Whether antibiotics or other medicines were used in raising the animal.';
      case FATCategory.hormones:
        return 'Whether added hormones were used in raising the animal.';
      case FATCategory.qualityPalatability:
        return 'Details about eating quality, such as a USDA grade (Prime, Choice or Select) or aging, and what was added to the meat, such as water, solutions, binders and other ingredients.';
      case FATCategory.organic:
        return 'Whether the product is certified under the USDA organic program, which sets rules for feed and production practices.';
      case FATCategory.supplyChainIntermediary:
        return 'The operations between the farm where the animal was born and the plant where it was slaughtered, such as feedlots and contract growers. They rarely appear on a label.';
    }
  }
}

extension SeafoodCategoryMeaning on SeafoodCategory {
  String get meaning {
    switch (this) {
      case SeafoodCategory.regulatoryRequiredLanguage:
        return 'The basics the law requires on the label. Catfish follows USDA rules, including an inspection mark. Other seafood follows FDA rules, including a product name, net quantity, ingredients and allergens.';
      case SeafoodCategory.speciesIdentity:
        return 'Which fish or shellfish this is. FAT compares the name on the label with the FDA Seafood List; a photo cannot confirm the species.';
      case SeafoodCategory.strainVariety:
        return 'For farmed seafood, the specific strain, such as channel catfish. For wild seafood, the stock or population it came from.';
      case SeafoodCategory.countryOrigin:
        return 'The country where the seafood was harvested or produced.';
      case SeafoodCategory.farmVesselFishery:
        return 'The farm that raised it, or the vessel and fishery that caught it.';
      case SeafoodCategory.ageAtHarvest:
        return 'For farmed seafood, how long it was grown. For wild seafood, the harvest date or season.';
      case SeafoodCategory.processor:
        return 'Who processed or packed it. Catfish carries a USDA establishment number. Other seafood names a manufacturer, packer or distributor and its place of business.';
      case SeafoodCategory.who:
        return 'The legal owner and any parent company behind the product.';
      case SeafoodCategory.brand:
        return 'The name the product is sold under. A brand is often owned by a larger company.';
      case SeafoodCategory.productionMethodFeed:
        return 'Whether it was wild-caught or farm-raised, and how: the fishing gear, or the farming system and feed.';
      case SeafoodCategory.animalWelfare:
        return 'How farmed fish were stocked, transported and slaughtered, or how wild fish were handled when caught.';
      case SeafoodCategory.medicineAntibioticsChemicals:
        return 'Whether antibiotics or other treatments were used.';
      case SeafoodCategory.hormones:
        return 'Whether hormones or growth promotants were used, where that is relevant to the species.';
      case SeafoodCategory.qualityHandling:
        return 'Whether it is fresh, frozen or previously frozen, and details such as grade, size, ice glaze or added water.';
      case SeafoodCategory.organic:
        return 'Whether an organic or comparable certification is named, or a seafood certification such as MSC, ASC or BAP.';
      case SeafoodCategory.supplyChainIntermediary:
        return 'The businesses between the farm or vessel and the processor, such as importers and distributors.';
    }
  }
}

class CategoryMeaning {
  CategoryMeaning._();

  static const String addedHeading = 'Added by FAT';

  /// Where the bold line at the top of a category comes from. FAT looks the
  /// owner up; a "Not applicable" line is FAT's own explanation.
  static String valueSource(DisclosureDisplayStatus status,
      {required bool isOwner}) {
    if (status == DisclosureDisplayStatus.notApplicable) {
      return 'Why it does not apply';
    }
    if (isOwner &&
        (status == DisclosureDisplayStatus.fullyDisclosed ||
            status == DisclosureDisplayStatus.partiallyDisclosed)) {
      return 'From FAT’s brand list or public records';
    }
    return 'From the label';
  }

  static const String categoryHeading = 'What this category means';
  static const String resultHeading = 'What this result means';

  /// Owner names come from FAT's brand list or the plant's public record, so
  /// the usual "The label states this" would be untrue.
  static const String ownerMatched =
      'FAT matched the brand or establishment number to this company. The label itself may not name it.';
  static const String qualityNotDisclosed =
      'FAT found no quality claim, such as a grade or freshness, on the label. Any water, additives or other ingredients it found are listed below.';
  static const String notApplicable =
      'FAT leaves this category out of the count of examined categories, for the reason given above.';
  static const String brandMatched =
      'Words on the label match this brand on FAT’s list.';

  static String result(DisclosureDisplayStatus status, FATCategory category) =>
      _text(status,
          isOwner: category == FATCategory.who,
          isBrand: category == FATCategory.brand,
          isQuality: category == FATCategory.qualityPalatability);

  static String seafoodResult(
          DisclosureDisplayStatus status, SeafoodCategory category) =>
      _text(status,
          isOwner: category == SeafoodCategory.who,
          isBrand: category == SeafoodCategory.brand,
          isQuality: category == SeafoodCategory.qualityHandling);

  static String _text(DisclosureDisplayStatus status,
      {required bool isOwner,
      required bool isBrand,
      required bool isQuality}) {
    if (status == DisclosureDisplayStatus.fullyDisclosed) {
      if (isOwner) return ownerMatched;
      if (isBrand) return brandMatched;
    }
    // FAT recognizes only brands on its list, so an unmatched brand may well
    // be in the photo.
    if (isBrand &&
        (status == DisclosureDisplayStatus.notDisclosed ||
            status == DisclosureDisplayStatus.notExamined)) {
      return ResultName.brandMissingNote;
    }
    // The card can list additives from the label under this result.
    if (isQuality && status == DisclosureDisplayStatus.notDisclosed) {
      return qualityNotDisclosed;
    }
    // The reasons differ, and the card already gives this one.
    if (status == DisclosureDisplayStatus.notApplicable) return notApplicable;
    return status.explanation;
  }
}
