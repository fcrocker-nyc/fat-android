// Results built from label text the way the Scan screen builds them.

import 'package:fat_app/interpreter/foreign_establishment.dart';
import 'package:fat_app/interpreter/label_interpreter.dart';
import 'package:fat_app/interpreter/prepared_food.dart';
import 'package:fat_app/interpreter/seafood_interpreter.dart';
import 'package:fat_app/models/fat_models.dart';

const pizzaLabel =
    'Pizza\nMade with organic chicken\nIngredients: flour, tomato, cheese, beef, pork, chicken';

FATResult meatResult(String text, {bool wholeLabel = false}) {
  var categories = LabelInterpreter.interpret(text);
  final est = LabelInterpreter.extractEstablishmentNumber(text.toLowerCase());
  final prepared = PreparedFoodDetector.detect(text);
  final usda = prepared.isPrepared &&
      (est != null || PreparedFoodDetector.hasFsisLegend(text));
  if (prepared.isPrepared) {
    categories = PreparedFoodDetector.apply(categories, prepared,
        fsisJurisdiction: usda);
  }
  final foreign = est == null ? ForeignEstablishmentDetector.detect(text) : null;
  final exemption = LabelInterpreter.detectRetailExemption(text);
  return FATResult(
    scannedText: text,
    categories: categories,
    detectedEstablishmentNumber: est,
    estMissing:
        categories[FATCategory.species]?.status == DisclosureStatus.known &&
            est == null &&
            !exemption.isExempt &&
            !prepared.isPrepared &&
            foreign == null,
    retailExempt: exemption.isExempt,
    foreignEstablishment: foreign?.display,
    foreignEstablishmentToken: foreign?.token,
    foreignCountry: foreign?.countryName,
    foreignLookupKeys: foreign?.lookupKeys ?? const [],
    isPreparedFood: prepared.isPrepared,
    preparedFsisJurisdiction: usda,
    wholeLabelPhotographed: wholeLabel,
  );
}

FATResult seafoodResult(String text, {bool wholeLabel = false}) {
  final si = SeafoodInterpreter.interpret(text);
  final prepared = SeafoodPreparedDetector.detect(text);
  return FATResult(
    scannedText: text,
    categories: const {},
    productType: ProductType.seafood,
    seafoodCategories: prepared.isPrepared
        ? SeafoodPreparedDetector.apply(si.categories, prepared,
            processedOriginNote: SeafoodInterpreter.coolNotRequiredProcessed)
        : si.categories,
    isPreparedFood: prepared.isPrepared,
    isSiluriformes: si.isSiluriformes,
    productionMethod: si.productionMethod,
    detectedEstablishmentNumber: si.detectedEstablishmentNumber,
    wholeLabelPhotographed: wholeLabel,
  );
}
