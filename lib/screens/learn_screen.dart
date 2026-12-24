import 'package:flutter/material.dart';
import '../theme/fat_theme.dart';
import 'service_case_schema_screen.dart';
import '../widgets/label_evidence_cards.dart';
import '../interpreter/chicken_breed_welfare.dart';

// ─── Content block model ─────────────────────────────────────────────────────
//
// A topic's detail body is a list of [_Block]s rendered in order. Plain-text
// topics are a single _Para per paragraph; custom topics use the richer blocks
// (headings, bullets, cards, tier rows, tables, etc.) to reproduce the iOS
// custom content views verbatim.

abstract class _Block {
  const _Block();
  Widget build();
}

/// A body paragraph (size 16, fixed wrapping).
class _Para extends _Block {
  final String text;
  final double size;
  final double opacity;
  final bool italic;
  const _Para(this.text, {this.size = 16, this.opacity = 1, this.italic = false});

  @override
  Widget build() => Text(
        text,
        style: TextStyle(
          fontSize: size,
          height: 1.45,
          color: Colors.black.withValues(alpha: opacity),
          fontStyle: italic ? FontStyle.italic : FontStyle.normal,
        ),
      );
}

/// A bold heading (size 18, weight .black by default).
class _Head extends _Block {
  final String text;
  const _Head(this.text);

  @override
  Widget build() => Text(
        text,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
      );
}

/// A secondary label (size 14, bold, secondary color) — e.g. "Source".
class _Label extends _Block {
  final String text;
  const _Label(this.text);

  @override
  Widget build() => Text(
        text,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: FATTheme.textSecondary,
        ),
      );
}

/// A horizontal divider (black 0.2).
class _Rule extends _Block {
  const _Rule();

  @override
  Widget build() => Container(
        height: 1,
        color: const Color(0x33000000),
        margin: const EdgeInsets.symmetric(vertical: 2),
      );
}

/// A bulleted list. Each entry renders "• text".
class _Bullets extends _Block {
  final List<String> items;
  final double size;
  const _Bullets(this.items, {this.size = 15});

  @override
  Widget build() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: items
            .map(
              (t) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('•  ', style: TextStyle(fontSize: 15, height: 1.4)),
                    Expanded(
                      child: Text(t,
                          style: TextStyle(fontSize: size, height: 1.4)),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      );
}

/// A white callout box (white 0.75) containing a heading + child blocks.
class _Box extends _Block {
  final String? heading;
  final double headingSize;
  final List<_Block> children;
  const _Box({this.heading, this.headingSize = 18, required this.children});

  @override
  Widget build() => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (heading != null) ...[
              Text(heading!,
                  style: TextStyle(
                      fontSize: headingSize, fontWeight: FontWeight.w900)),
              const SizedBox(height: 10),
            ],
            for (int i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              children[i].build(),
            ],
          ],
        ),
      );
}

/// A credibility / seafood-credibility tier row: icon, title, description.
class _TierRow extends _Block {
  final IconData icon;
  final Color color;
  final String title;
  final String description;
  const _TierRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.description,
  });

  @override
  Widget build() => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(description,
                    style: const TextStyle(fontSize: 15, height: 1.4)),
              ],
            ),
          ),
        ],
      );
}

/// A welfare-rating tier row: colored circle, title, programs, description.
class _WelfareRatingRow extends _Block {
  final Color color;
  final String title;
  final String programs;
  final String description;
  const _WelfareRatingRow({
    required this.color,
    required this.title,
    required this.programs,
    required this.description,
  });

  @override
  Widget build() => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.25),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text(programs,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: FATTheme.textSecondary)),
                const SizedBox(height: 4),
                Text(description,
                    style: const TextStyle(fontSize: 15, height: 1.4)),
              ],
            ),
          ),
        ],
      );
}

/// A welfare certifier card: name, verdict capsule, detail box.
class _CertifierCard extends _Block {
  final String name;
  final String verdict;
  final String detail;
  const _CertifierCard({
    required this.name,
    required this.verdict,
    required this.detail,
  });

  @override
  Widget build() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: FATTheme.primaryGreen,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(verdict,
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w900)),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: FATTheme.primaryGreen.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(detail,
                style: const TextStyle(fontSize: 15, height: 1.4)),
          ),
        ],
      );
}

/// An ownership table section: title, HHI label, company rows.
class _OwnershipTable extends _Block {
  final String title;
  final String hhi;
  final List<String> rows; // "🇨🇳 Company | Country | ~27%"
  const _OwnershipTable(
      {required this.title, required this.hhi, required this.rows});

  @override
  Widget build() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          const SizedBox(height: 2),
          Text(hhi,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: FATTheme.textSecondary)),
          const SizedBox(height: 8),
          ...rows.map((r) {
            final parts = r.split('|').map((e) => e.trim()).toList();
            final nameFlag = parts.isNotEmpty ? parts[0] : '';
            final origin = parts.length > 1 ? parts[1] : '';
            final share = parts.length > 2 ? parts[2] : '';
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Text(nameFlag,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600)),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(origin,
                        style: const TextStyle(
                            fontSize: 13, color: FATTheme.textSecondary)),
                  ),
                  Text(share,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.bold)),
                ],
              ),
            );
          }),
        ],
      );
}

/// A foreign-owner card: flag + name + country header, detail.
class _OwnerCard extends _Block {
  final String flag;
  final String owner;
  final String country;
  final String detail;
  const _OwnerCard({
    required this.flag,
    required this.owner,
    required this.country,
    required this.detail,
  });

  @override
  Widget build() => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(flag, style: const TextStyle(fontSize: 28)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(owner,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w900)),
                      Text(country,
                          style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: FATTheme.textSecondary)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(detail, style: const TextStyle(fontSize: 15, height: 1.4)),
          ],
        ),
      );
}

/// An HHI threshold row: range chip, label, color dot, description.
class _HhiThresholdRow extends _Block {
  final String range;
  final String label;
  final Color color;
  final String description;
  const _HhiThresholdRow({
    required this.range,
    required this.label,
    required this.color,
    required this.description,
  });

  @override
  Widget build() => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 12,
            height: 12,
            margin: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(range,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w900)),
                    const SizedBox(width: 8),
                    Text(label,
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: color)),
                  ],
                ),
                const SizedBox(height: 2),
                Text(description,
                    style: const TextStyle(fontSize: 15, height: 1.4)),
              ],
            ),
          ),
        ],
      );
}

/// An HHI industry row: industry | score | status (with color).
class _HhiIndustryRow extends _Block {
  final String industry;
  final String score;
  final String status;
  final Color color;
  const _HhiIndustryRow({
    required this.industry,
    required this.score,
    required this.status,
    required this.color,
  });

  @override
  Widget build() => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Text(industry,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w600)),
            ),
            Expanded(
              flex: 2,
              child: Text(score,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.bold)),
            ),
            Expanded(
              flex: 3,
              child: Text(status,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: color)),
            ),
          ],
        ),
      );
}

/// A brand row: "Brand — Parent / Origin" with distinct styling.
class _BrandRow extends _Block {
  final String brand;
  final String parent;
  const _BrandRow({required this.brand, required this.parent});

