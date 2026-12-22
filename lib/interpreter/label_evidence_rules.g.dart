// ignore_for_file: prefer_interpolation_to_compose_strings, unnecessary_brace_in_string_interps, prefer_single_quotes
// GENERATED from iOS LabelEvidence.swift by Scripts/swift2dart (rules + sources).
// Edit the Swift file and regenerate; do not hand-edit strings here.
part of 'label_evidence.dart';

class LabelSources {
  LabelSources._();
  static const cfr317_2 = LabelSource(
    title:
        "9 CFR 317.2 — Labels: definition; required features (added solutions)",
    url: "https://www.ecfr.gov/current/title-9/part-317/section-317.2",
  );
  static const cfr441_10 = LabelSource(
    title: "9 CFR 441.10 — Retained water",
    url:
        "https://www.ecfr.gov/current/title-9/chapter-III/subchapter-E/part-441/section-441.10",
  );
  static const cfr424_21 = LabelSource(
    title: "9 CFR 424.21 — Use of food ingredients and sources of radiation",
    url:
        "https://www.ecfr.gov/current/title-9/chapter-III/subchapter-E/part-424/subpart-C/section-424.21",
  );
  static const cfr424_22 = LabelSource(
    title: "9 CFR 424.22 — Certain other permitted uses (nitrite and nitrate)",
    url:
        "https://www.ecfr.gov/current/title-9/chapter-III/subchapter-E/part-424/subpart-C/section-424.22",
  );
  static const cfr317_17 = LabelSource(
    title: "9 CFR 317.17 — “Uncured” and “no nitrates or nitrites added”",
    url:
        "https://www.ecfr.gov/current/title-9/chapter-III/subchapter-A/part-317/subpart-A/section-317.17",
  );
  static const cfr381_173 = LabelSource(
    title: "9 CFR 381.173 — Mechanically separated poultry",
    url:
        "https://www.ecfr.gov/current/title-9/chapter-III/subchapter-A/part-381/subpart-P/section-381.173",
  );
  static const cfr319_5 = LabelSource(
    title: "9 CFR 319.5 — Mechanically separated (species)",
    url: "https://www.ecfr.gov/current/title-9/part-319/section-319.5",
  );
  static const cfr101_100 = LabelSource(
    title:
        "21 CFR 101.100 — Food; exemptions from labeling (sulfites ≥ 10 ppm must be declared)",
    url:
        "https://www.ecfr.gov/current/title-21/chapter-I/subchapter-B/part-101/subpart-G/section-101.100",
  );
  static const cfr182_6810 = LabelSource(
    title: "21 CFR 182.6810 — Sodium tripolyphosphate (GRAS)",
    url:
        "https://www.ecfr.gov/current/title-21/chapter-I/subchapter-B/part-182/subpart-G/section-182.6810",
  );
  static const cfr101_105 = LabelSource(
    title: "21 CFR 101.105 — Declaration of net quantity of contents",
    url: "https://www.ecfr.gov/current/title-21/part-101/section-101.105",
  );
  static const cfr101_22 = LabelSource(
    title:
        "21 CFR 101.22 — Spices, flavorings, colorings and chemical preservatives",
    url: "https://www.ecfr.gov/current/title-21/part-101/section-101.22",
  );
  static const fsis7120 = LabelSource(
    title:
        "USDA Food Safety and Inspection Service Directive 7120.1 — Safe and suitable ingredients used in meat, poultry and egg products",
    url: "https://www.fsis.usda.gov/policy/fsis-directives/7120.1",
  );
  static const fdaSeafoodHazards = LabelSource(
    title: "FDA — Fish and Fishery Products Hazards and Controls Guidance",
    url:
        "https://www.fda.gov/food/seafood-guidance-documents-regulatory-information/fish-and-fishery-products-hazards-and-controls",
  );
  static const fdaPlantBased = LabelSource(
    title:
        "FDA draft guidance — Labeling of Plant-Based Alternatives to Animal-Derived Foods (2025)",
    url:
        "https://www.fda.gov/regulatory-information/search-fda-guidance-documents/draft-guidance-industry-labeling-plant-based-alternatives-animal-derived-foods",
  );
  static const fdaCultured = LabelSource(
    title: "FDA — Human Food Made with Cultured Animal Cells",
    url:
        "https://www.fda.gov/food/food-ingredients-packaging/human-food-made-cultured-animal-cells",
  );
}

