import 'package:flutter/material.dart';
import '../interpreter/disclosure_status.dart';
import '../theme/fat_theme.dart';
import 'learn_screen.dart';

/// Dedicated "How FAT works" page — Flutter port of iOS HowFATWorksView.
///
/// The full methodology explainer that used to live inline on the Home screen.
/// Split out so Home leads with the action (scan / look up) and the at-a-glance
/// read, with the method one tap away. Opens on a disclosure-first frame: FAT
/// reports what a label discloses across 16 categories and how well each claim
/// is backed — it is not a verdict on the food.
class HowFATWorksScreen extends StatelessWidget {
  const HowFATWorksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        title: const Text('How FAT Works',
            style: TextStyle(fontWeight: FontWeight.w900)),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _independenceCard(),
              const SizedBox(height: 12),
              _disclosureCard(),
              const SizedBox(height: 20),

              _sectionHeader('How FAT Reads a Label'),
              const SizedBox(height: 10),
              const Text(
                'Every FAT read runs the same three steps below — each asks a different question about the label:',
                style: TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 16),
              _stepCard(1, 'What is disclosed?',
                  'We read the label and check which of 16 transparency categories are addressed — species, brand, processor, feed, welfare, hormones, organic, age at slaughter, country of origin, supply-chain intermediaries, and so on. Each category gets one of six statuses, from Fully disclosed to Not examined.'),
              const SizedBox(height: 16),
              _stepCard(2, 'What evidence supports the claim?',
                  'A claim can rest on one of five types of evidence: independent certification against identified standards; USDA AMS Process Verified, against process points the company specified; FSIS label approval based on submitted documentation; a producer statement; or supporting evidence unknown. These are types of evidence, not a ranking. FAT never assumes what a producer sent to USDA: if it does not know, it says the supporting evidence is unknown. Required label basics — including USDA poultry class names such as Broiler or Roaster (9 CFR 381.170) — are naming standards and show no evidence type.'),
              const SizedBox(height: 16),
              _stepCard(3, 'Who stands behind the label?',
                  'The processor and its USDA / FDA enforcement record (recalls, residue violations, humane-handling actions, FDA import alerts), the brand owner and the corporate parent, foreign-ownership status, and economic concentration / HHI for the supply chain. The label is one source of information; the public record is another.'),
              const SizedBox(height: 16),
              Text(
                'Same model documented at farmanimaltransparency.com/learn-how-to-read-meat-labels/.',
                style: TextStyle(
                    fontSize: 13,
                    color: Colors.black.withAlpha(165),
                    fontStyle: FontStyle.italic),
              ),