  @override
  Widget build() => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('•  ', style: TextStyle(fontSize: 15)),
            Expanded(
              child: RichText(
                text: TextSpan(
                  style: const TextStyle(color: Colors.black, height: 1.35),
                  children: [
                    TextSpan(
                        text: '$brand — ',
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600)),
                    TextSpan(
                        text: parent,
                        style: TextStyle(
                            fontSize: 14,
                            color: Colors.black.withValues(alpha: 0.75))),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}

// ─── Data model ──────────────────────────────────────────────────────────────

class _LearnTopic {
  final String title;
  final String subtitle;
  final List<_Block> body;

  /// When set, tapping this topic opens a dedicated custom screen instead of
  /// the generic block-rendered [_LearnDetailScreen]. Used by the Service-Case
  /// Capture Schema topic to reach its verbatim iOS-ported explainer.
  final WidgetBuilder? screenBuilder;
  const _LearnTopic({
    required this.title,
    required this.subtitle,
    required this.body,
    this.screenBuilder,
  });
}

class _LearnSection {
  final String title;
  final List<_LearnTopic> topics;
  const _LearnSection({required this.title, required this.topics});
}

// Convenience: turn a multi-paragraph verbatim string into _Para blocks.
List<_Block> _text(String s) => s
    .split('\n\n')
    .where((p) => p.trim().isNotEmpty)
    .map<_Block>((p) => _Para(p))
    .toList();

// ─── Sections & Topics ───────────────────────────────────────────────────────

final List<_LearnSection> _sections = <_LearnSection>[
  // ════════════ SECTION 1 ════════════
  _LearnSection(
    title: 'How FAT Reads a Label',
    topics: [
      // 1.1
      _LearnTopic(
        title: 'The Three Steps of a FAT Read',
        subtitle: 'Disclosure → Credibility → Entity Facts',
        body: _text(
            'A FAT read is built in three steps. Each step asks a different question.\n\n'
            'Step 1 — What was disclosed?\n'
            'We read the label and check which transparency categories are present. For meat, there are 16 categories (species, breed, country of origin, farm/ranch, processor, feed, animal welfare, pasture/outdoor access, regenerative/land use, quality, dietary attributes, medicine, age at slaughter, USDA required language, the establishment number, and supply-chain intermediaries). For seafood, there is a partly overlapping set of 16 categories with seafood-specific additions. Each category gets one of six statuses: Fully disclosed, Partially disclosed, Not disclosed in the sources examined, Not applicable, Not examined, or Conflicting evidence.\n\n'
            'Step 2 — How credible is what was disclosed?\n'
            'Disclosure alone isn\'t proof. A claim can be Third-Party Audited (independently audited on-farm by an organization that is neither the producer nor the regulator), USDA Process Verified Program (a USDA Process Verified Program — or another USDA program that audits or grades the claim, such as USDA grade marks — stands behind the claim; government-backed, but not an independent third-party audit), Producer Affidavit (claims USDA approved on the producer\'s documentation — label approval is not verification; e.g. Grass Fed, Pasture Raised, Free Range, No Antibiotics Ever without a certifier — no on-farm audit), or Unverified Marketing (the words are on the package with no audit and no government label-language approval). The same disclosure can carry very different weight depending on which of those four credibility tiers applies.\n\n'
            'Step 3 — Who is behind this product, and what does the public record say?\n'
            'The label is one source of information. The processor\'s enforcement history, the parent company\'s ownership and concentration in the category, foreign ownership status, recall history, humane-handling violations, pathogen testing results, and HHI for the relevant supply chain are all relevant facts that don\'t appear on the label but do affect what the consumer is actually buying. FAT surfaces these facts when they are available in public records.\n\n'
            'FAT reports how many of the 16 categories a label discloses (Step 1) and how credible those disclosures are (Step 2). Step 3 sits alongside as public-record context — not part of the count. It is a count of what the label tells you, not a grade of the food. Step 3 can flag a product even when its label discloses a lot: a well-disclosed label whose processor has a recent recall, or whose parent corporation holds an HHI-flagged share of the market, is a different consumer story than the same label without that history.'),
      ),
      // 1.2 — custom("scoring") → FATScoringExplanationView (not detailed in spec)
      _LearnTopic(
        title: 'Step 1 — What Is Disclosed',
        subtitle:
            'The 16 categories and the six statuses · meat & poultry deep-dive',
        body: [
          const _Para(
              'Step 1 of a FAT read asks a single question: what did the label actually disclose? FAT reads a meat or poultry label against 16 transparency categories and gives each one of six statuses.'),
          const _Head('The 16 meat & poultry categories'),
          const _Bullets([
            'Species',
            'Breed / genetics',
            'Country of origin',
            'Farm / ranch',
            'Processor (establishment number)',
            'Feed',
            'Animal welfare',
            'Pasture / outdoor access',
            'Regenerative / land use',
            'Quality',
            'Dietary attributes',
            'Medicine / antibiotics',
            'Age at slaughter',
            'USDA required language',
            'Establishment number',
            'Supply-chain intermediaries',
          ]),
          const _Head('The six statuses'),
          const _Bullets([
            'Fully disclosed (green) — the label states this clearly and specifically.',
            'Partially disclosed (amber) — the label says something about this, but leaves out detail.',
            'Not disclosed in the sources examined (red) — the photos were marked as showing the whole label, and this was not on it.',
            'Not applicable (blue) — no U.S. labeling rule asks for this on this kind of product.',
            'Not examined (gray) — the submitted image did not show this. It may be elsewhere on the package. On a category row this reads “Not visible in submitted image”.',
            'Conflicting evidence (purple) — the label and a public record FAT matched to it do not agree.',
          ]),
          const _Head('From statuses to the disclosure read'),
          const _Para(
              'The mix of statuses across the 16 categories is the disclosure read — how many categories the label fully discloses, of those FAT could examine, and how specifically. Combined with the Step 2 credibility of those claims, it tells you how open the brand chose to be. A label that discloses many categories but backs them only with marketing language is a weaker story than a sparser label whose few disclosures are all third-party audited. FAT reports the count and the backing — it does not grade the food.'),
        ],
      ),
      // 1.3 — custom("credibility")
      _LearnTopic(
        title: 'Step 2 — How Credible Is the Disclosure',
        subtitle:
            'Third-Party Audited · USDA Process Verified Program · Producer Affidavit · Unverified Marketing',
        body: [
          const _Para(
              'Step 2 of a FAT read asks how credible the disclosed claim is. Disclosure (Step 1) tells you whether the label addressed a topic at all. Credibility tells you how much weight that claim carries.'),
          const _Para(
              'FAT places every disclosed voluntary claim into one of four credibility tiers, mirroring the canonical model at farmanimaltransparency.com/learn-how-to-read-meat-labels/. Higher tiers carry more score weight.'),
          const _Rule(),
          const _TierRow(
            icon: Icons.verified_user,
            color: FATTheme.successGreen,
            title: 'Third-Party Audited',
            description:
                'Independent on-farm audit by an organization that is neither the producer nor the regulator. Examples: USDA Organic (annual audit by a USDA-accredited certifier), A Greener World (AGW), Certified Humane, Global Animal Partnership, American Grassfed Association, Regenerative Organic Certified. For seafood: MSC, ASC, BAP. Highest score weight.',
          ),
          const _TierRow(
            icon: Icons.verified,
            color: FATTheme.usdaApprovedBlue,
            title: 'USDA Process Verified Program',
            description:
                'A USDA Process Verified Program — or another USDA program that audits or grades the claim, such as USDA grade marks — stands behind the claim. Government-backed, but not an independent third-party audit. Examples: USDA Process Verified Program (PVP, the producer\'s own standard audited by USDA), USDA quality-grade shields (Prime, Choice, Select) determined by USDA graders. USDA label approval alone does not qualify. Strong score weight.',
          ),
          const _TierRow(
            icon: Icons.description_outlined,
            color: FATTheme.fatOrange,
            title: 'Producer Affidavit',
            description:
                'Claims USDA approved on the producer\'s documentation (label approval is not verification): USDA reviewed and approved the wording on the label, backed by the producer\'s affidavit and internal records — no independent on-farm audit. Examples: "Grass Fed," "Pasture Raised," "Free Range," or "No Antibiotics Ever" without a third-party cert mark, "No Hormones Administered" (beef), "Raised using Regenerative Agriculture Practices." Government oversight exists at the label-approval stage only. Moderate score weight.',
          ),
          const _TierRow(
            icon: Icons.info_outline,
            color: FATTheme.fatRed,
            title: 'Unverified Marketing',
            description:
                'Printed on the label with no third-party audit and no government label-language approval. The claim may still be true, but the consumer has no external confirmation. Examples: "Family Farm," "Humanely Raised" (without a certification logo), "All Natural," "Farm Fresh," "Sustainably Sourced." Lowest score weight.',
          ),
          const _Para(
              'Required label basics carry no tier. What USDA requires on the label — the inspection legend and establishment number, the product name and species, and USDA poultry class names such as Broiler, Fryer, Roaster, Capon or Cornish Game Hen (9 CFR 381.170) — is counted when present, but it is a required naming standard, not a verified claim, so it shows without a credibility tier. A class name implies an age range; a stated age or a USDA Process Verified Program claim on the same label still shows its own tier.'),
          const _Rule(),
          const _Head('What FAT Does Not Do'),
          const _Para(
              'FAT does not rate products, endorse brands, or certify claims. It reports what the label says and how that claim is supported. A label with all "Unverified Marketing" badges is not necessarily worse than one with all "Third-Party Audited" badges — it simply means the consumer has less external evidence to rely on.'),
        ],
      ),
      // 1.4
      _LearnTopic(
        title: 'Step 3 — Who Stands Behind the Label',
        subtitle:
            'Processor enforcement · brand owner · parent company · foreign ownership · HHI',
        body: _text(
            'The label is one source of information. The entities behind the label are another. Step 3 surfaces what the public record says about them — a separate panel on the results screen, not part of the disclosure count. Step 3 can flag a product even when its label discloses a lot.\n\n'
            'Processor & enforcement record\n'
            'The processor is identified on the label by establishment number (USDA for meat, poultry, and catfish; FDA for other seafood). FAT pulls the processor\'s public enforcement record from the relevant regulator\'s files: recalls, humane-handling violations, quarterly enforcement actions, Salmonella performance categories, beef pathogen sampling results, chemical-residue findings, and FDA import alerts. A clean record looks different from a record with multiple recent recalls — same brand on the package either way.\n\n'
            'Brand owner & corporate parent\n'
            'Many shelf brands are subsidiary product lines of much larger corporations. Eckrich and Nathan\'s Famous are Smithfield brands. Hillshire Farm and Jimmy Dean are Tyson brands. The brand on the package is what the consumer sees first; the parent corporation is what governs procurement, contract terms, and corporate policy. FAT discloses both.\n\n'
            'Beneficial & foreign ownership\n'
            'WH Group (China) owns Smithfield. JBS and Marfrig (Brazil) own significant U.S. beef capacity. Several leading U.S. seafood brands are foreign-owned. FAT flags foreign ownership when present — neutrally, as a fact, not a verdict.\n\n'
            'Economic concentration & HHI\n'
            'Market concentration in the relevant supply chain is measured by the Herfindahl-Hirschman Index. Highly concentrated supply chains affect price formation, contract terms, and producer leverage even when the label says nothing about them. FAT also surfaces any DOJ or FTC antitrust history involving the parent company.\n\n'
            'Why Step 3 sits alongside the score, not inside it\n'
            'Steps 1 and 2 score the label itself — what it says and how well it\'s backed. Step 3 tells you who\'s making the claim and what their record is. A high A on the label can still come with a problematic Step 3 panel, and a low D can still come from a small, clean operation with a perfect record. Treating these as separate signals is more useful than averaging them into a single number.'),
      ),
    ],
  ),

  // ════════════ PREPARED FOODS ════════════
  _LearnSection(
    title: 'Prepared Foods: When Meat Is One Ingredient',
    topics: [
      // P.1 — moved from the Meat & Poultry section
      _LearnTopic(
        title: 'Prepared & Multi-Ingredient Foods',
        subtitle: 'Stew, pizza, chowder, fish sticks — when meat or seafood is one ingredient among many',
        body: _text(
            'A canned beef stew, a frozen pepperoni pizza, or a chicken noodle soup is not a single-animal product. Scoring it against the per-animal questions — what breed, what farm, what age, what feed — would paint a fully legal product as a transparency failure for answers no regulation ever required it to give. So FAT scans these in a separate Prepared / Multi-Ingredient lane.\n\n'
            'Two regulators, one grocery aisle.\nWhether USDA or FDA governs a prepared food depends on how much meat is in it. Products with enough meat or poultry (roughly 3% raw or 2% cooked, under USDA jurisdiction rules) are USDA-regulated: they carry the round inspection legend and an establishment number, like any package of meat. Below those thresholds — many frozen pizzas, soups, and sauces — the product is FDA-regulated and legally carries neither mark. The same shelf holds both, and nothing on the front of the package says which is which.\n\n'
            'Where the terms and thresholds come from.\n“Prepared / Multi-Ingredient” is FAT’s consumer-facing name, not a legal term. The law’s own term for the USDA branch is “meat food product” — defined in the Federal Meat Inspection Act (21 U.S.C. 601(j)) as any food made wholly or in part from meat, EXCEPT products containing meat “only in a relatively small proportion,” as USDA prescribes. Poultry runs under a different statute entirely: the Poultry Products Inspection Act defines “poultry product” at 21 U.S.C. 453(f). The working thresholds — generally, less than 3% raw or less than 2% cooked meat or poultry puts a product on the FDA side — come from USDA’s implementing definitions (9 CFR 301.2) and USDA’s published jurisdiction policy (the USDA Food Standards and Labeling Policy Book). FAT does not use “meat food product” as the lane name because it would be wrong for half the lane: a below-threshold pizza or soup is, by definition, NOT a meat food product — it is an FDA food — and chicken soup is a “poultry product” under a separate act.\n\n'
            'The establishment number names the assembler.\nOn a prepared food under USDA jurisdiction, the EST number identifies the processing plant that assembled the product — the cannery, the pizza processing plant — not the slaughterhouse of the meat inside. Upstream sourcing is not disclosed on the label, and no rule requires it to be. FAT still runs its processor, OSHA, and EPA lookups against that assembler EST, because the assembler’s own record is real information.\n\n'
            'What FAT does with it.\nSpecies is read as a list of every meat, poultry, or seafood ingredient named — “Contains: Beef, Pork” — instead of forcing one animal. The per-animal categories (breed, farm, age at slaughter, feed, welfare, medicine, hormones, supply-chain intermediaries) are marked “not applicable” in blue and set aside from the disclosed count: the gap belongs to the regulatory design, not the brand. When no legend or EST number is found on a prepared food, FAT infers FDA jurisdiction — labels don’t state the meat percentage, so this is an inference, and the legend may simply be on a panel that wasn’t scanned. The missing marks are shown as “not applicable” rather than counted as a violation. And anything the brand voluntarily discloses (“made with organic chicken”) still counts and still earns its credibility tier.\n\n'
            'Seafood ingredients: chowder, crab cakes, fish sticks.\nPrepared seafood gets the same treatment. FDA regulates it (catfish products are the exception — USDA inspects those). Because it is a processed food, seafood country-of-origin labeling doesn’t apply (7 CFR Part 60), and no rule requires the maker to say whether the fish or shellfish was wild or farmed, which vessel or farm it came from, or how it was raised. FAT lists every fish and shellfish named — “Contains: Clam”, “Contains: Pollock” — and, when the label is silent on them, marks strain, vessel or farm, harvest timing, wild-or-farmed and feed, welfare, medicine, hormones, supply-chain intermediaries and country of origin “not applicable” in blue rather than missing. One federal rule does reach the label: fish and crustacean shellfish (shrimp, crab, lobster) must be named by species in the allergen statement (21 U.S.C. 343(w)). Mollusks such as clams, oysters and scallops are not covered by that rule. A voluntary “wild-caught Alaska pollock” or an MSC label still counts and still earns its credibility tier.\n\n'
            'The bigger point.\nFor whole cuts of meat, labeling rules require at least a species name, an inspection legend, and an establishment number. For the meat inside a prepared food, the required disclosure is essentially zero — no breed, no origin, no farm, no age, no feed, no welfare claim, not even which slaughterhouse it came from. The most processed products on the shelf carry the least information about the animals in them. FAT’s job here is to show that floor accurately — as the regulatory gap it is — rather than blame any single brand for it.\n\n'
            'The next topic, What a prepared-food scan shows you, walks through the results line by line.'),
      ),
      // P.2
      _LearnTopic(
        title: 'What a prepared-food scan shows you',
        subtitle: 'The ingredient line, the not-applicable count, and what still counts',
        body: _text(
            'When FAT reads a label as a prepared food, the results look a little different from a package of steak. Here is what you will see.\n\n'
            'The ingredient statement line.\nOn a meat or poultry prepared food, the card opens with a line about the ingredient list. If FAT read one, it says “Ingredient statement: on the label — lists: beef, pork”, naming each meat, poultry or seafood ingredient it found. If it didn’t, it says “Ingredient statement: not found in the photos (it may be on a panel you didn’t photograph)”. The line is information only. It doesn’t change the count.\n\n'
            'The not-applicable reason.\nCategories that don’t apply show in blue and come out of the count, and the card says how many and why, for example: “8 not applicable — prepared / multi-ingredient food: no U.S. labeling rule requires these details for ingredient meat”. The count then covers only the categories that apply and that FAT could examine, for example “of the 8 categories that apply and were visible in your photo”.\n\n'
            'What is set aside.\nBreed, farm or ranch, age at slaughter, feed, animal welfare, medicine, hormones and supply-chain intermediaries, when the label is silent on them. If the label does say something about one of them, such as “organic chicken”, it still counts.\n\n'
            'What still counts.\nThe USDA required language (Category 1), species, processor, brand, owner, country of origin claims, quality, and organic. Any other voluntary claim on the label still counts and still shows its credibility tier.\n\n'
            'More than one animal.\nSpecies lists every meat, poultry or seafood ingredient FAT finds: “Contains: Beef, Pork, Chicken” on a pepperoni pizza, “Contains: Clam, Pork” on a clam chowder made with bacon.\n\n'
            'USDA or FDA.\nIf the label carries the USDA inspection legend or an establishment number, FAT reads it as a USDA-inspected product. Category 1 and the processor count, and the establishment number is described as the plant that made the product, not the slaughterhouse of the meat inside. If neither mark is found, FAT infers that FDA regulates the product. Labels don’t state how much meat is in them, so this is an inference. Category 1 and the processor are then set aside too (for example, “10 not applicable”), and FAT doesn’t flag a missing establishment number. If the legend is on a panel you didn’t photograph, rescan with that panel included.\n\n'
            'Prepared seafood.\nChowders, crab cakes, fish sticks and similar foods go through the seafood side. FAT lists every fish and shellfish named. When the label is silent on them, it sets aside strain, vessel or farm, harvest timing, wild-or-farmed and feed, welfare, medicine, hormones, supply-chain intermediaries and country of origin. Processed seafood is outside seafood origin labeling, so no origin statement is required. The card counts only the categories that apply and that FAT could examine, and a note near the top explains why. The ingredient statement line appears on meat and poultry prepared foods only.\n\n'
            'No meat at all.\nIf the ingredient list names no meat, poultry or seafood, as on a cheese pizza, FAT doesn’t score the label and says so on the Scan screen.'),
      ),
    ],
  ),

  // ════════════ SECTION 2 ════════════
  _LearnSection(
    title: 'Meat & Poultry: Categories, Enforcement, Ownership',
    topics: [
      // 2.1 — custom("welfare")
      _LearnTopic(
        title: 'Animal Welfare Certification Ratings',
        subtitle: 'What the color-coded ratings mean',
        body: [
          const _Head('The Six Major Third-Party Animal Welfare Certifiers'),
          const _Para(
              'Six organizations dominate third-party animal welfare certification in the United States. Their standards vary enormously — from the most rigorous welfare requirements available to programs that are little better than standard industry practice.'),
          const _CertifierCard(
            name: '1. A Greener World (AGW) — Animal Welfare Approved',
            verdict: 'Strongest standards available',
            detail:
                'Requires continuous outdoor access on pasture or range. No cages, crates, or tethers. Limited exclusively to independent family farms. Prohibits growth hormones and subtherapeutic antibiotics. Physical alterations (beak trimming, tail docking) prohibited or strictly limited. Slaughter facilities audited. Covers the animal\'s entire life from birth through slaughter, including transport. ISO/IEC Guide 17065 accredited. For chicken, the ASPCA\'s ShopKind guide puts AWA in its top tier.',
          ),
          const _CertifierCard(
            name: '2. Certified Humane (HFAC)',
            verdict: 'Strong — but tier matters',
            detail:
                'Three tiers: Base (no cages/crates, enrichments required, but no outdoor access for most species), Free Range (meaningful outdoor access), and Pasture Raised (108 sq ft outdoor space per bird, minimum 6 hours daily). No growth hormones. Antibiotics only for illness. One of only two major certifiers that audit slaughter facilities. For chicken, the ASPCA\'s ShopKind guide lists Certified Humane in its third tier. Key gap: consumers who see "Certified Humane" without a tier modifier should not assume the birds ever went outside.',
          ),
          const _CertifierCard(
            name: '3. Global Animal Partnership (GAP)',
            verdict: 'Tiered — Step 1 dominates retail',
            detail:
                'Five-step program used at Whole Foods. Steps 1–2 require no outdoor access and offer only marginal improvement over industry practice — for chicken, the ASPCA\'s ShopKind guide places Steps 1–3 in its third tier and ranks Step 3 second only with G.A.P.\'s Better Chicken Project label. Steps 3–4 add outdoor and pasture access. Step 5/5+ approaches AWA-level welfare but is virtually unavailable at retail. GAP requires use of audited slaughter facilities but does not conduct its own slaughter audits. Farm Forward resigned from GAP\'s board in 2020, citing concerns that GAP had become "increasingly a marketing scheme functioning to benefit massive corporations." Most products at Whole Foods carry Step 1 or Step 2.',
          ),
          const _CertifierCard(
            name: '4. USDA Certified Organic',
            verdict: 'Improving — new rules by 2029',
            detail:
                'Historically had vague welfare standards that large producers exploited. The 2023 Organic Livestock and Poultry Standards (OLPS) rule adds specific stocking densities, prohibits gestation crates, requires enrichment, and closes the "porch as outdoor space" loophole. The rule took effect January 12, 2024, with general compliance by January 2, 2025; only three poultry provisions, for operations certified before 2024, run to January 2, 2029. For chicken, the ASPCA\'s ShopKind guide lists USDA Organic in its third tier.',
          ),
          const _CertifierCard(
            name: '5. American Humane Certified (AHC)',
            verdict: 'Widely considered weakest major certifier',
            detail:
                'Certifies over 1 billion animals on 8,000+ farms, including Butterball, Foster Farms, and Eggland\'s Best. No outdoor access required for any species. Enrichments "encouraged" but not required. Broiler space requirements only slightly exceed industry standards. Farrowing crates permitted for pigs. Its 2026 broiler audit requires every mandatory pass/fail item, a score of at least 85%, and an approved plan to correct the rest. For chicken, the ASPCA\'s ShopKind guide lists American Humane Certified in its third tier. AHC relies on certification fees from its largest customers, creating a structural disincentive to raise standards.',
          ),
          const _CertifierCard(
            name: '6. One Health Certified (OHC)',
            verdict: 'Industry-created — widely criticized',
            detail:
                'Created by Mountaire Farms, the sixth-largest U.S. poultry producer. Not affiliated with the One Health Commission despite the similar name. Standards largely reflect existing industrial practices. No slaughter auditing required. Farm Forward characterizes it as humanewashing.',
          ),
          const _Para(
              'Also notable: the American Grassfed Association certifies ruminants only (beef, sheep, goats, bison) for 100% grass/forage diet with continuous pasture access and no feedlot confinement. Its welfare scope is narrower than AWA or Certified Humane, but it is a credible standard for the specific claims it makes.',
              size: 15),
          const _Rule(),
          const _Head('How FAT Rates These Programs'),
          const _Para(
              'When FAT detects a welfare certification on a label, it evaluates the program against specific criteria: Does it require outdoor access? Are cages prohibited? Is slaughter audited? Is the certifier independent of the meat industry? Based on these criteria, FAT assigns one of six tiers:'),
          const _WelfareRatingRow(
            color: FATTheme.tierHighest,
            title: 'Highest Welfare',
            programs: 'Animal Welfare Approved (AGW), GAP Step 5/5+',
            description:
                'The strongest standards available. Independently verified, pasture-based, typically limited to family farms. Covers the animal\'s entire life including transport and slaughter.',
          ),
          const _WelfareRatingRow(
            color: FATTheme.tierHigh,
            title: 'High Welfare',
            programs: 'Certified Humane Pasture Raised, GAP Step 4',
            description:
                'Meaningful pasture access with strong oversight. Animals spend significant time outdoors on real vegetation.',
          ),
          const _WelfareRatingRow(
            color: FATTheme.tierMeaningful,
            title: 'Meaningful',
            programs:
                'Certified Humane Free Range, GAP Step 3, USDA Organic, American Grassfed',
            description:
                'Real improvements over industry practice, including outdoor access requirements. Some limitations remain, but these programs deliver on core consumer expectations.',
          ),
          const _WelfareRatingRow(
            color: FATTheme.tierModerate,
            title: 'Moderate',
            programs: 'Certified Humane (base), GAP Step 2',
            description:
                'Prohibits cages and crates, which is a genuine improvement. However, outdoor access is not required. Animals may be raised entirely indoors.',
          ),
          const _WelfareRatingRow(
            color: FATTheme.tierMarginal,
            title: 'Marginal',
            programs:
                'American Humane Certified, GAP Step 1, One Health Certified',
            description:
                'Conditions only marginally better than standard industry practice. Space requirements barely exceed industry norms.',
          ),
          const _WelfareRatingRow(
            color: FATTheme.tierMisleading,
            title: 'Potentially Misleading',
            programs:
                '"Natural," "Humanely Raised" (no cert), "Cage-Free," "Free-Range" (no cert)',
            description:
                'Marketing language with no independent verification. These terms are either undefined by USDA, defined but not verified, or technically true of all products in the category.',
          ),
          const _Rule(),
          const _Head('Key Takeaways for Consumers'),
          const _Bullets([
            'Only two certifiers — AWA and Certified Humane — audit slaughter facilities.',
            'In tiered programs (GAP, Certified Humane), the tier available at retail is almost always the lowest one. Most GAP products at Whole Foods are Step 1 or 2, which do not require outdoor access.',
            '"Certified Humane" without a tier modifier (Free Range or Pasture Raised) does not guarantee the animal went outside.',
            'American Humane Certified covers the most animals but has the weakest standards among major certifiers.',
            'Labels that say "humanely raised" or "cage-free" without an accompanying certification seal have no independent verification behind them.',
          ]),
          const _Rule(),
          const _Head('How to Read the Welfare Claims Section'),
          const _Para(
              'After scanning a label, FAT shows a "Welfare Claims Detected" section with each certification or marketing claim found on the package. Tap any card to expand it and see:'),
          const _Bullets([
            'What the certification actually requires (outdoor access, cage prohibitions, antibiotic restrictions, slaughter auditing)',
            'Key facts about the specific tier or program',
            'What consumers should know — honest context that the label itself does not provide',
          ]),
          const _Rule(),
          const _Head('Why This Matters'),
          const _Para(
              'Consumers consistently report that animal welfare influences their purchasing decisions, but research shows most people cannot distinguish between certifications. Several certified programs do not require outdoor access at all.'),
          const _Para(
              'FAT bridges this gap by showing you what each certification actually delivers, not just what the label implies.'),
          const _Rule(),
          const _Label('Source'),
          const _Para(
              'Welfare certification ratings are based on FAT Research Paper No. 7: Third-Party Animal Welfare Certification Programs — A Comparative Analysis. Full methodology and detailed comparison available at farmanimaltransparency.com.',
              size: 14,
              opacity: 0.6),
        ],
      ),
      // 2.2
      _LearnTopic(
        title: 'Grass-Fed and Grass-Finished Claims',
        subtitle: 'What USDA actually requires — and what it doesn\'t',
        body: _text(
            '"Grass-fed" and "grass-finished" sound similar, but under USDA rules they mean very different things — and the difference is the opposite of what most consumers expect.\n\n'
            'Grass-Fed (the stronger claim):\n'
            'USDA guideline FSIS-GD-2024-0006 (August 2024) states it directly: "[USDA] considers Grass Fed, Grassfed, Grass-Fed and 100% Grass-Fed to be synonymous terms. These claims may be applied to meat and meat product labels derived from cattle that were only (100%) fed forage (e.g., grass) after being weaned from their mother\'s milk. This means such animals are never confined to a feedlot." The guideline adds that "Grass Fed animals cannot be fed grain or grain by-products and must have continuous access to pasture during the growing season until slaughter."\n\n'
            'Note that "100% Grass-Fed" is NOT a stronger claim than "Grass Fed" — USDA treats the four spellings as the same claim.\n\n'
            'Grass-Finished (the weaker claim):\n'
            'The same guideline: "Grass Finished… is not synonymous with Grass Fed. Animals that are Grass Finished can be fed grain, in which case the claim \'Grain Fed, Grass Finished\' would be truthful and not misleading." Only the final finishing phase must be forage, so grain earlier in life is permitted.\n\n'
            'Partial Claims:\n'
            'USDA also permits partial grass-fed claims such as "75% grass-fed" or "90% grass-fed" as long as the percentage is disclosed on the label. These products appear alongside 100% grass-fed products on store shelves with no standardized visual distinction.\n\n'
            'How enforcement works:\n'
            'USDA approves grass-fed labels based on a producer affidavit — a written statement that the feeding practices meet the standard. Most operations are never independently audited. Without a third-party certification, there is no on-farm verification.\n\n'
            'Third-party certifications:\n'
            'Two independent programs audit grass-fed claims on farms:\n\n'
            '• American Grassfed Association (AGA) — Requires 100% forage diet, no feedlot confinement, no antibiotics or hormones, born and raised in the USA. Independent inspection every 15 months.\n\n'
            '• Certified Grassfed by A Greener World (AGW) — Requires 100% forage diet with birth-to-slaughter traceability. Can only be awarded to farms that also hold Animal Welfare Approved certification.\n\n'
            'A third option, USDA Process Verified, is not a standard — the producer defines their own grass-fed protocol and USDA audits compliance with that self-defined standard. Two Process Verified operations may have materially different practices.\n\n'
            'How FAT scores the Feed category:\n'
            'Because USDA defines "Grass Fed" as 100% forage after weaning with no feedlot confinement, a Grass Fed claim earns the Feed category. Weaker or mixed claims do not:\n\n'
            '• Grass Fed / Grassfed / Grass-Fed / 100% Grass-Fed — earns the category (all four are the same claim)\n'
            '• Grass Finished alone — no credit; USDA permits grain earlier in life\n'
            '• "Grain Fed, Grass Finished" or any mixed diet — no credit; grain is disclosed\n'
            '• A disclosed percentage under 100% (e.g. "75% grass fed") — no credit; a partial claim by USDA\'s own terms\n\n'
            'An uncredited claim still appears on your scan with the reason it earned nothing — FAT tells you what the label said and why it does not count.\n\n'
            'The real limitation is verification, not meaning. USDA substantiates a grass-fed claim through documentation reviewed at label approval, not an on-farm audit. That is why certification changes the tier:\n\n'
            '• Claims backed by AGA or AGW certification are flagged as third-party audited\n'
            '• Claims with USDA Process Verified are flagged as producer-defined standards\n'
            '• Claims with no certification are flagged as affidavit only — no independent audit\n'
            '• "Grass-finished" claims trigger a warning explaining that this is the weaker claim under USDA rules\n'
            '• Partial claims display the disclosed percentage\n\n'
            'Source: FAT Research Paper No. 6 — Grass-Fed vs. Grass-Finished: What FSIS Actually Recognizes, and What Consumers Don\'t Know. Full paper available at farmanimaltransparency.org.'),
      ),
      // 2.2b
      _LearnTopic(
        title: 'Air-Chilled vs. Water-Chilled Chicken',
        subtitle: 'Retained water is regulated; "air-chilled" is marketing',
        body: _text(
            'Almost every conventionally processed chicken in the U.S. is treated with an antimicrobial wash before it reaches the package. Two things on the label tell you how, and they carry very different weight.\n\n'
            'Retained water is the regulated fact.\n'
            'Under 9 CFR 441.10, a processing plant may only print a retained-water figure — including "0%" or "no retained water" — if it holds data supporting it. A positive percentage (for example, "up to 4% retained water") means the bird was chilled in a water bath, the step where the wash chemical is added. This is the harder signal, because it is backed by a rule.\n\n'
            '"Air-chilled" is the softer claim.\n'
            'It is voluntary marketing, not audited by anyone. It means the bird skipped the water bath. FAT flags it like any self-reported claim. A useful cross-check: if a label says "air-chilled" and also shows a retained-water percentage, the two conflict — a percentage means water immersion.\n\n'
            'What the evidence says about the wash:\n\n'
            '• Chlorine is the weakest of these washes — in one published comparison, 50 ppm chlorine performed no better than plain water. Peracetic acid and cetylpyridinium chloride outperform it.\n\n'
            '• The chemicals can make lab tests understate contamination. When USDA switched to a neutralizing rinse in 2016, measured Salmonella roughly tripled — the bacteria had been there all along; the sanitizer was killing them inside the test sample.\n\n'
            'Safe to eat.\n'
            'EFSA (EU), a joint FAO/WHO expert meeting, and a New Zealand government review all put dietary exposure to these chemicals far below safety limits. USDA and the EU find no evidence the wash harms the person eating the chicken. FAT\'s concern is disclosure, not danger.\n\n'
            'Not an OSHA violation.\n'
            'Using these sprays is not, in itself, an OSHA violation — there is no OSHA airborne limit for peracetic acid for a processing plant to break. Worker exposure is real but governed only by a voluntary industry guideline: a gap in the rules, not a citation. A processing plant\'s actual safety-enforcement record, if any, is shown separately.\n\n'
            'Two caveats. Every air-chill claim is self-reported and unaudited. And the high end of the retained-water range ("up to 12%") appears in USDA guidance rather than on any package we could find — which is itself telling.\n\n'
            'Source: FAT research paper — The Chemistry That Isn\'t on the Label: Antimicrobial Washes in U.S. Broiler Processing. Full paper at farmanimaltransparency.com/fat-research/.'),
      ),
      // 2.2d — ground beef blending (mirrors iOS "How Ground Beef Is Blended")
      _LearnTopic(
        title: 'How Ground Beef Is Blended',
        subtitle: 'Why a hamburger is a blend, not one animal',
        body: _text(
            'Domestic fed cattle — grain-finished steers and heifers — throw off large volumes of fatty trim from carcass fabrication: roughly 50% lean, 50% fat. Retail and foodservice demand runs leaner, typically 80/20 or leaner. Closing that gap takes very lean trim, usually 90% lean or better, which comes disproportionately from mature cull dairy and beef cows rather than from fed cattle at all.\n\n'
            'The domestic cull-cow supply that would fill that gap is shrinking with the U.S. cattle herd, now at a 75-year low. So a large and growing share of the lean side of the blend is imported — roughly 38.7% of all U.S. ground-beef trim in 2025, versus a ~25% average over the prior two decades — chiefly from Australia, New Zealand, Brazil, Uruguay, and Argentina.\n\n'
            'A packer or grinder — most often one of the "Big Four" (Tyson, JBS, Cargill, National Beef), which together process roughly 80–85% of U.S. fed cattle, or a specialist grinder — blends the fatty domestic trim with lean domestic or imported trim to hit a precise lean-point target, verified by inline DEXA (X-ray) fat scanning as the trim moves down the line.\n\n'
            'What this means for a shopper: no public record traces one retail package back to one animal. Ground beef is structurally a blend of many animals, domestic and often imported, mixed to a target ratio — which is exactly why FAT does not attempt to claim otherwise for this product category. What FAT can confirm is the processing plant that did the blending, shown on the results screen.\n\n'
            'Source: "Lean Beef in America" research briefing v.4, §§1, 3, 5, 6.'),
      ),
      // 2.2e — Product of USA 2026 rule
      _LearnTopic(
        title: '"Product of USA": What Changed in 2026',
        subtitle: 'Why most ground beef now carries no origin claim at all',
        body: _text(
            'Mandatory country-of-origin labeling for beef was repealed by Congress in 2015 after Canada and Mexico threatened over \$1 billion in WTO-authorized retaliatory tariffs. Since then, stating a product\'s origin on a U.S. meat label has been entirely voluntary.\n\n'
            'Effective January 1, 2026, USDA tightened the standard for the voluntary "Product of USA" / "Made in the USA" claim: every animal contributing meat to the product — including any imported trim blended into ground beef — must have been born, raised, slaughtered, and processed entirely in the United States. That closed a loophole that had let imported cattle merely slaughtered or repackaged in the U.S. carry the claim.\n\n'
            'The catch: the rule only governs companies that choose to make the claim. It does not require anyone to disclose origin. So a blended ground-beef product can simply carry no claim at all and face no additional labeling consequence — which is now the norm for most ground beef, not a gap limited to a few packages.\n\n'
            'What the silence means: under the 2026 rule, an unlabeled package is one of exactly two things — fully domestic product where the packer skipped the optional paperwork, or a blend containing imported trim that is legally barred from the claim. Current law gives a shopper no way to tell which from the shelf.\n\n'
            'A bill to reinstate mandatory country-of-origin labeling — the American Beef Labeling Act, S.421 — advanced further than any effort to restore mandatory labeling since the 2015 repeal when the Senate Agriculture Committee adopted its language into the farm bill markup on a bipartisan 17–6 vote in August 2026, according to press reports, though it still faces a Senate floor fight, a House bill that omits it, and eventual trade-challenge risk.\n\n'
            'Source: "Lean Beef in America" research briefing v.4, §§1, 6, 7; National Agricultural Law Center — "USDA Finalizes Voluntary \'Product of USA\' Rule"; Congress.gov, S.421; R-CALF USA and Ag Bull press reports (not yet confirmed in the committee\'s official record).'),
      ),
      // 2.2f — LFTB
      _LearnTopic(
        title: 'Lean Finely Textured Beef (LFTB)',
        subtitle: '"Pink slime" — legal, undisclosed, and inside the "100% beef" claim',
        body: _text(
            'Lean Finely Textured Beef (LFTB), popularly known as "pink slime," is beef fat and connective tissue that has been centrifuged, warmed, and treated with ammonium hydroxide or citric acid to kill pathogens.\n\n'
            'In December 2018, USDA reclassified LFTB as "ground beef" itself rather than a separate additive. That means a package can legitimately be labeled "100% beef" while containing up to 15% LFTB, with no separate disclosure required anywhere on the label.\n\n'
            'Usage collapsed after 2012 media coverage — from roughly 70% of ground beef in March 2012 to about 5% by 2013 — but has partially recovered as beef prices have climbed. BPI, Cargill, and Tyson are the main producers.\n\n'
            'There is no way to detect LFTB content from a label. FAT surfaces this as a standing disclosure gap on every ground-beef scan, not a finding specific to the package in hand — the same way FAT states the USDA baseline on every meat scan.\n\n'
            'Source: "Lean Beef in America" research briefing v.4, §1; USDA 2018 LFTB reclassification.'),
      ),
      // 2.2g — GFW Appendix A (mirrors iOS "Harvest Age, Grind, and Primal Names")
      _LearnTopic(
        title: 'Harvest Age, Grind, and Primal Names',
        subtitle: 'Three things ground-beef labels almost never tell you',
        body: _text(
            'Three attributes materially change what a ground-beef buyer receives — and almost no producer discloses any of them. In FAT\'s national survey of 724 direct-market operations (August 2026), harvest age appears on 9 producer sites (1.2%), grind specification on 2, and only two of the twelve producers selling named-primal grinds state a lean percentage next to the name.\n\n'
            'Harvest age — and why 30 months is a hard line.\n'
            'Grass finishing takes 18 to 30-plus months against roughly 14–18 for grain. A "grass-finished" claim says nothing about where in that range an animal fell, yet a 20-month and a 34-month carcass are different products. Under USDA rules adopted after BSE (9 CFR 310.22), the specified-risk-material list expands sharply at 30 months to include the brain, skull, eyes, spinal cord, vertebral column, and dorsal root ganglia — all of which must be removed and destroyed.\n\n'
            'The practical consequence: a T-bone is a vertebra. From a 30-month-or-older animal, T-bone and porterhouse cannot be produced at all; bone-in ribeye and standing rib roast must have the chine bone removed. Ground beef, boneless steaks, and roasts are unaffected (tail vertebrae are excluded, so oxtail survives too).\n\n'
            'The grade falls as well. USDA maturity is judged physiologically — cartilage ossification along the vertebrae — approximating age as A (≈9–30 months) or B (≈30–42). Select requires A maturity; a Slight-marbling carcass grades Select at A and drops to Standard at B. Slow forage finishing is penalized twice: the loss of premium bone-in cuts, and a grade drop independent of eating quality.\n\n'
            'By contrast, 15% of surveyed producers advertise dry-aging. A carcass that hung 21 days is disclosed; an animal that lived 32 months is not. Both are "aging." Only one is treated as a selling point.\n\n'
            'Grind specification — real, unregulated, unmeasured.\n'
            'Ground-beef texture is set by the grinder-plate hole diameter (from a coarse 3/8" chili grind down to the standard 3/16" commercial hamburger grind) and by single vs. double grinding. Commercial burger is typically double-ground; a coarse single grind produces steakhouse texture. Same meat, materially different product — and it is not a required label element, appears in no USDA reporting, and matters most for lean grass-finished beef, whose fat renders differently.\n\n'
            '"Ground chuck" and "ground sirloin" — narrower than assumed.\n'
            'The USDA rule is real: when a ground product carries a primal name, both the lean and the fat must come only from that primal. What the rule does NOT require is any lean-to-fat ratio — no fat-percentage requirement attaches to the name, only the universal 30%-fat cap. The name guarantees provenance within the carcass, not composition. Surveyed named-primal grinds carried premiums of 6–66% over plain ground from the same animal. Related: "ground beef" may not contain added fat; "hamburger" may. Both cap at 30%.\n\n'
            'None of this is fraud — it is selective disclosure: producers advertise the attributes that flatter (dry-aging, breed, "100% grass-fed") and stay silent on the ones that carry tradeoffs. Unlike most transparency complaints, this one is directly measurable.\n\n'
            'Source: FAT research paper — Harvest Age, Grind Specification, and Named-Primal Grinds. Full paper at farmanimaltransparency.com/fat-research/. Regulatory sources: 9 CFR 310.22; USDA grading standards; Texas A&M Meat Science on USDA primal-name policy.'),
      ),
      // 2.2h — cell-cultivated (lab-grown) meat (mirrors iOS
      // "Is any ground beef lab-grown?")
      _LearnTopic(
        title: "Is any ground beef lab-grown?",
        subtitle: "Cell-cultivated meat and how to check a package",
        body: _text(
            "No. As of October 2026, no cell-cultivated (lab-grown) beef has been cleared for sale in the United States.\n\n"
            "U.S. clearances so far are chicken (UPSIDE Foods, GOOD Meat and Believer Meats, which has since closed), pork fat (Mission Barns) and salmon (Wildtype). Sales have been limited to a few restaurants and promotional retail sales.\n\n"
            'USDA must preapprove the label of any cell-cultivated meat or poultry product. Labels approved so far put "cell-cultivated" in front of the meat name, as in "cell-cultivated chicken."\n\n'
            "Several states, including Montana, Florida, Alabama, Mississippi, Nebraska, Indiana, Texas and South Dakota, ban or restrict its sale. See “Cultivated meat: state-by-state rules” for every state, with dates, court cases and official sources.\n\n"
            'How to check a package: real ground beef carries the USDA inspection mark and an establishment (EST) number. Scan it, and FAT names the processing plant that produced it. If a label ever says "cell-cultivated," the scan will tell you.\n\n'
            "Videos claiming that store-brand ground beef is secretly lab-grown are false. Many are AI-generated.\n\n"
            "Source: FAT research paper — Is My Ground Beef Lab-Grown? How to Check in 10 Seconds (Hamburger Research Series). Full paper at farmanimaltransparency.com/is-my-ground-beef-lab-grown/"),
      ),
      // Dec 2026 — label evidence, formed meat, product identity and the
      // state cultivated-meat lookup (mirrors iOS LearnView).
      _LearnTopic(
        title: 'Cultivated meat: state-by-state rules',
        subtitle:
            'Bans, moratoriums, labeling rules, court cases and sources for all 50 states and DC',
        screenBuilder: (_) => const CultivatedStatesScreen(),
        body: const [],
      ),
      _LearnTopic(
        title: 'Ingredients, additives & processing explained',
        subtitle:
            'Added solutions, phosphates, cures, preservatives, binders, formed meat and more',
        screenBuilder: (_) => const IngredientGlossaryScreen(),
        body: const [],
      ),
      _LearnTopic(
        title: "Formed, reformed and reconstructed meat",
        subtitle:
            "What the words mean, binding enzymes, and what the label can’t tell you",
        body: _text(
          "Some meat and poultry products are made by joining smaller pieces into one shape: chicken nuggets, deli roasts, “steaks” sliced from a log, sliced turkey breast and some fish portions. Federal labeling policy uses words such as “formed,” “chopped and formed,” “sectioned and formed,” “reformed” and “restructured” for these products.\n\nPieces can be held together by the meat’s own proteins (after salt and mixing), by binders such as starch or carrageenan, or by an enzyme called transglutaminase (“TG enzyme”). When an enzyme binds the pieces, the product name must say “formed” or “reformed” and the enzyme must be listed with the ingredients.\n\nFAT only reports forming when the label says so. It never guesses from a product’s shape — a perfectly round patty and a uniform roast can both be made from whole muscle.\n\nWhat the label can’t tell you: how big the original pieces were, which cuts or trimmings were used, or how many animals they came from.\n\nMechanical tenderization (blades or needles pushed through a whole cut) is a different process; FAT explains it separately.\n\nSource: USDA Food Safety and Inspection Service Directive 7120.1, Safe and Suitable Ingredients Used in the Production of Meat, Poultry and Egg Products.",
        ),
      ),
      _LearnTopic(
        title:
            "Plant-based, blended and cultivated: what kind of product is it?",
        subtitle: "How FAT tells a meat alternative from meat",
        body: _text(
          "FAT reads the label to tell four kinds of products apart:\n\n• Plant-based meat alternatives — burgers, sausages and nuggets made from soy, pea, wheat or other plant proteins, with no meat, poultry or seafood. FAT’s 16 categories describe how animals were raised and processed, so they aren’t applied. FAT explains the ingredients instead.\n\n• Blended products — meat combined with a plant protein or with mushrooms or vegetables as a main ingredient (a “blended” burger). FAT scores the meat and describes the plant portion.\n\n• Alternative proteins — proteins from fungi (mycoprotein), fermentation, insects or algae.\n\n• Cell-cultivated meat — grown from animal cells rather than from a slaughtered animal. It is an animal product that federal agencies must clear, and several states restrict its sale.\n\nA small amount of soy protein in a hot dog is a binder, not a blend; FAT calls it a blend only when the label says “blend” or a plant protein is among the first ingredients. Herbs, spices and seasonings never count as plant protein. Feed claims such as “vegetarian fed” are about what the animal ate and never make a chicken label “plant-based.”\n\nSources: FDA draft guidance, Labeling of Plant-Based Alternatives to Animal-Derived Foods (2025); FDA, Human Food Made with Cultured Animal Cells.",
        ),
      ),
      // 2.2c
      _LearnTopic(
        title: 'The Retail Exemption',
        subtitle: 'Why a store-cut steak has no establishment number',
        body: _text(
            'A boxed subprimal arrives at a supermarket carrying the USDA mark of inspection and the establishment number of the processing plant that fabricated it. A store butcher opens the box, cuts it into steaks or grinds it, wraps the result on a scale, and prints a label — with a price, a weight, and a sell-by date, but no establishment number. No federal rule requires one.\n\n'
            'Why the number disappears.\n'
            'The retail store exemption — 21 U.S.C. 661(c)(2), spelled out at 9 CFR 303.1(d) — covers the ordinary work of a retail meat counter: cutting a wholesale cut into retail cuts, and grinding. A store doing that work is not an "official establishment," so it has no establishment number of its own, and nothing obliges it to carry forward the number of the processing plant that supplied the box.\n\n'
            'What FAT does with it.\n'
            'When FAT detects a store-cut or store-ground package — an in-store scale label, a store-grind statement, a random-weight barcode, and no EST number — it does not flag the missing number as a violation. It marks the establishment-dependent categories — Processor, the USDA inspection mark, and Supply-Chain Intermediaries — "not applicable" (shown in blue) rather than "not disclosed" (red), and sets them aside from the disclosed count. The information was never required to travel to the store scale label, so its absence says nothing about the store. Scoring it like a national-brand package the company controls would blame the store for a gap that belongs to the regulation.\n\n'
            'The one thing the store must keep.\n'
            'For ground beef, a 2015 rule (9 CFR 320.1) requires the store to record its supplier establishment numbers, lot numbers, and grind dates in a grinder\'s log, kept for one year. So even when the number isn\'t on the tray, the answer exists behind the counter — it is fair to ask for it.\n\n'
            'Not a safety flag.\n'
            'A store-cut tray still meets every USDA minimum. The retail exemption is about who has to print an identifier, not about whether the meat was inspected.\n\n'
            'Source: FAT research paper — The Retail Exemption. Full paper at farmanimaltransparency.com/fat-research/.'),
      ),
      // 2.3
      _LearnTopic(
        title: 'Antibiotics and Meat Labels',
        subtitle: 'What antibiotic claims do and don\'t mean',
        body: _text(
            'Antibiotics are legally permitted in most U.S. livestock production.\n\n'
            'In 2024, antibiotic use increased in several livestock sectors due to disease pressure, supply chain disruptions, and biosecurity challenges.\n\n'
            'What labels usually say:\n'
            'Some labels include claims such as "no antibiotics ever" or "raised without antibiotics." Other labels include no antibiotic information at all. In poultry, "no hormones" language reflects federal rules and does not address antibiotic use.\n\n'
            'How FAT interprets antibiotics:\n'
            'FAT reports only what is disclosed on the label. If antibiotic practices are not disclosed, FAT treats that as missing information — not evidence of use or non-use.'),
      ),
      // 2.4
      _LearnTopic(
        title: 'Species, Breed, and Genetics',
        subtitle: 'Why breed is rarely disclosed',
        body: _text(
            'Most meat labels identify the species (such as beef, pork, or chicken).\n\n'
            'Far fewer disclose breed or genetic information. Breed claims may be meaningful, but many labels provide no breed information at all.\n\n'
            'FAT reports breed only when it is explicitly disclosed on the label.'),
      ),
      // 2.5
      _LearnTopic(
        title: 'Chicken Age at Slaughter: What the Label Actually Tells You',
        subtitle: 'USDA poultry class names, 9 CFR 381.170, and the 47-day reality',
        body: _text(
            'The class name on a chicken label — Broiler, Fryer, Roaster, Cornish Game Hen — is the only age-linked fact on most packages that is backed by a federal standard of identity. But it sets a ceiling, not a floor.\n\n'
            'USDA 9 CFR 381.170 defines each class:\n\n'
            '• Cornish Game Hen — less than 5 weeks old, or less than 2 lb ready-to-cook weight\n'
            '• Broiler or Fryer — less than 10 weeks old\n'
            '• Roaster — less than 12 weeks old (weight standard removed, 2016)\n'
            '• Capon — less than 4 months old; surgically unsexed male\n'
            '• Stewing Hen, Fowl, or Baking Hen — 10 months or older (a spent laying hen)\n\n'
            'The ceiling is real federal law. The actual slaughter age is not disclosed.\n\n'
            'In practice, the gap matters a lot. The National Chicken Council\'s annual Broiler Performance Report shows that average commercial slaughter age has fallen from 112 days in 1925 to 47.4 days in 2024. A label saying "Broiler" legally means "under 70 days" — the typical bird is closer to 47. The compression is driven by selective breeding for growth rate, not feed or management alone: a 2014 University of Alberta study (Zuidhof et al., Poultry Science 93:12) found that the modern broiler strain grows to market weight more than 400% faster than the 1957 strain raised under identical conditions.\n\n'
            'The Stewing Hen class is a different supply chain entirely. These birds are not raised for meat — they are egg-production hens removed from laying flocks when output declines, typically at 12 to 18 months.\n\n'
            'How FAT reads it:\n'
            'FAT counts a class-name disclosure as Known on Category 6, but not as a verified claim. A class name is a USDA naming standard (9 CFR 381.170), not an audited program, so FAT shows it the way it shows the other label basics USDA requires — with no credibility tier. The ceiling is legally binding, and the result card states explicitly that the class name is a ceiling, not the actual age, and displays the NCC 47-day industry benchmark. A label bearing only "chicken breast" or "chicken thighs" with no class term scores Missing on Category 6.\n\n'
            'Source: 9 CFR 381.170; 76 FR 68064 (final rule, eff. Jan 1, 2014); 81 FR 21709 (2016 amendment); NCC 2024 Broiler Performance Report; Zuidhof et al. 2014, Poultry Science 93(12):2970–2982.'),
      ),
      // 2.5a
      _LearnTopic(
        title: ChickenBreedLearn.title,
        subtitle: ChickenBreedLearn.subtitle,
        body: _text(ChickenBreedLearn.body),
      ),
      // 2.6 (was 2.5)
      _LearnTopic(
        title: 'Country of Origin Claims',
        subtitle: 'Born, raised, and processed distinctions',
        body: _text(
            'Some labels state where animals were born, raised, or harvested. Others use general phrases such as "Product of the U.S." or provide no origin information.\n\n'
            'FAT reports origin claims as disclosed only when the label provides specific, reliable information.'),
      ),
      // 2.6
      _LearnTopic(
        title: 'Supply-Chain Intermediaries',
        subtitle:
            'The custodians between the farm and the slaughter plant — and who owns them',
        body: _text(
            'Most of an animal\'s life happens between the farm where it was born (Category 5) and the processing plant where it was slaughtered (Category 7). The operations in that gap — backgrounders, stockers, contract grow-out farms, and finishing feedlots — rarely appear on a retail label, yet they determine how the animal was fed, housed, and handled for most of its life. Category 16 makes that middle of the supply chain visible.\n\n'
            'What FAT looks for:\n'
            '• Whether any intermediate custodian is named or referenced on the label — a feedlot, backgrounder, stocker operation, or contract grower\n'
            '• The captivity status of each operation: packer-owned, packer-contracted (captive supply), independent, or undisclosed\n'
            '• Whether the relationship between the brand and those intermediaries is stated at all\n\n'
            'Why captivity status matters:\n'
            '"Captive supply" describes livestock a packer owns or controls through contracts before slaughter. High captive-supply concentration affects price formation, producer leverage, and how much of the chain a single corporation controls — facts that shape what a label really represents even when the package says nothing about them.\n\n'
            'How FAT scores it:\n'
            'Intermediaries are almost never disclosed on retail packaging, so Missing is the expected outcome — a gap, not an accusation. When an intermediary is named but its ownership relationship is not stated, FAT records the disclosure as Partial. Deeper analysis — including the Captive Feedlot Map and Captivity Tiers Map — lives on the FAT website.\n\n'
            'Source: farmanimaltransparency.com/understanding-16-fat-categories/.'),
      ),
      // 2.7
      _LearnTopic(
        title: 'Animal Welfare and Husbandry Claims',
        subtitle:
            'What welfare and husbandry claims actually mean on labels',
        body: _text(
            '"Animal welfare" and "animal husbandry" describe how animals are housed, handled, fed, and slaughtered. The two terms are often used interchangeably on labels, but neither has a single federal definition that applies across species.\n\n'
            'What labels usually say:\n'
            'Common claims include "humanely raised," "humanely handled," "responsibly raised," "animal-welfare certified," "pasture-raised," "free-range," and "cage-free." Some terms have USDA-reviewed definitions; most do not. Claims vary widely in what they actually require on the farm.\n\n'
            'How USDA handles welfare claims:\n'
            'The Humane Methods of Slaughter Act (HMSA) covers livestock slaughter but does not cover poultry. USDA inspects humane handling at slaughter and publishes enforcement actions when violations occur — this is the only on-site federal welfare oversight. On-farm practices (space, outdoor access, handling, most of the animal\'s life) are outside USDA\'s direct reach. USDA typically approves welfare-related label language on the basis of a producer affidavit rather than an independent on-farm audit.\n\n'
            'Third-party welfare certifications:\n'
            'A small number of independent programs audit on-farm welfare. They differ materially in what they require:\n\n'
            '• Animal Welfare Approved (A Greener World) — among the most rigorous; pasture-based requirements, independent annual audits, birth-to-slaughter traceability\n\n'
            '• Certified Humane (Humane Farm Animal Care) — tiered standards; some programs require pasture access, others permit confinement-based systems\n\n'
            '• Global Animal Partnership (GAP) — 5-step program used by some major retailers; higher steps require outdoor access and pasture\n\n'
            '• American Humane Certified — the most widely used program and generally less stringent than those above\n\n'
            'A label that says "humane" or "welfare" with no certifier logo has not been independently audited.\n\n'
            'How FAT interprets welfare and husbandry claims:\n'
            '• Claims backed by independent welfare certification are treated as third-party verified\n'
            '• "Humanely raised" or "animal welfare" language without certification is flagged as label claim only\n'
            '• USDA humane-handling enforcement data for the processing establishment is shown when available\n'
            '• "Cage-free," "free-range," and "pasture-raised" are scored separately based on the specific term used and whether a certifier is identified. On a USDA-inspected label (establishment number or inspection legend) with no certifier, "pasture raised" and "free range" are rated Producer Affidavit: USDA approved them on the producer’s documentation, and label approval is not verification — USDA does not audit the farm\n'
            '• Missing welfare disclosure is flagged as missing information — not evidence of poor welfare or good welfare\n\n'
            'Source: FAT Animal Welfare Research Series. Full papers available at farmanimaltransparency.com/fat-research/#fat-topic-animal-welfare-research-series.'),
      ),
      // 2.8
      _LearnTopic(
        title: 'USDA Establishment Numbers',
        subtitle: 'What EST. numbers identify',
        body: _text(
            'Some meat and poultry labels include a USDA establishment number, often shown as "EST. ####."\n\n'
            'This number identifies the federally inspected facility where the product was processed.\n\n'
            'An establishment number indicates federal inspection status only. It does not imply food safety, quality, or regulatory performance.'),
      ),
      // 2.9
      _LearnTopic(
        title: 'Looking Up Establishments Directly',
        subtitle: 'Using the Lookup tab without scanning',
        body: _text(
            'You can look up any USDA establishment number without scanning a label.\n\n'
            'The Lookup tab lets you enter an establishment number manually to view:\n'
            '• Processor name, location, and contact information\n'
            '• Processing activities and processing plant size category\n'
            '• Complete enforcement history (recalls, violations, actions)\n'
            '• Pathogen testing results\n'
            '• Links to full processor profiles on the FAT website\n\n'
            'This is useful when:\n'
            '• You have an establishment number but not the physical label\n'
            '• You\'re researching processors before shopping\n'
            '• You want to compare different establishments\n'
            '• A label is difficult to scan due to lighting or damage\n\n'
            'All the same transparency data is available whether you scan or lookup manually.'),
      ),
      // 2.10
      _LearnTopic(
        title: 'Understanding USDA Enforcement Data',
        subtitle: 'Recalls, violations, and what they mean',
        body: _text(
            'When you scan a label, FAT may show enforcement and safety information about the processing establishment. This data comes from USDA\'s Food Safety and Inspection Service public records.\n\n'
            'What the data shows:\n'
            '• Recalls — Product recalls due to contamination, mislabeling, or safety concerns\n'
            '• Administrative Actions — Enforcement actions like warnings or compliance issues\n'
            '• Humane Handling Violations — Actions taken for violations of humane slaughter requirements\n'
            '• Quarterly Enforcement Actions — NOIEs, suspensions, and regulatory actions\n'
            '• Chemical Residue Violations — Illegal drug residues detected in animals at slaughter\n'
            '• Salmonella Performance — Critical pathogen testing results for poultry\n'
            '• Beef Pathogen Testing — E. coli and Salmonella sampling for beef\n\n'
            'What this means:\n'
            'Enforcement data reflects regulatory compliance history, not current product safety. An establishment with enforcement actions on record may have fully resolved those issues. Conversely, the absence of enforcement data does not guarantee perfect performance — it simply means no public enforcement actions were taken during the reporting period.\n\n'
            'FAT presents this information for transparency. You decide how it factors into your purchasing decisions.'),
      ),
      _LearnTopic(
        title: 'OSHA Worker-Safety Enforcement',
        subtitle: 'The processing plant\'s record for the people who work there',
        body: _text(
            'Meat and poultry processing plants are among the most dangerous workplaces in U.S. manufacturing — injury and illness rates run well above the manufacturing average, driven by fast line speeds, sharp equipment, cold and wet conditions, and repetitive motion.\n\n'
            'The Occupational Safety and Health Administration (OSHA), part of the U.S. Department of Labor, inspects these processing plants and issues citations when it finds hazards. Common ones in slaughter and processing include lockout/tagout (hazardous-energy) failures, unguarded machinery, and process-safety violations on the anhydrous-ammonia refrigeration systems these processing plants rely on.\n\n'
            'What FAT shows for a processing plant\'s OSHA record:\n'
            '• Inspections — how many times OSHA has been on site\n'
            '• Citations classified Serious, Willful, Repeat, or Other-than-serious\n'
            '• Initial and current penalties (these often differ after employer contests and settlements)\n'
            '• Any fatality or severe-injury event on record\n\n'
            'A separate axis from food safety:\n'
            'Worker safety is kept deliberately distinct from the food-safety record above (recalls, residue, humane handling) and is never blended into one number. An OSHA citation says nothing about whether the meat is safe to eat, and a food-safety recall says nothing about how the processing plant treats its workers — they are two different questions.\n\n'
            'How the match works:\n'
            'OSHA records carry no USDA establishment number, so FAT matches them to the processing plant by name and address. A name-and-address (or ZIP) confirmed match is shown as the processing plant\'s record; a name-only match is labeled a "possible" match, not confirmed. Worker injury or illness reports are not violations unless OSHA issued a citation, and figures can change after employer contests or settlements.\n\n'
            'Source: OSHA Enforcement data, U.S. Department of Labor.'),
      ),
      _LearnTopic(
        title: 'EPA Environmental Enforcement',
        subtitle: 'The processing plant\'s water- and air-pollution record',
        body: _text(
            'Slaughter and processing plants use enormous volumes of water and generate heavily loaded wastewater — blood, fats, nitrogen, and phosphorus — plus air emissions from rendering, boilers, and the ammonia refrigeration systems that keep product cold. Federal law regulates those discharges.\n\n'
            'The Environmental Protection Agency (EPA), with state agencies, oversees the processing plant under the Clean Water Act (wastewater-discharge permits — the NPDES program, 40 CFR 432 for meat and poultry) and the Clean Air Act. A processing plant that exceeds its permit limits, fails to monitor or report, or otherwise breaks the rules can be placed in noncompliance and penalized.\n\n'
            'What FAT shows for a processing plant\'s EPA record (from EPA\'s ECHO database):\n'
            '• Whether the facility is a Significant Non-Complier\n'
            '• How many of the last twelve quarters it spent in noncompliance — Clean Water Act (wastewater) violations are the most common issue at these processing plants\n'
            '• Whether formal enforcement actions or penalties are on record\n\n'
            'How it affects the score:\n'
            'An EPA record of current noncompliance or penalties applies a penalty to the Processor category — the same category that carries the processing plant\'s OSHA worker-safety record. Environmental enforcement is kept separate from food safety: a wastewater violation says nothing about whether the meat is safe to eat.\n\n'
            'How the match works:\n'
            'FAT matches EPA facilities to the processing plant by name, city, and ZIP, and applies the penalty only on a high-confidence match with violations on record. Compliance status changes slowly and is refreshed periodically.\n\n'
            'Source: EPA Enforcement and Compliance History Online (ECHO), U.S. Environmental Protection Agency.'),
      ),
      // 2.11
      _LearnTopic(
        title: 'Product Recalls',
        subtitle: 'Class I, II, and III severity levels',
        body: _text(
            'USDA issues recalls when meat or poultry products pose a health risk or violate federal regulations. Recalls are classified by severity:\n\n'
            '• Class I — Serious health hazard (e.g., deadly pathogens like E. coli O157:H7, Listeria)\n'
            '• Class II — May cause temporary health problems (e.g., undeclared allergens, foreign material)\n'
            '• Class III — Unlikely to cause health problems (e.g., minor labeling issues)\n\n'
            'FAT shows recall history for each establishment, including the recall class, reason, and current status (open or closed). This helps you understand an establishment\'s track record, but remember: recalls often reflect responsible action when problems are discovered, not necessarily ongoing issues.'),
      ),
      // 2.12 — custom("humane_handling")
      _LearnTopic(
        title: 'Humane Handling Enforcement',
        subtitle: 'USDA humane slaughter compliance actions',
        body: [
          const _Para(
              'The Humane Methods of Slaughter Act (HMSA) requires that livestock be rendered insensible to pain before slaughter. USDA enforces this requirement through in-plant inspection and takes enforcement action when violations are identified.'),
          const _Rule(),
          _Box(
            heading: 'What USDA Enforces',
            children: [
              const _Para(
                  'USDA inspectors are present during slaughter operations and monitor compliance with humane handling requirements. The key areas of enforcement include:',
                  size: 15),
              const _Bullets([
                'Stunning effectiveness — Animals must be rendered unconscious with a single application of the stunning device before shackling, hoisting, or cutting',
                'Handling during movement — Animals must not be dragged, beaten, or subjected to excessive force while being moved through the facility',
                'Holding pen conditions — Animals in holding pens must have access to water and must not be held in conditions that cause injury or distress',
                'Non-ambulatory (downer) animals — Animals that cannot walk must be handled according to specific USDA requirements; in cattle, non-ambulatory animals are condemned and may not enter the food supply',
              ]),
            ],
          ),
          _Box(
            heading: 'Types of Enforcement Actions',
            children: [
              const _Para(
                  'When USDA identifies a humane handling violation, it can take several types of action:',
                  size: 15),
              const _Bullets([
                'Regulatory Control Action (RCA) — Immediate suspension of slaughter operations. This is the most severe on-the-spot response and is used when an inspector witnesses an egregious violation or imminent animal suffering.',
                'Noncompliance Record (NR) — A documented finding that the establishment failed to meet humane handling requirements. NRs accumulate in the establishment\'s compliance record.',
                'Notice of Intended Enforcement (NOIE) — A formal notice that USDA may suspend or withdraw inspection, effectively shutting the processing plant down. NOIEs related to humane handling are among the most serious enforcement signals.',
                'Suspension — Temporary withdrawal of USDA inspection, halting all operations until corrective actions are verified.',
              ]),
            ],
          ),
          _Box(
            heading: 'Which Species Are Covered',
            children: const [
              _Para(
                  'The Humane Methods of Slaughter Act applies to cattle, pigs, sheep, goats, horses, and other livestock slaughtered in federally inspected establishments.',
                  size: 15),
              _Para(
                  'Poultry (chickens, turkeys, ducks) are not covered by the HMSA. There is no federal humane slaughter law for poultry. USDA does have a policy requiring that poultry be treated humanely, but this is a regulatory policy rather than a statutory requirement, and enforcement is less rigorous than for livestock.',
                  size: 15),
              _Para(
                  'This means that humane handling enforcement data in the FAT App primarily reflects beef and pork establishments. The absence of humane handling violations at a poultry processing plant does not indicate good welfare practices — it reflects the lack of a legal standard.',
                  size: 15),
            ],
          ),
          _Box(
            heading: 'How FAT Displays Humane Handling Data',
            children: [
              const _Para(
                  'When you scan a label or look up an establishment, FAT shows humane handling enforcement history if any actions exist in the USDA inspection record. This includes:',
                  size: 15),
              const _Bullets([
                'The type of enforcement action (RCA, NR, NOIE, suspension)',
                'The date and basis of the action',
                'Whether the action is open or resolved',
                'The regulatory citation (typically 9 CFR 313 for livestock stunning and handling)',
              ]),
              const _Para(
                  'An establishment with humane handling violations on record may have corrected its practices. Conversely, the absence of violations does not guarantee exemplary animal welfare — it means USDA did not document a violation during the reporting period.',
                  size: 15),
            ],
          ),
          _Box(
            heading: 'Sources',
            headingSize: 15,
            children: const [
              _Bullets([
                'Humane Methods of Slaughter Act (7 U.S.C. § 1901–1907)',
                '9 CFR Part 313 — Humane Slaughter of Livestock',
                'USDA Food Safety and Inspection Service Directive 6900.2 — Humane Handling and Slaughter of Livestock',
                'USDA Quarterly Enforcement Reports',
              ], size: 13),
            ],
          ),
        ],
      ),
      // 2.13
      _LearnTopic(
        title: 'Quarterly Enforcement Reports',
        subtitle: 'NOIEs, suspensions, and closures',
        body: _text(
            'Every quarter, USDA publishes enforcement actions taken against establishments. These include:\n\n'
            '• NOIEs (Notices of Intended Enforcement) — Formal notices that USDA may suspend operations\n'
            '• Suspensions — Temporary shutdown of operations due to serious violations\n'
            '• Suspensions Held in Abeyance — Suspensions deferred while the establishment corrects problems\n'
            '• Closures — Permanent termination of operations\n\n'
            'The Quarterly Enforcement Report breaks down actions by establishment size (large, small, very small) and includes the regulatory basis for each action (e.g., food-safety plan violations, sanitation issues, humane handling failures).\n\n'
            'When FAT shows quarterly enforcement data, it includes the quarter, action type, basis codes, and whether actions remain open or have been closed.'),
      ),
      // 2.14
      _LearnTopic(
        title: 'Salmonella Performance Categories',
        subtitle: 'Poultry establishment pathogen ratings',
        body: _text(
            'Salmonella is one of the most important food safety concerns in poultry. USDA assigns performance categories to chicken and turkey establishments based on Salmonella testing results.\n\n'
            'The Categories:\n'
            '• Category 1 — Best performance: Low Salmonella rates\n'
            '• Category 2 — Acceptable: Meets standards but room for improvement\n'
            '• Category 3 — Fails to meet standards: Exceeds acceptable Salmonella levels\n\n'
            'Why This Matters:\n'
            'Salmonella is the leading cause of bacterial foodborne illness in the United States. Category 3 establishments have failed to adequately control this pathogen. While proper cooking kills Salmonella, cross-contamination in the kitchen remains a serious risk.\n\n'
            'USDA updates these categories regularly. An establishment in Category 3 may improve over time, or it may indicate persistent process control problems.\n\n'
            'When FAT shows a Category 3 rating, this is a significant food safety signal. Category 1 establishments demonstrate better pathogen control, though no poultry is risk-free without proper handling and cooking.'),
      ),
      // 2.15
      _LearnTopic(
        title: 'Beef E. coli & Salmonella Sampling',
        subtitle: 'Pathogen testing for beef establishments',
        body: _text(
            'For beef slaughter establishments, USDA conducts routine microbiological testing for:\n\n'
            '• E. coli STEC (Shiga toxin-producing E. coli) — Including the deadly O157:H7 strain\n'
            '• Salmonella — A common bacterial pathogen\n\n'
            'FAT may show sampling data including:\n'
            '• Total samples collected\n'
            '• Number of positive samples\n'
            '• Positive rates (percentage)\n'
            '• Both routine sampling (regular monitoring) and follow-up sampling (after positive results)\n\n'
            'This data helps you understand an establishment\'s pathogen control performance. Lower positive rates indicate better process control, but remember that any beef can harbor pathogens — proper cooking is essential regardless of sampling results.'),
      ),
      // 2.16
      _LearnTopic(
        title: 'Chemical Residue Violations',
        subtitle: 'Drug residues detected at slaughter',
        body: _text(
            'Chemical residue violations occur when illegal levels of veterinary drugs, pesticides, or other compounds are found in meat at slaughter.\n\n'
            'Key points:\n'
            '• Producer Responsibility — The violation reflects on the farm or ranch that raised the animal, not necessarily the slaughter plant\n'
            '• Drug Withdrawal Periods — Most violations happen when animals are sent to slaughter before drugs have cleared their system\n'
            '• Zero Tolerance Compounds — Some drugs are completely banned; any detection is a violation\n'
            '• Severity Levels — FAT shows how far residue levels exceeded legal limits (2x, 5x, etc.)\n\n'
            'When FAT shows residue data, the producer names are displayed prominently because they are primarily responsible for the violation. The establishment is where the violation was detected, but the producer caused it.'),
      ),
      // 2.17 — custom("ownership_overview")
      _LearnTopic(
        title: 'Who Owns Your Meat and Seafood?',
        subtitle: 'Consolidation in US pork, beef, chicken, and seafood',
        body: [
          const _Para(
              'A small number of companies — many of them foreign-owned — now control the majority of US pork, beef, and chicken processing. This consolidation has taken place largely through acquisitions over the past 20 years.'),
          const _OwnershipTable(
            title: 'Pork Processing',
            hhi: '~1,620 (Moderately Concentrated)',
            rows: [
              '🇨🇳 WH Group (Smithfield) | China | ~27%',
              '🇺🇸 Tyson Foods | United States | ~18%',
              '🇧🇷 JBS USA | Brazil | ~16%',
              '🇺🇸 Hormel Foods | United States | ~10%',
            ],
          ),
          const _OwnershipTable(
            title: 'Beef Packing',
            hhi: '~2,000 (Moderately Concentrated)',
            rows: [
              '🇧🇷 JBS USA | Brazil | ~25%',
              '🇺🇸 Tyson Fresh Meats | United States | ~23%',
              '🇺🇸 Cargill Meat Solutions | United States | ~21%',
              '🇧🇷 National Beef (Marfrig) | Brazil | ~11%',
            ],
          ),
          const _OwnershipTable(
            title: 'Chicken Processing',
            hhi: '~1,300 (Unconcentrated)',
            rows: [
              '🇺🇸 Tyson Foods | United States | ~20%',
              '🇧🇷 Pilgrim\'s Pride (JBS) | Brazil | ~18%',
              '🇺🇸 Wayne-Sanderson Farms | United States | ~15%',
              '🇺🇸 Koch Foods | United States | ~9%',
              '🇺🇸 Perdue Farms | United States | ~8%',
            ],
          ),
          const _Para(
              'Market share estimates are based on USDA GIPSA data, industry reports, and public company filings as of 2024–2026. Figures are approximate and may vary by year and data source.',
              size: 13,
              opacity: 0.6,
              italic: true),
        ],
      ),
      // 2.18 — custom("foreign_ownership")
      _LearnTopic(
        title: 'Foreign Ownership in US Meat and Seafood',
        subtitle:
            'WH Group (China), JBS and Marfrig (Brazil), and foreign-owned seafood brands',
        body: [
          const _Para(
              'Two foreign-headquartered conglomerates — one Chinese and one Brazilian — together control a majority of US pork processing and a large share of US beef processing.'),
          const _OwnerCard(
            flag: '🇨🇳',
            owner: 'WH Group (Shuanghui International)',
            country: 'China',
            detail:
                'WH Group, headquartered in Hong Kong and Henan province, acquired Smithfield Foods in 2013 for \$7.1 billion — the largest Chinese acquisition of a US company at the time.\n\n'
                'Smithfield Foods is the world\'s largest pork producer. Through this acquisition, WH Group controls approximately 27% of US pork processing capacity, along with a large portfolio of consumer brands: Smithfield, Farmland, Eckrich, Gwaltney, John Morrell, Armour, Kretschmar, Nathan\'s Famous, and others.\n\n'
                'Regulatory context: The acquisition was reviewed by CFIUS (Committee on Foreign Investment in the United States) and approved without conditions.',
          ),
          const _OwnerCard(
            flag: '🇧🇷',
            owner: 'JBS S.A.',
            country: 'Brazil',
            detail:
                'JBS S.A., headquartered in São Paulo, Brazil, is the world\'s largest meat processing company. It is majority-owned by the Batista family through J&F Investimentos.\n\n'
                'In the US, JBS controls:\n'
                '• ~16% of pork processing (JBS USA, Swift pork)\n'
                '• ~25% of beef packing (JBS USA, Swift beef)\n'
                '• ~18% of broiler chicken (Pilgrim\'s Pride, acquired 2009)\n\n'
                'JBS has been involved in significant legal and regulatory controversies in Brazil, including a major corruption scandal in 2017 in which company executives admitted to bribing hundreds of Brazilian officials.',
          ),
          const _OwnerCard(
            flag: '🇧🇷',
            owner: 'Marfrig Global Foods',
            country: 'Brazil',
            detail:
                'Marfrig Global Foods S.A., headquartered in São Paulo, Brazil, is the second-largest beef processor in the world.\n\n'
                'In the US, Marfrig holds a controlling stake in National Beef Packing Company, headquartered in Kansas City, Missouri. National Beef controls approximately 11% of US fed cattle slaughter capacity.\n\n'
                'National Beef brands include: National Beef and the Kansas City Steak Company.',
          ),
          const _Para(
              'Foreign ownership is legal and subject to USDA, CFIUS, and antitrust review. The FAT App does not take a position on whether foreign ownership is good or bad — it presents ownership information as part of full transparency.',
              size: 14,
              opacity: 0.6,
              italic: true),
        ],
      ),
      // 2.19 — custom("hhi_explainer")
      _LearnTopic(
        title: 'Market Concentration & the HHI',
        subtitle: 'What the Herfindahl-Hirschman Index means',
        body: [
          const _Para(
              'The Herfindahl-Hirschman Index (HHI) is the standard measure of market concentration used by the US Department of Justice and the Federal Trade Commission to evaluate whether markets are competitively healthy.'),
          const _Box(
            heading: 'How it\'s calculated',
            children: [
              _Para(
                  'HHI = the sum of each firm\'s market share squared. A market with four equal firms (each at 25%) would have an HHI of 25² + 25² + 25² + 25² = 2,500.',
                  size: 15),
            ],
          ),
          const _Box(
            heading: 'DOJ/FTC thresholds',
            children: [
              _HhiThresholdRow(
                range: '< 1,500',
                label: 'Unconcentrated',
                color: FATTheme.successGreen,
                description:
                    'Competitive market. Mergers are generally approved without conditions.',
              ),
              _HhiThresholdRow(
                range: '1,500–2,500',
                label: 'Moderately Concentrated',
                color: FATTheme.fatOrange,
                description:
                    'Mergers raising HHI by 100+ points receive heightened scrutiny. Remedies (divestitures) may be required.',
              ),
              _HhiThresholdRow(
                range: '> 2,500',
                label: 'Highly Concentrated',
                color: FATTheme.fatRed,
                description:
                    'Mergers raising HHI by 200+ points are presumed anticompetitive. Blocking or substantial divestitures typical.',
              ),
            ],
          ),
          const _Box(
            heading: 'US meat industry scores',
            children: [
              _HhiIndustryRow(
                  industry: 'Pork',
                  score: '~1,620',
                  status: 'Moderate',
                  color: FATTheme.fatOrange),
              _HhiIndustryRow(
                  industry: 'Beef',
                  score: '~2,000',
                  status: 'Moderate',
                  color: FATTheme.fatOrange),
              _HhiIndustryRow(
                  industry: 'Chicken',
                  score: '~1,300',
                  status: 'Unconcentrated',
                  color: FATTheme.porkSmall),
            ],
          ),
          const _Para(
              'These estimates are based on available market share data as of 2024–2026. The beef industry is the most concentrated, approaching the upper boundary of the moderate range. The chicken industry is unconcentrated at the national level, though regional concentration — particularly for contract growers with access to only one or two buyers — is significantly higher.',
              size: 14),
          const _Box(
            heading: 'Why it matters for consumers',
            children: [
              _Para(
                  'High concentration in meat packing has been associated with:',
                  size: 15),
              _Bullets([
                'Reduced competition for livestock, meaning lower prices paid to farmers',
                'Higher retail meat prices for consumers during supply disruptions',
                'Reduced resilience — when one large processing plant shuts down, a large share of national supply is affected',
                'Less diversity of practices (animal welfare, feed, antibiotic use) across the supply chain',
              ]),
              _Para(
                  'The COVID-19 pandemic exposed the fragility of this structure: when several large packing plants closed or reduced capacity in 2020, US meat prices spiked sharply.',
                  size: 15),
            ],
          ),
          const _Box(
            heading: 'Sources',
            headingSize: 15,
            children: [
              _Bullets([
                'DOJ/FTC Horizontal Merger Guidelines (2010, revised 2023)',
                'USDA GIPSA Packers and Stockyards Program annual reports',
                'USDA Economic Research Service: Consolidation in US Meatpacking',
                'Institute for Agriculture and Trade Policy (IATP) market share analysis',
                'FAT Research Papers: Beef, Chicken, and Pork Industry Overviews (2026)',
              ], size: 13),
            ],
          ),
        ],
      ),
    ],
  ),

  // ════════════ SECTION 3 ════════════
  _LearnSection(
    title: 'Seafood: Shared & New Categories + Other Factors',
    topics: [
      // 3.1 — custom("seafood_scoring") → FATSeafoodScoringExplanationView (not detailed in spec)
      _LearnTopic(
        title: 'How FAT Reads Seafood Labels',
        subtitle: '16 categories, two-question model, FDA vs USDA regulatory fork',
        body: [
          const _Para(
              'FAT reads a seafood label with the same two-question model used for meat: what did the label disclose (Step 1), and how credible is that claim (Step 2)? The six disclosure statuses and the four credibility tiers work identically. What changes is the category list and one structural fact: the regulatory agency itself.'),
          const _Head('The FDA vs USDA regulatory fork'),
          const _Para(
              'Almost all seafood is regulated by the FDA, which does not put an inspection mark or establishment number on consumer packaging. The single exception is Siluriformes (catfish, basa, swai, pangasius), regulated by USDA exactly like meat — with an EST. number, inspection mark, and full enforcement pipeline. This fork determines which categories can be scored as Disclosed and which score as Not Required.'),
          const _Head('The 16 seafood transparency categories'),
          const _Bullets([
            'Regulatory Required Language — USDA inspection mark for catfish; Not Required for all other seafood',
            'Species Identity — verified against the FDA Seafood List',
            'Strain / Variety',
            'Country / Origin — country of harvest plus production method (wild or farmed)',
            'Farm / Vessel / Fishery',
            'Harvest Timing / Age',
            'Processor — USDA establishment number and enforcement records for catfish; Not Required for other seafood',
            'Who (Owner / Parent)',
            'Brand',
            'Feed / Production Method',
            'Fish Welfare',
            'Medicine / Antibiotics / Chemicals',
            'Hormones',
            'Quality & Handling — fresh, frozen, previously frozen, glaze, added water',
            'Organic / Certification',
            'Supply-Chain Intermediaries',
          ]),
          const _Para(
              'Where a category scores as Not Required, that reflects a regulatory gap — there is no consumer-facing federal record for it — rather than a failure by the producer. Full scoring methodology is available at farmanimaltransparency.com/how-fat-scores-meat-labels/.'),
        ],
      ),
      // 3.2 — custom("seafood_overview")
      _LearnTopic(
        title: 'How FAT Evaluates Seafood Labels',
        subtitle: 'Same model, adapted for seafood',
        body: [
          const _Para(
              'FAT evaluates seafood labels using the same two-question model used for meat: what does the label disclose, and how credible is the claim?'),
          const _Para(
              'The disclosure statuses (Known, Partial, Missing) and the four credibility tiers (Third-Party Audited, USDA / FDA program, Producer Affidavit, Unverified Marketing) work identically — on seafood the government-program tier is labeled "USDA / FDA program" because seafood programs such as USDA catfish inspection are not Process Verified Programs. What changes are the 16 categories themselves, adapted for the regulatory, supply-chain, and species-identification realities of seafood.'),
          const _Rule(),
          _Box(
            heading: '16 Seafood Transparency Categories',
            children: const [
              _Bullets([
                'Regulatory Required Language — USDA inspection mark (catfish); Not Required for all other seafood — FDA facility registration is an internal record and does not appear on consumer packaging',
                'Species Identity — Common and scientific name verified against the FDA Seafood List',
                'Strain / Variety — Specific strain (channel catfish, Atlantic salmon) or wild stock',
                'Country / Origin — Country of harvest plus production method (wild or farmed)',
                'Farm / Vessel / Fishery — Named source: farm (aquaculture) or vessel and fishery (wild)',
                'Harvest Timing / Age — Grow-out period (farmed) or harvest season (wild)',
                'Processor — USDA establishment number (catfish); Not Required for all other seafood — no consumer-label equivalent to the USDA EST number exists for non-catfish seafood. Public enforcement records sit here: the full USDA pipeline for catfish (recalls, admin actions, humane handling, residue testing); for other seafood, NOAA\'s Seafood Import Monitoring Program covers only 13 imported species groups and domestic non-catfish seafood has no equivalent federal program',
                'Who (Owner / Parent) — The legal owner and ultimate corporate parent behind the product',
                'Brand — The consumer-facing brand on the package',
                'Feed / Production Method — Wild-caught gear type or farmed system and feed',
                'Fish Welfare — Stocking density, slaughter method, third-party standards',
                'Medicine / Antibiotics / Chemicals — Antibiotic claims and banned import residues',
                'Hormones — Hormone or growth-promotant disclosure only where legally and factually relevant',
                'Quality & Handling — Fresh, frozen, previously frozen, glaze, added water',
                'Organic / Certification — Organic or comparable certification, plus MSC, ASC or BAP certification',
                'Supply-Chain Intermediaries — Aquaculture grow-out farms, importers, aggregators, and distributors between the farm/vessel and the processor, plus each operation\'s captivity status (integrated, contracted, independent, or undisclosed)',
              ]),
            ],
          ),
          const _Rule(),
          _Box(
            heading: 'Seafood Credibility Tiers',
            children: const [
              _TierRow(
                icon: Icons.verified_user,
                color: FATTheme.successGreen,
                title: 'Third-Party Audited',
                description:
                    'MSC (Marine Stewardship Council) for wild-caught. ASC (Aquaculture Stewardship Council) or BAP (Best Aquaculture Practices) for farmed. Global GAP, Friend of the Sea, Ocean Wise. Independent on-farm / on-vessel audit by an organization that is neither the producer nor the regulator.',
              ),
              _TierRow(
                icon: Icons.verified,
                color: FATTheme.usdaApprovedBlue,
                title: 'USDA / FDA program',
                description:
                    'USDA-administered program with audit teeth — primarily the USDA catfish (and other Siluriformes) inspection mark. USDA Process-Verified Program where it applies to seafood operations.',
              ),
              _TierRow(
                icon: Icons.description_outlined,
                color: FATTheme.fatOrange,
                title: 'Producer Affidavit',
                description:
                    'FDA or USDA approved the label language, backed by producer-maintained records and affidavits. No independent audit. Examples: a country of origin and production method that meet U.S. labeling rules, USDA-approved species name claims.',
              ),
              _TierRow(
                icon: Icons.info_outline,
                color: FATTheme.fatRed,
                title: 'Unverified Marketing',
                description:
                    '"Sustainably sourced," "ocean-fresh," "responsibly farmed," "natural," "sushi grade" — no certifier logo and no government label-language approval identified.',
              ),
            ],
          ),
          const _Rule(),
          _Box(
            heading: 'Key Differences from Meat Scoring',
            children: const [
              _Bullets([
                'Species identity is verified against the FDA Seafood List — species mislabeling is a documented fraud vector in seafood but not in meat',
                'Country-of-origin labeling rules for seafood require disclosure of production method (wild or farmed) alongside country of origin — the rules for meat do not',
                'Quality scoring includes fresh/frozen/previously-frozen status — labeling previously frozen product as fresh is a regulated violation',
                'Additives scoring includes phosphate glazing (STPP) and added water — chronic underdisclosure issues specific to seafood',
                'The regulatory agency itself is a scored disclosure — catfish uses USDA with full enforcement data; all other seafood scores Processor and Regulatory Language as Not Required because no consumer-facing equivalent exists',
              ]),
            ],
          ),
          const _Para(
              'Full scoring methodology available at farmanimaltransparency.com/how-fat-scores-meat-labels/',
              size: 13,
              opacity: 0.6,
              italic: true),
        ],
      ),
      // 3.3 — custom("siluriformes")
      _LearnTopic(
        title: 'The Siluriformes Exception',
        subtitle: 'Why catfish is regulated by USDA, not FDA',
        body: [
          const _Para(
              'Catfish and all other Siluriformes (the biological order that includes catfish, basa, swai, and pangasius) are the only seafood regulated by USDA\'s Food Safety and Inspection Service rather than FDA.'),
          const _Para(
              'This means catfish products carry USDA inspection marks, USDA establishment numbers, and are subject to the same enforcement protocols as beef, pork, and poultry — including recalls, administrative actions, humane handling enforcement, quarterly enforcement reports, and chemical residue testing.'),
          const _Rule(),
          _Box(
            heading: 'Why This Matters',
            children: const [
              _Bullets([
                'When FAT detects a catfish or Siluriformes product, it routes to the USDA inspection enforcement data pipeline — the same data used for meat',
                'For all other seafood, there is no equivalent enforcement pipeline — NOAA\'s Seafood Import Monitoring Program covers only 13 imported species groups and has no domestic equivalent; FDA facility registration numbers are internal records not printed on consumer labels',
                'The establishment number on a catfish label is a USDA EST. number; on other seafood, it is an FDA facility registration',
                'This regulatory split affects which inspection mark to look for, which enforcement database to query, and which banned-substance testing regime applies',
              ]),
            ],
          ),
          _Box(
            heading: 'Which Species Are Siluriformes?',
            children: const [
              _Bullets([
                'Channel catfish (Ictalurus punctatus) — U.S. farm-raised',
                'Blue catfish (Ictalurus furcatus) — U.S. farm-raised and wild',
                'Swai (Pangasianodon hypophthalmus) — primarily imported from Vietnam',
                'Basa (Pangasius bocourti) — primarily imported from Vietnam',
                'Pangasius — generic market name for Vietnamese catfish',
              ]),
              _Para(
                  'Important: Under U.S. law, only Ictalurus species can be labeled "catfish." Vietnamese tra and basa cannot carry the "catfish" label even though they are Siluriformes.',
                  size: 15),
            ],
          ),
          _Box(
            heading: 'Import Enforcement',
            children: const [
              _Para(
                  'USDA conducts residue testing on imported Siluriformes for banned substances including malachite green, nitrofurans, and other compounds prohibited in U.S. aquaculture but documented in Southeast Asian imports. Imported catfish products must pass USDA reinspection before entering U.S. commerce.',
                  size: 15),
            ],
          ),
          const _Para(
              'Source: FAT Seafood Research Series. Full papers available at farmanimaltransparency.com/fat-research/',
              size: 13,
              opacity: 0.6,
              italic: true),
        ],
      ),
      // 3.4 — custom("production_method")
      _LearnTopic(
        title: 'Wild-Caught vs. Farm-Raised',
        subtitle: 'Production method and what it means',
        body: [
          const _Para(
              'Under U.S. country-of-origin labeling requirements, seafood labels must disclose whether the product is wild-caught or farm-raised alongside the country of origin. This is a combined disclosure not required for meat.'),
          const _Rule(),
          _Box(
            heading: 'Wild-Caught Seafood',
            children: const [
              _Para(
                  'Wild-caught seafood is harvested from oceans, rivers, or lakes. FAT evaluates:',
                  size: 15),
              _Bullets([
                'Fishing gear type — pole-and-line, trawl, longline, purse seine, gillnet, trap, dredge, harpoon, diver harvest',
                'Bycatch implications — Some gear types (bottom trawl, gillnet) have high bycatch and habitat impact; others (pole-and-line, harpoon) are highly selective',
                'Fishery of origin — Whether the specific fishing area or stock is disclosed',
                'Sustainability certification — MSC certification is the gold standard for wild-caught',
              ]),
              _Para(
                  'Feed is scored as N/A for wild-caught products (the animal fed itself in the wild).',
                  size: 15),
            ],
          ),
          _Box(
            heading: 'Farm-Raised Seafood',
            children: const [
              _Para(
                  'Farm-raised (aquaculture) seafood is produced in controlled environments. FAT evaluates:',
                  size: 15),
              _Bullets([
                'Aquaculture system type — pond, recirculating (RAS), cage, open-net pen, flow-through',
                'Feed composition — What the fish are fed (fishmeal, soy-based, insect-based, etc.)',
                'Stocking density — How crowded the growing conditions are',
                'Sustainability certification — ASC, BAP, or Global GAP for farmed operations',
              ]),
              _Para('Fishing gear is scored as N/A for farmed products.',
                  size: 15),
            ],
          ),
          _Box(
            heading: 'Common Seafood Additives',
            children: const [
              _Para(
                  'Seafood labels frequently fail to disclose additives. FAT specifically checks for:',
                  size: 15),
              _Bullets([
                'STPP (sodium tripolyphosphate) — Phosphate glazing that retains water and inflates net weight. Must be declared but frequently is not.',
                'Carbon monoxide (CO) treatment — Maintains red color in tuna; may mask age and freshness.',
                'Sodium bisulfite / sulfites — Preservatives used on shrimp to prevent melanosis (black spot). Allergen concern.',
                'Added water — Water injected or absorbed during processing that increases product weight.',
              ]),
              _Para(
                  'These additives are a chronic underdisclosure issue in seafood. They are not a separate FAT category; glaze and added water are read under Quality & Handling.',
                  size: 15),
            ],
          ),
        ],
      ),
      // 3.5 — custom("seafood_brand_lookup")
      _LearnTopic(
        title: 'Seafood Brand Lookup',
        subtitle:
            'Why seafood needs brand search instead of an establishment number',
        body: [
          const _Para(
              'Seafood does not surface in scan results the way meat does — most retail seafood packaging carries no federal establishment number, so brand search becomes the primary way to learn about the company behind the box of fillets.'),
          const _Para(
              'FDA facility registration numbers exist, but they are internal records and do not appear on consumer packaging. The Lookup tab fills the gap.',
              size: 15,
              opacity: 0.85),
          const _Rule(),
          _Box(
            heading: 'What brand search returns',
            children: const [
              _Bullets([
                'Corporate ownership and parent-company chain',
                'Processing-plant locations',
                'Fleet and vessel information for wild-caught operations',
                'Sourcing regions for both wild and farmed',
                'Aquaculture details (system, species, grow-out)',
                'Sustainability certifications: MSC, ASC, BAP, Friend of the Sea, Ocean Wise',
                'Regulatory and import-alert history where available',
              ]),
            ],
          ),
          _Box(
            heading: 'Major US retail brands in the database',
            children: const [
              _BrandRow(brand: 'Gorton\'s', parent: 'Nissui (Japan)'),
              _BrandRow(
                  brand: 'Mrs. Paul\'s', parent: 'Pinnacle Foods / Conagra'),
              _BrandRow(brand: 'SeaPak', parent: 'Rich Products'),
              _BrandRow(
                  brand: 'Sea Cuisine', parent: 'High Liner Foods (Canada)'),
              _BrandRow(brand: 'Bumble Bee', parent: 'FCF (Taiwan)'),
              _BrandRow(
                  brand: 'Chicken of the Sea',
                  parent: 'Thai Union (Thailand)'),
              _BrandRow(brand: 'StarKist', parent: 'Dongwon (South Korea)'),
              _BrandRow(
                  brand: 'Trident Seafoods', parent: 'Privately held (US)'),
            ],
          ),
          const _Para(
              'Foreign ownership of US seafood brands is common — most of the largest tuna and frozen-fillet brands on US shelves are owned by overseas parents. Brand search makes that ownership visible.',
              size: 14,
              opacity: 0.75,
              italic: true),
        ],
      ),
      // 3.6 — Service-Case Capture Schema (companion to Seafood Paper No. 5)
      _LearnTopic(
        title: 'Service-Case Capture Schema',
        subtitle:
            'Loose seafood at the counter — placard, identity, confidence, and tiered resolution',
        screenBuilder: (_) => const ServiceCaseSchemaScreen(),
        body: [
          const _Para(
              'Loose seafood at the full-service counter has no package to scan — it is governed by a USDA-required placard, not an FDA package label, and whether any disclosure exists depends on the venue. This is the field schema FAT uses to capture it: what to read off the sign, how each field is normalized, and how confidence is assigned so the App never confirms more than a photo can prove.'),
          const _Para(
              'Try it: on the Scan tab, tap "Loose seafood at a counter?" to photograph a placard and see it resolved live.',
              size: 14,
              italic: true),
          const _Head('Design principles'),
          const _Bullets([
            'Capture the sign, not the fish — species identity carries an unverified state no image can upgrade.',
            'The venue gate runs first — establishment type decides whether a missing placard is a compliance finding or a non-event.',
            'One displayed name, captured verbatim, then resolved against the FDA Seafood List.',
            'Two facts are mandated (origin, method), one is not (species) — the schema encodes that asymmetry.',
          ]),
          const _Rule(),
          _Box(
            heading: 'Confidence vocabulary',
            children: const [
              _TierRow(
                  icon: Icons.check_circle,
                  color: FATTheme.successGreen,
                  title: 'known',
                  description:
                      'A legally mandated fact captured legibly from the placard, or a hard key resolved to a record. Applies to origin, method, shellfish cert.'),
              _TierRow(
                  icon: Icons.adjust,
                  color: FATTheme.fatAmber,
                  title: 'partial',
                  description:
                      'Captured but ambiguous, or a named value that cannot be verified beyond the sign. Applies to the Seafood List name match.'),
              _TierRow(
                  icon: Icons.help_outline,
                  color: FATTheme.fatRed,
                  title: 'unverified',
                  description:
                      'A claim a photo categorically cannot confirm; distinct from partial, never auto-upgraded. Applies to species identity.'),
              _TierRow(
                  icon: Icons.report_gmailerrorred,
                  color: FATTheme.textSecondary,
                  title: 'missing',
                  description:
                      'A fact required in this venue but absent — a compliance signal. Applies to origin/method at a covered retailer.'),
              _TierRow(
                  icon: Icons.do_not_disturb_on,
                  color: FATTheme.usdaApprovedBlue,
                  title: 'not_applicable',
                  description:
                      'The venue (or a processed item) is exempt, so absence is not a finding. Applies to fish markets, butcher shops, food service, and value-added items.'),
            ],
          ),
          const _Rule(),
          _Box(
            heading: 'Resolution flow',
            children: const [
              _Bullets([
                'Gate — exempt venue or processed item → not_applicable (capture name + advisory, no finding).',
                'Tier 1 Direct — a hard key (shellfish cert → ICSSL, or USDA estab. # for Siluriformes) → known direct match.',
                'Tier 1 Disclosure — origin + method posted → known; required but absent → missing.',
                'Tier 2 Species name — Seafood List match → partial (name maps, fish unverified).',
                'Tier 3 Advisory — species = unverified + substitution-risk note.',
                'Lanes — USDA country-of-origin labeling · FDA integrity · (NOAA\'s Seafood Import Monitoring Program if imported).',
              ]),
            ],
          ),
          const _Para(
              'The one rule that protects the model: a record may state "this counter discloses farm-raised, Product of Chile" with confidence — but it may never state "this is Atlantic salmon" as fact. The displayed name is reported as displayed; species stays unverified with a substitution-risk note.'),
          const _Label('Source'),
          const _Para(
              'FAT Engineering Note — Service-Case Seafood Capture Schema (companion to Seafood Research Series, Paper No. 5). farmanimaltransparency.com/fat-research/',
              size: 13,
              opacity: 0.6,
              italic: true),
        ],
      ),
    ],
  ),
  // ════════════ SECTION 4 — RESTAURANT MENUS ════════════
  // Mirrors iOS LearnView "Restaurant Menus" section verbatim.
  _LearnSection(
    title: 'Restaurant Menus: Sourcing Words and What to Ask',
    topics: [
      _LearnTopic(
        title: 'How FAT Reads a Restaurant Menu',
        subtitle: 'Dishes, sourcing claims, “about” notes, and Ask about this dish',
        body: _text(
            'Photograph a printed menu or import a screenshot of a QR-code menu (up to six pages). FAT reads the text, splits it into dishes, and keeps the ones that contain meat or seafood. Each dish card shows four kinds of chips.\n\n'
            'Protein chips (dark green)\nBeef, Pork, Lamb, Poultry, Fish, Shellfish, or Other meat — what FAT found in the dish name and description. You can correct them if FAT misreads a dish.\n\n'
            'Sourcing-claim chips (light blue)\nWords that say where the food came from or how it was raised or caught: a place (“Santa Barbara,” “Gulf”), a named farm or supplier, a production method (“grass-fed,” “wild,” “farm-raised,” “line-caught”), a certification (MSC, ASC, BAP, Certified Humane), or a grade or breed (Prime, Wagyu, Ibérico). Tap the dish to see what each word means, who defines it, and what it leaves out.\n\n'
            '“No sourcing claim” (gray)\nThe dish names its meat or seafood but says nothing about where it came from or how it was produced. That’s the most common result on fine-dining menus. It isn’t a criticism — it’s the moment to ask.\n\n'
            '“About” notes (outlined)\nBackground on the species or ingredient itself — “about tuna,” “about osetra,” “about foie gras.” A note is not a sourcing claim: “yellowfin tuna” names a species, not a source. Notes appear only for species FAT has a sourced explanation for, so some dishes get one and others don’t. Words like “fresh” also appear as notes rather than claims, because they describe condition, not origin.\n\n'
            'Ask about this dish\nEvery card has a button with two questions for that dish — in a friendly, diner’s voice — worth asking your server out loud. You can also copy them.'),
      ),
      _LearnTopic(
        title: 'What a Menu Can and Can’t Tell You',
        subtitle: 'Why FAT explains menu words',
        body: _text(
            'Menu words are rarely explained.\nCountry-of-origin rules don’t apply to restaurants. The USDA’s rules for claims like “grass-fed” or “raised without antibiotics” cover packaged meat in stores, not menu copy. And words like “local,” “Wagyu,” and “heritage” have no federal definition at all. Nobody explains them at the table, so FAT does.\n\n'
            'So the question is the tool.\nIf you know that “grass-fed” doesn’t say whether the animal was finished on grain, or that “Gulf shrimp” names a body of water rather than a country, you can ask a better question. FAT supplies the words and the questions; the restaurant supplies the facts.\n\n'
            'What a menu usually leaves out.\nSpecies (which snapper?), origin (which country?), method (wild or farmed, and how caught?), the supplier, and whether a certification belongs to the supplier or the restaurant. A 2026 FAT review of 67 Michelin-starred restaurants found that none of their published menus named a boat, cited a seafood certification, or said whether their caviar was wild or farmed.'),
      ),
      _LearnTopic(
        title: 'Meat Words on Menus',
        subtitle: 'Grass-fed, Wagyu, Kobe, Prime, heritage, local, natural',
        body: _text(
            'On packaged meat in stores, USDA reviews most of these claims. On a menu, nobody explains them. Here is what the common words say — and what they don’t.\n\n'
            '• Grass-fed — the animal ate grass. It doesn’t say whether the animal was finished on grain, or how much of its life was on pasture.\n• Grass-finished / 100% grass-fed — grass and forage through to slaughter, with no grain finishing. It doesn’t say where the animal was raised; much grass-finished beef sold in the U.S. is imported.\n• USDA Prime, Choice, Select — quality grades for marbling and maturity. Grade says nothing about breed, feed, origin, or how the animal was raised. “Prime rib” is a cut and need not be Prime grade.\n• Wagyu — Japanese cattle breeds. Japanese Wagyu is graded A1–A5 by the Japan Meat Grading Association. “American Wagyu” is usually a Wagyu-Angus cross, and the share of Wagyu genetics isn’t stated.\n• Kobe — a Japanese regional designation for Tajima-strain cattle from Hyōgo Prefecture. Very little genuine Kobe beef reaches the U.S.; “Kobe-style” is not Kobe beef.\n• Angus / Certified Angus Beef — Angus usually means mostly black-hided cattle, not a DNA test. Certified Angus Beef is a brand program with marbling and size specifications.\n• Heritage, Berkshire, Kurobuta, Ibérico — breed names. They don’t say how the animal was raised, fed, or housed.\n• Local — no legal definition. It can mean one dish or the whole menu, and the distance is up to the kitchen.\n• Natural — on packaged meat, minimally processed with no artificial ingredients. It says nothing about feed, antibiotics, outdoor access, or origin.\n• Humanely raised — no definition on a menu; it doesn’t say whose standard is used. Third-party certifications (Certified Humane, Animal Welfare Approved, Global Animal Partnership) are more specific.\n• A named farm or ranch — someone the kitchen can tell you more about. A name may cover one cut or one dish, and it may be a distributor’s brand rather than a farm.\n• Foie gras — shown as a note, not a sourcing claim. In conventional production the bird is fattened by force-feeding.'),
      ),
      _LearnTopic(
        title: 'Seafood Words on Menus',
        subtitle: 'Wild, farmed, Gulf, day-boat, sustainable, fresh, caviar',
        body: _text(
            'Grocery stores must say whether seafood is wild or farmed and where it came from. Restaurants don’t. That makes the menu wording — and your questions — more important for seafood than for anything else.\n\n'
            '• Wild / wild-caught — caught rather than farmed. It doesn’t say where, how, or whether that fishery is well managed.\n• Farm-raised / farmed — it doesn’t say which country, or whether the farm holds a certification (ASC, BAP).\n• Gulf — the Gulf of Mexico (also called the Gulf of America), fished by U.S. and Mexican boats. It names a body of water, not a country.\n• Line-caught, hook-and-line, day boat, diver — catch methods. Hook-and-line, trap, and hand-diving are generally lower-bycatch; “day boat” means the boat returns the same day. “Diver scallops” is sometimes used for large scallops that were dredged.\n• Sustainable — no legal definition. MSC (wild fisheries), ASC and BAP (farms), and Seafood Watch ratings each use their own standards; ask which one.\n• Fresh — shown as a note. In stores it means never frozen. It doesn’t say how many days since catch; fish frozen at sea can be better than “fresh” fish shipped for days.\n• Caviar — in the U.S., “caviar” alone means sturgeon roe; other roe must name the fish. Most sturgeon caviar today is farmed, but menus rarely say so.\n• A named place (Santa Barbara, Maine, Hokkaido, Copper River) — where the seafood came from, as the supplier describes it. It doesn’t say who caught or farmed it.'),
      ),
      _LearnTopic(
        title: 'Species Notes: The “About” Chips',
        subtitle: 'Why some dishes get a species note and others don’t',
        body: _text(
            'Some seafood names tell you a lot; others hide a lot. FAT adds an “about” note when a dish names a species that FAT has a sourced explanation for — usually because the name is easy to substitute, covers several species, or doesn’t say wild or farmed.\n\n'
            'Species FAT currently explains:\n• Salmon — Atlantic (almost all farmed) vs. Pacific species (king, sockeye, coho)\n• Tuna — bluefin, yellowfin, bigeye, toro; “white tuna” and escolar\n• Snapper and grouper — among the fish most often substituted\n• Sea bass, branzino, Chilean sea bass (toothfish)\n• Yellowtail / hamachi, kanpachi, and shima-aji (striped jack)\n• Halibut, fluke / flounder, and Dover sole\n• Monkfish\n• Shrimp and prawns, crab and “krab,” scallops\n• Uni (sea urchin)\n• Caviar, including osetra, kaluga, and beluga\n• “Catch of the day” and “market fish”\n• Veal and foie gras\n\n'
            'If a dish names a species not on this list, it simply gets no note. That isn’t a judgment about the dish. The general questions still apply: where is it from, and was it wild or farmed?'),
      ),
      _LearnTopic(
        title: 'Where the Law Reaches Menus',
        subtitle: 'Gulf-state seafood origin disclosure',
        body: _text(
            'Federal country-of-origin rules don’t apply to restaurants, but some Gulf states have their own rules (National Fisherman, 2025):\n\n'
            '• Alabama — restaurants must tell diners when shrimp is imported.\n• Louisiana — restaurants must tell diners when shrimp or crawfish is imported.\n• Mississippi — restaurants must disclose imported seafood.\n• Texas — restaurants must disclose imported seafood.\n\n'
            'Set your dining state on the Menu screen and FAT will mention the rule on the dish cards where it applies. If the menu doesn’t say, it’s fair to ask.'),
      ),
      _LearnTopic(
        title: 'How to Ask Your Server or Chef',
        subtitle: 'Friendly questions get the best answers',
        body: _text(
            'Start friendly: “What can you tell me about the fish?” (a Seafood Watch suggestion). Most servers will check with the kitchen, and many chefs are glad to talk about their suppliers.\n\n'
            'Ask two specific questions out loud rather than a list: Why did you choose it? Who raises it, or where was it caught? FAT’s “Ask about this dish” button picks two for each dish. “I’ll check with the kitchen” is a fine answer. Close with: “Thank you — we like knowing where our food comes from.”\n\n'
            'What FAT doesn’t do here\nFAT doesn’t score or grade restaurants, and it never suggests a menu claim is false. It explains what a menu word says and what it leaves unsaid. Learn about your food.'),
      ),
    ],
  ),
];

// ─── Deep links ──────────────────────────────────────────────────────────────

/// Opens the Learn "Service-Case Capture Schema" topic (loose seafood at a
/// counter) directly. Used by the Home loose-fish scan pill's "Learn more" link.
void openServiceCaseLearnTopic(BuildContext context) =>
    _openLearnTopic(context, 'Service-Case Capture Schema');

/// Title of the Learn section for prepared / multi-ingredient foods.
const String preparedFoodsSectionTitle =
    'Prepared Foods: When Meat Is One Ingredient';

/// Opens the Learn "Prepared & Multi-Ingredient Foods" topic, which lives in
/// the Prepared Foods section.
void openPreparedFoodLearnTopic(BuildContext context) =>
    _openLearnTopic(context, 'Prepared & Multi-Ingredient Foods');

/// Opens the Prepared Foods Learn section (its topic list). Used by the Home
/// scan button's "Learn more" link and the How FAT Works paragraph.
void openPreparedFoodsLearnSection(BuildContext context) {
  final section =
      _sections.firstWhere((s) => s.title == preparedFoodsSectionTitle);
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => _LearnSectionScreen(section: section)),
  );
}

/// Section titles and their topic titles, in Table of Contents order. Exposed
/// for tests.
List<(String, List<String>)> learnTableOfContents() => [
      for (final s in _sections) (s.title, [for (final t in s.topics) t.title]),
    ];

/// Body text of a Learn topic (paragraphs joined by blank lines). Exposed for
/// tests.
String? learnTopicText(String title) {
  for (final s in _sections) {
    for (final t in s.topics) {
      if (t.title == title) {
        return t.body.whereType<_Para>().map((p) => p.text).join('\n\n');
      }
    }
  }
  return null;
}

void _openLearnTopic(BuildContext context, String title) {
  final topic = _sections
      .expand((s) => s.topics)
      .firstWhere((t) => t.title == title);
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: topic.screenBuilder ?? (_) => _LearnDetailScreen(topic: topic),
    ),
  );
}