final List<LabelEvidenceRule> labelEvidenceRules = [
  // ── Processing ──────────────────────────────────────────────────────
  LabelEvidenceRule(
    id: "transglutaminase",
    group: LabelFindingGroup.processing,
    title: "Binding enzyme (transglutaminase / “TG”)",
    patterns: [
      w("transglutaminase"),
      w("tg enzyme"),
      w("meat glue"),
      "thrombin",
      "fibrinogen",
      w("binding enzymes?"),
      w("binder enzymes?"),
    ],
    meaning:
        "An enzyme that links proteins together so separate pieces of meat, poultry or fish hold together as one piece. Federal policy treats it as a binder: a product bound this way must say “formed” or “reformed” in its name and list the enzyme in the ingredient statement.",
    cannotEstablish:
        "How many pieces were joined, what cuts or trimmings they were, or whether they came from one animal. The label alone can’t confirm the enzyme amount.",
    source: LabelSources.fsis7120,
  ),

  LabelEvidenceRule(
    id: "reformed",
    group: LabelFindingGroup.processing,
    title: "Reformed",
    patterns: [w("re formed"), "reformed"],
    meaning:
        "The label says this product was reformed: meat was broken down (chopped, flaked or ground) and then pressed or bound back into a shape, such as a roast, log or patty.",
    cannotEstablish:
        "What size the original pieces were, which cuts or trimmings were used, or what binder was used unless one is named in the ingredients.",
    source: LabelSources.fsis7120,
  ),

  LabelEvidenceRule(
    id: "reconstructed",
    group: LabelFindingGroup.processing,
    title: "Reconstructed / restructured",
    patterns: ["reconstructed", "restructured"],
    meaning:
        "The label says this product was reconstructed (restructured): smaller pieces or trimmings were combined and shaped to look and slice like a single whole cut.",
    cannotEstablish:
        "Which cuts went in, how many animals they came from, or what binder was used unless one is named in the ingredients.",
    source: LabelSources.fsis7120,
  ),

  LabelEvidenceRule(
    id: "formed",
    group: LabelFindingGroup.processing,
    title: "Formed",
    patterns: [
      w("chopped and formed"),
      w("sectioned and formed"),
      w("chunked and formed"),
      w("ground and formed"),
      w("flaked and formed"),
      "formed",
    ],
    meaning:
        "The label says this product was formed: pieces or chopped meat were shaped together into a uniform product (a nugget, patty, log or loaf). Federal labeling policy uses this word for products made by joining pieces into one shape.",
    cannotEstablish:
        "The size or source of the original pieces, or what binder (if any) holds them unless it is named in the ingredients. FAT never infers forming from a product’s shape — only from the words on the label.",
    source: LabelSources.fsis7120,
  ),

  LabelEvidenceRule(
    id: "mechanicallySeparated",
    group: LabelFindingGroup.processing,
    title: "Mechanically separated meat or poultry",
    patterns: [
      w("mechanically separated") +
          "[\\s${dashes}]+(?:chicken|turkey|poultry|pork|beef|meat)",
    ],
    meaning:
        "Meat recovered by pushing bones with attached meat through a sieve under pressure, producing a paste-like product. It must be named this way in the ingredient statement.",
    cannotEstablish:
        "How much of the product it makes up. Mechanically separated beef is not permitted for food in the U.S.; the label term covers poultry and pork.",
    source: LabelSources.cfr381_173,
  ),

  // ── Water & solutions ───────────────────────────────────────────────
  LabelEvidenceRule(
    id: "addedSolution",
    group: LabelFindingGroup.waterSolution,
    title: "Added solution",
    patterns: [
      w("contains up to") +
          "[\\s${dashes}]*\\d+(?:\\.\\d+)?[\\s]*%[\\s${dashes}]*(?:of[\\s${dashes}]+)?(?:an?[\\s${dashes}]+)?(?:\\w+[\\s${dashes}]+){0,2}(?:solution|marinade|broth)",
      w("contains") +
          "[\\s${dashes}]+\\d+(?:\\.\\d+)?[\\s]*%[\\s${dashes}]*(?:of[\\s${dashes}]+)?(?:an?[\\s${dashes}]+)?(?:\\w+[\\s${dashes}]+){0,2}(?:solution|marinade|broth)",
      "\\d+(?:\\.\\d+)?[\\s]*%[\\s${dashes}]+(?:\\w+[\\s${dashes}]+){0,2}solution",
      w("enhanced with"),
      w("injected with"),
      w("self basting"),
      w("self basted"),
    ],
    quotesSentence: true,
    meaning:
        "A liquid — usually water with salt, phosphates and flavorings — was injected into or tumbled with the meat. The percentage is the most the solution can add to the raw product’s weight, so that share of what you pay for is the solution, not meat. Federal rules require the statement and the percentage in the product name.",
    cannotEstablish:
        "The exact amount in this package (the figure is a maximum), the weight of the meat before the solution was added, or how the product was raised.",
    source: LabelSources.cfr317_2,
  ),

  LabelEvidenceRule(
    id: "retainedWater",
    group: LabelFindingGroup.waterSolution,
    title: "Retained water",
    patterns: [
      w("retained water"),
      w("water retained"),
      w("retains up to"),
      w("up to") +
          "[\\s]*\\d+(?:\\.\\d+)?[\\s]*%[\\s${dashes}]+" +
          w("retained"),
    ],
    quotesSentence: true,
    meaning:
        "Water the meat or poultry absorbed during processing — usually while being chilled or washed — rather than water deliberately added as an ingredient. Federal rules allow it only when it is an unavoidable result of a food-safety step, and then require the label to state the maximum percentage.",
    cannotEstablish:
        "How much water this package actually holds (the figure is a maximum) or how it was chilled.",
    source: LabelSources.cfr441_10,
  ),

  LabelEvidenceRule(
    id: "iceGlaze",
    group: LabelFindingGroup.waterSolution,
    title: "Ice glaze",
    patterns: [
      w("ice glaze"),
      w("ice glazed"),
      w("protective glaze"),
      w("protective ice glaze"),
      w("water glaze"),
      w("glazed with water"),
      w("glazed with ice"),
      "(?:net[\\s${dashes}]+(?:weight|wt\\.?)|weight)[\\s${dashes}]+(?:excludes|does[\\s${dashes}]+not[\\s${dashes}]+include)[\\s${dashes}]+(?:the[\\s${dashes}]+)?glaze",
    ],
    quotesSentence: true,
    seafoodOnly: true,
    meaning:
        "A thin coat of ice frozen onto seafood to protect it from freezer burn. It is not an ingredient. Under federal net-quantity rules the stated net weight should be the seafood itself, without the glaze.",
    cannotEstablish:
        "How thick the glaze is or whether the net weight correctly excludes it — that takes weighing the thawed product.",
    source: LabelSources.cfr101_105,
  ),

  LabelEvidenceRule(
    id: "addedWater",
    group: LabelFindingGroup.waterSolution,
    title: "Added water",
    patterns: [
      w("added water"),
      w("water added"),
      w("with water added"),
      w("contains water"),
      w("water product"),
    ],
    quotesSentence: true,
    meaning:
        "The label discloses that water was added to the product. On meat and poultry, water is often part of a brine or added solution; on seafood it may come from a soak.",
    cannotEstablish:
        "How much water was added unless a percentage is printed, or how much stays in after cooking.",
    source: LabelSources.cfr317_2,
  ),

  LabelEvidenceRule(
    id: "waterIngredient",
    group: LabelFindingGroup.waterSolution,
    title: "Water (ingredient)",
    patterns: ["water(?![\\s${dashes}]*(?:chestnuts?|cress|melon))"],
    ingredientScopeOnly: true,
    meaning:
        "Water is listed as an ingredient. Ingredients are listed by weight, most to least, so its position shows roughly how much is in the recipe compared with the other ingredients.",
    cannotEstablish: "The exact amount, unless the label prints a percentage.",
    source: LabelSources.cfr424_21,
  ),

  // ── Additives ───────────────────────────────────────────────────────
  LabelEvidenceRule(
    id: "stpp",
    group: LabelFindingGroup.additive,
    title: "Sodium tripolyphosphate (STPP)",
    patterns: [
      w("sodium tripolyphosphate"),
      w("sodium tri polyphosphate"),
      "stpp",
      "tripolyphosphate",
    ],
    meaning:
        "A phosphate salt that helps meat and seafood hold on to water, keeping it moist and reducing drip loss. In seafood, a phosphate soak can also add water weight. FDA lists it as generally recognized as safe; in meat and poultry, federal rules cap phosphates at 0.5% of the product.",
    cannotEstablish:
        "How much water the treatment added to this package, or the phosphate amount.",
    source: LabelSources.cfr182_6810,
  ),

  LabelEvidenceRule(
    id: "phosphates",
    group: LabelFindingGroup.additive,
    title: "Sodium / potassium phosphates",
    patterns: [
      "(?:(?:mono|di|tri|tetra)?sodium|(?:mono|di|tri|tetra)?potassium)[\\s${dashes}]+(?:acid[\\s${dashes}]+)?(?:pyro|hexameta|poly)?phosphates?",
      "phosphates?",
    ],
    meaning:
        "Phosphate salts help meat, poultry and seafood hold water and stay tender, and help a brine or added solution stay in the product. Federal rules cap phosphates in meat and poultry at 0.5% of the product.",
    cannotEstablish:
        "The amount used, or how much water it helped the product keep.",
    source: LabelSources.cfr424_21,
  ),

  LabelEvidenceRule(
    id: "salt",
    group: LabelFindingGroup.additive,
    title: "Salt",
    patterns: [
      w("sea salt"),
      w("kosher salt"),
      w("sodium chloride"),
      w("salt added"),
      "salt",
    ],
    ingredientScopeOnly: true,
    meaning:
        "Salt seasons the product and, together with phosphates, helps meat hold water. It adds sodium; the Nutrition Facts panel gives the amount per serving.",
    cannotEstablish:
        "The amount of salt, which the Nutrition Facts sodium line reflects only in part (other ingredients also contain sodium).",
    source: LabelSources.cfr424_21,
  ),

  LabelEvidenceRule(
    id: "nitrite",
    group: LabelFindingGroup.additive,
    title: "Curing agent (nitrite / nitrate)",
    patterns: [
      "(?:sodium|potassium)[\\s${dashes}]+nitri?a?tes?",
      "nitrites?",
      "nitrates?",
    ],
    meaning:
        "Nitrite (or nitrate, which turns into nitrite) cures meat: it gives ham, bacon and hot dogs their pink color and cured flavor and holds back the bacteria that cause botulism. Federal rules set the amounts that may be used.",
    cannotEstablish: "How much remains in the finished product.",
    source: LabelSources.cfr424_22,
  ),

  LabelEvidenceRule(
    id: "naturalCure",
    group: LabelFindingGroup.additive,
    title: "Vegetable-based curing (celery powder & similar)",
    patterns: [
      w("cultured celery"),
      w("celery juice powder"),
      w("celery powder"),
      w("celery juice"),
      w("cherry powder"),
      w("swiss chard powder"),
      w("beet powder"),
      "uncured",
    ],
    meaning:
        "Celery and some other vegetable powders are naturally high in nitrate, which converts to nitrite and cures the meat much as added nitrite does. Federal rules require meat cured this way to be labeled “uncured” with “no nitrates or nitrites added except those naturally occurring in” the named ingredient.",
    cannotEstablish:
        "How much nitrite formed in the product. “Uncured” describes the source of the cure, not its absence.",
    source: LabelSources.cfr317_17,
  ),

  LabelEvidenceRule(
    id: "cureAccelerator",
    group: LabelFindingGroup.additive,
    title: "Cure accelerator (erythorbate / ascorbate)",
    patterns: [
      w("sodium erythorbate"),
      w("erythorbic acid"),
      w("sodium ascorbate"),
    ],
    meaning:
        "Forms of vitamin C used with curing agents to speed curing and hold the cured pink color.",
    cannotEstablish: "The amount used.",
    source: LabelSources.cfr424_21,
  ),

  LabelEvidenceRule(
    id: "antimicrobial",
    group: LabelFindingGroup.additive,
    title: "Preservative (antimicrobial)",
    patterns: [
      w("sodium lactate"),
      w("potassium lactate"),
      w("sodium diacetate"),
      w("sodium acetate"),
      w("potassium acetate"),
      w("buffered vinegar"),
      w("vinegar powder"),
      w("cultured dextrose"),
      w("cultured sugar"),
      w("sodium benzoate"),
      w("potassium sorbate"),
      w("lauric arginate"),
      "preservatives?",
    ],
    meaning:
        "Ingredients added to slow the growth of spoilage and disease-causing bacteria, such as Listeria in ready-to-eat meats, extending shelf life.",
    cannotEstablish:
        "The amount used, or how the product was handled before or after packaging.",
    source: LabelSources.cfr424_21,
  ),

  LabelEvidenceRule(
    id: "antioxidant",
    group: LabelFindingGroup.additive,
    title: "Antioxidant (protects flavor and color)",
    patterns: [
      "bha",
      "bht",
      "tbhq",
      w("propyl gallate"),
      w("rosemary extract"),
      w("extractives? of rosemary"),
      w("mixed tocopherols"),
      "tocopherols?",
    ],
    meaning:
        "Ingredients that slow fats from turning rancid and help keep color, protecting flavor during storage.",
    cannotEstablish: "The amount used.",
    source: LabelSources.cfr424_21,
  ),

  LabelEvidenceRule(
    id: "sulfites",
    group: LabelFindingGroup.additive,
    title: "Sulfites",
    patterns: [
      w("sodium metabisulfite"),
      w("sodium bisulfite"),
      w("sodium sulfite"),
      w("potassium metabisulfite"),
      w("sulfur dioxide"),
      "sulfites?",
      "sulphites?",
      "bisulfites?",
    ],
    meaning:
        "Sulfites prevent discoloration — on shrimp they stop “black spot.” Some people are sensitive to sulfites, which is why FDA requires them to be declared when present at 10 parts per million or more.",
    cannotEstablish: "The amount present.",
    source: LabelSources.cfr101_100,
  ),

  LabelEvidenceRule(
    id: "carbonMonoxide",
    group: LabelFindingGroup.additive,
    title: "Carbon monoxide / “tasteless smoke” treatment",
    patterns: [
      w("carbon monoxide"),
      w("treated with co") + "\\b",
      w("tasteless smoke"),
      w("filtered wood smoke"),
      w("filtered smoke"),
    ],
    meaning:
        "Fish such as tuna and tilapia can be treated with carbon monoxide or filtered “tasteless” smoke to keep a fresh red or pink color. The color then stays even as the fish ages, so color alone no longer shows freshness. This label discloses the treatment.",
    cannotEstablish: "When the fish was caught or how long it was stored.",
    source: LabelSources.fdaSeafoodHazards,
  ),

  LabelEvidenceRule(
    id: "binder",
    group: LabelFindingGroup.additive,
    title: "Binder / filler",
    patterns: [
      "carrageenan",
      w("modified food starch"),
      w("modified corn starch"),
      w("modified potato starch"),
      w("modified tapioca starch"),
      w("potato starch"),
      w("food starch"),
      "methylcellulose",
      w("sodium caseinate"),
      w("nonfat dry milk"),
      w("dried milk"),
      w("xanthan gum"),
      w("konjac"),
      "binders?",
    ],
    meaning:
        "Ingredients that help hold moisture and keep a product together, or add bulk. They are permitted in specific products within federal limits.",
    cannotEstablish: "How much of the product the binder makes up.",
    source: LabelSources.fsis7120,
  ),

  // ── Proteins ────────────────────────────────────────────────────────
  LabelEvidenceRule(
    id: "plantProtein",
    group: LabelFindingGroup.protein,
    title: "Plant protein",
    patterns: [
      w("soy protein isolate"),
      w("isolated soy protein"),
      w("soy protein concentrate"),
      w("textured vegetable protein"),
      w("textured soy protein"),
      w("textured wheat protein"),
      w("textured pea protein"),
      w("soy protein"),
      w("pea protein"),
      w("wheat gluten"),
      w("wheat protein"),
      w("fava bean protein"),
      w("faba bean protein"),
      w("mung bean protein"),
      w("chickpea protein"),
      w("potato protein"),
      w("rice protein"),
      w("canola protein"),
      w("sunflower protein"),
      "tvp",
      "tofu",
      "tempeh",
      "seitan",
    ],
    meaning:
        "A protein from soybeans, peas, wheat or other plants. In a meat product, a small amount binds and extends the meat; in a plant-based alternative, it is the main protein.",
    cannotEstablish:
        "How much of the product it is, unless a percentage is printed.",
    source: LabelSources.fdaPlantBased,
  ),

  LabelEvidenceRule(
    id: "alternativeProtein",
    group: LabelFindingGroup.protein,
    title: "Alternative protein",
    patterns: [
      "mycoprotein",
      w("fungal protein"),
      w("fungi protein"),
      w("mycelium"),
      w("precision fermentation"),
      w("fermentation derived"),
      w("animal free"),
      w("cricket powder"),
      w("cricket flour"),
      w("insect protein"),
      w("algae protein"),
      w("algal protein"),
    ],
    meaning:
        "A protein made from fungi, fermentation, insects or algae rather than from conventional livestock or crops.",
    cannotEstablish:
        "How the protein was produced beyond what is printed, or how much of the product it is.",
    source: LabelSources.fdaPlantBased,
  ),
];