              const SizedBox(height: 20),
              _sectionHeader('How to Read a FAT Card'),
              const SizedBox(height: 10),
              _readRow(Icons.bar_chart,
                  'The meter shows how many of the categories FAT examined are fully disclosed. Fuller means more open — not "better."'),
              _readRow(Icons.shield_outlined,
                  'Under the count, every card says: Disclosure completeness — not a quality, safety or welfare rating.'),
              _readRow(Icons.verified,
                  'The last line names the type of evidence behind the disclosed claims. The types are not a ranking.'),
              const SizedBox(height: 6),
              const Text(
                'A count, not a grade. FAT rates the disclosure — never the food.',
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: FATTheme.scanGreen),
              ),

              const SizedBox(height: 20),
              _sectionHeader('The Six Statuses'),
              const SizedBox(height: 10),
              const Text(
                'Every category on the results screen carries one of six statuses. Each has its own label and color, and the same one always means the same thing.',
                style: TextStyle(fontSize: 15),
              ),
              const SizedBox(height: 8),
              _lightRow(
                  const Color(0xFF34A853),
                  DisclosureDisplayStatus.fullyDisclosed.label,
                  DisclosureDisplayStatus.fullyDisclosed.explanation),
              _lightRow(
                  const Color(0xFFCA8A04),
                  DisclosureDisplayStatus.partiallyDisclosed.label,
                  DisclosureDisplayStatus.partiallyDisclosed.explanation),
              _lightRow(
                  const Color(0xFFDC2626),
                  DisclosureDisplayStatus.notDisclosed.label,
                  DisclosureDisplayStatus.notDisclosed.explanation),
              _lightRow(
                  const Color(0xFF2563EB),
                  DisclosureDisplayStatus.notApplicable.label,
                  '${DisclosureDisplayStatus.notApplicable.explanation} A store-cut item under the USDA retail exemption is marked this way.'),
              _lightRow(
                  const Color(0xFF6B7280),
                  DisclosureDisplayStatus.notExamined.label,
                  '${DisclosureDisplayStatus.notExamined.explanation} On a category row this reads “${DisclosureWording.notVisible}”.'),
              _lightRow(
                  const Color(0xFF7E22CE),
                  DisclosureDisplayStatus.conflictingEvidence.label,
                  DisclosureDisplayStatus.conflictingEvidence.explanation),
              const SizedBox(height: 8),
              const Text(
                'A result opens with the count out of all 16 categories, for example “9 of 16 categories disclosed”. The line under it counts only the categories that apply and that FAT could examine, for example “9 of 12 examined”. For a food with meat or seafood as one ingredient, the opening count leaves out the categories that do not apply. ${DisclosureWording.ratingDisclaimer}',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.black),
              ),

              const SizedBox(height: 20),
              _sectionHeader('More About FAT'),
              const SizedBox(height: 12),
              _paragraphView(1, 'How It Works',
                  'Scan a meat, poultry, or seafood label with your phone. FAT runs the three steps automatically and reports what the label discloses across 16 categories and how well each claim is backed.'),
              const SizedBox(height: 12),
              _paragraphView(2, 'Transparency Categories',
                  'FAT evaluates species, breed, origin, feed, grazing practices, living conditions, outdoor access, animal welfare, antibiotics, hormones, slaughter practices, and processor information.'),
              const SizedBox(height: 12),
              _paragraphView(3, 'Processor & Enforcement Data',
                  'When a USDA establishment number is found on the label, FAT retrieves public USDA inspection data including recalls, administrative actions, humane handling violations, quarterly enforcement reports, chemical residue violations, and pathogen testing results.'),
              const SizedBox(height: 12),
              _paragraphView(4, 'Lookup',
                  'Can\'t scan a label? The Lookup tab lets you search three ways: enter a USDA establishment number to view processor details and enforcement history, search by meat brand to see corporate ownership and market concentration for companies like Tyson, Smithfield, JBS, and Perdue, or search by seafood brand to see corporate ownership, sourcing regions, processing plant locations, fleet information, and sustainability certifications for brands like Gorton\'s, StarKist, and Bumble Bee.'),
              const SizedBox(height: 12),
              _paragraphView(5, 'Questions?',
                  'Have a question about a scan result? Tap the Questions button on any results page to send the details directly to FAT for review.'),
              const SizedBox(height: 12),
              _paragraphView(6, 'History & Saved Scans',
                  'Access your saved evaluations anytime in the History tab. For seafood-specific topics — how FAT reads seafood labels, the USDA-vs-FDA regulatory fork, wild-caught vs farmed, and the parent-company brand database — see the Learn tab.'),
              const SizedBox(height: 12),
              _paragraphView(7, 'The Retail Exemption',
                  'When meat is cut, ground, or repackaged behind the counter at a grocery store, USDA\'s retail store exemption (21 U.S.C. 661(c)(2); 9 CFR 303.1(d)) applies: the store is not an official establishment and has no establishment number to print, so its scale label legitimately carries none. FAT detects the in-store scale label and marks the establishment-dependent categories — Processor, the USDA inspection mark, and Supply-Chain Intermediaries — “not applicable” in blue rather than “not disclosed” in red. Scoring a store-packaged tray the same as a national-brand package it controls would misattribute the gap: it belongs to the regulatory design, not to the store. For ground beef, the store must still keep its supplier\'s establishment numbers in a grinder\'s log (9 CFR 320.1) — so the answer exists at the counter even when it isn\'t on the label.'),
              const SizedBox(height: 12),
              _paragraphView(8, 'Prepared & Multi-Ingredient Foods',
                  'A canned stew, a frozen pizza, or a chicken noodle soup is not a single-animal product, so FAT reads it in a separate Prepared / Multi-Ingredient lane. Species is read as a list of every meat, poultry, or seafood ingredient named. The per-animal categories — breed, farm, age at slaughter, feed, welfare, medicine, hormones — are marked “not applicable” in blue: no U.S. labeling regulation requires a prepared-food maker to disclose them for ingredient meat, so the gap belongs to the regulatory design, not the brand. Jurisdiction forks the same way catfish does on the seafood side: a product with enough meat (roughly 3% raw / 2% cooked) is USDA-regulated and carries a legend plus an establishment number — which identifies the final assembler, not the slaughterhouse of the meat inside — while below those thresholds the product is FDA-regulated and legally carries neither mark. Labels don\'t state the meat percentage, so when no legend or establishment number is found, FAT infers FDA jurisdiction — if the legend is on a panel that wasn\'t scanned, rescan it. Voluntary claims like “made with organic chicken” still count and still earn their credibility tier.'),
              const SizedBox(height: 8),
              // Learn link — opens the Prepared Foods Learn section.
              GestureDetector(
                key: const Key('howFatWorks.preparedLearnMore'),
                behavior: HitTestBehavior.opaque,
                onTap: () => openPreparedFoodsLearnSection(context),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  child: Row(
                    children: [
                      Icon(Icons.menu_book, size: 16, color: FATTheme.scanGreen),
                      SizedBox(width: 6),
                      Flexible(
                        child: Text(HowFATWorksText.preparedLearnMore,
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: FATTheme.scanGreen,
                                decoration: TextDecoration.underline,
                                decorationColor: FATTheme.scanGreen)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Independence card (its own pill, above the explainer) ─────────────────

  Widget _independenceCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: FATTheme.primaryGreen,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Text(
        'Independent · No ads · No sponsors. FAT reports disclosure, not the product — so there is nothing for a brand to buy its way out of.',
        style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: FATTheme.scanGreen),
      ),
    );
  }

  // ── Disclosure-first explainer card ───────────────────────────────────────

  Widget _disclosureCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: FATTheme.primaryGreen,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'FAT reports what a label discloses across 16 transparency categories, and how well each claim is backed. It is not a rating of the food — it tells you how much the brand chose to tell you.',
            style: TextStyle(fontSize: 15),
          ),
          SizedBox(height: 10),
          // The FSIS-baseline line now earns its place: it is the reason a low
          // disclosure count is never a safety concern.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(top: 1),
                child: Icon(Icons.shield_outlined,
                    size: 18, color: FATTheme.scanGreen),
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'A low count is never a safety flag: every federally inspected meat and catfish product already meets USDA minimums — inspection, safe handling, and a truthful name. FAT only reads what the brand adds above that floor.',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Reused card builders (moved from HomeScreen) ──────────────────────────

  Widget _sectionHeader(String text) => Text(text,
      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900));

  Widget _stepCard(int number, String title, String body) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: FATTheme.primaryGreen,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
                color: FATTheme.scanGreen, shape: BoxShape.circle),
            child: Text('$number',
                style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: Colors.white)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w900)),
                const SizedBox(height: 6),
                Text(body, style: const TextStyle(fontSize: 15)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _readRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 18, color: FATTheme.scanGreen),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: const TextStyle(fontSize: 14)),
          ),
        ],
      ),
    );
  }

  Widget _lightRow(Color color, String label, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: CircleAvatar(radius: 9, backgroundColor: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
                Text(text, style: const TextStyle(fontSize: 14)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _paragraphView(int number, String title, String body) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: FATTheme.primaryGreen,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$number. ',
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w900)),
              Expanded(
                child: Text(title,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w900)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(body, style: const TextStyle(fontSize: 16)),
        ],
      ),
    );
  }
}

/// How FAT Works copy shared with iOS.
class HowFATWorksText {
  HowFATWorksText._();
  static const String preparedLearnMore =
      'Learn more: “Prepared Foods: When Meat Is One Ingredient”';
}