// ─── Main Learn Screen ───────────────────────────────────────────────────────

class LearnScreen extends StatelessWidget {
  const LearnScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _heroHeader()),
          SliverToBoxAdapter(
            child: Container(
              height: 2,
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              color: FATTheme.primaryGreen,
            ),
          ),
          SliverToBoxAdapter(child: _tocHeader()),
          for (final section in _sections)
            SliverToBoxAdapter(child: _sectionHeader(section, context)),
          const SliverToBoxAdapter(child: SizedBox(height: 120)),
        ],
      ),
    );
  }

  Widget _heroHeader() {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
        child: Stack(
          alignment: Alignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.asset(
                'assets/images/hero.jpg',
                height: 200,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Container(
                height: 200,
                width: double.infinity,
                color: Colors.black.withValues(alpha: 0.12),
              ),
            ),
            const Text(
              'LEARN',
              style: TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: 1,
                shadows: [Shadow(blurRadius: 3, color: Colors.black54)],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tocHeader() {
    return const Padding(
      padding: EdgeInsets.fromLTRB(20, 8, 20, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Table of Contents',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
          ),
          SizedBox(height: 4),
          Text(
            'Tap any topic to open it.',
            style: TextStyle(fontSize: 14, color: FATTheme.textSecondary),
          ),
        ],
      ),
    );
  }

  static Widget _sectionHeader(_LearnSection section, BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Text(
              section.title.toUpperCase(),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: FATTheme.textSecondary,
                letterSpacing: 0.8,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: FATTheme.primaryGreen,
              borderRadius: BorderRadius.circular(14),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 0),
            child: Column(
              children: List.generate(section.topics.length, (i) {
                final topic = section.topics[i];
                final isLast = i == section.topics.length - 1;
                return Column(
                  children: [
                    _tocRow(i + 1, topic, context),
                    if (!isLast)
                      const Divider(
                        height: 1,
                        thickness: 1,
                        indent: 48,
                        color: Color(0x40FFFFFF),
                      ),
                  ],
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _tocRow(int number, _LearnTopic topic, BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder:
                topic.screenBuilder ?? (_) => _LearnDetailScreen(topic: topic),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 26,
              child: Text(
                '$number',
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0x8C000000),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    topic.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Colors.black,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    topic.subtitle,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Colors.black.withValues(alpha: 0.6),
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Icon(Icons.chevron_right,
                  size: 18, color: Color(0x66000000)),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Section Screen ──────────────────────────────────────────────────────────

/// One Learn section's topic list, opened from a deep link (the Home scan
/// button's "Learn more"). Same rows as the Table of Contents.
class _LearnSectionScreen extends StatelessWidget {
  final _LearnSection section;
  const _LearnSectionScreen({required this.section});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: FATTheme.primaryGreen,
        foregroundColor: Colors.black,
        elevation: 0,
        title: const Text('Learn',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 40),
        children: [LearnScreen._sectionHeader(section, context)],
      ),
    );
  }
}

// ─── Detail Screen ───────────────────────────────────────────────────────────

class _LearnDetailScreen extends StatelessWidget {
  final _LearnTopic topic;
  const _LearnDetailScreen({required this.topic});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FATTheme.primaryGreen,
      appBar: AppBar(
        backgroundColor: FATTheme.primaryGreen,
        foregroundColor: Colors.black,
        elevation: 0,
        title: Text(
          topic.title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: Colors.black,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              topic.subtitle,
              style: const TextStyle(
                fontSize: 14,
                color: FATTheme.textSecondary,
                fontStyle: FontStyle.italic,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 16),
            for (int i = 0; i < topic.body.length; i++) ...[
              if (i > 0) const SizedBox(height: 16),
              topic.body[i].build(),
            ],
            const SizedBox(height: 28),
            const Center(
              child: Text(
                'farmanimaltransparency.com',
                style: TextStyle(
                  fontSize: 13,
                  color: FATTheme.scanGreen,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
