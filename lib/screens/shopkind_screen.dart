import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../interpreter/shopkind_criteria.dart';

/// How the App describes ASPCA ShopKind (Appendix F, screen F.6) — Flutter
/// port of iOS ShopKindView.
///
/// Describes ShopKind as the place to start, lists ASPCA's chicken criteria
/// exactly as published on the read date, and sends the shopper to the live
/// page because the criteria change. It names no product and no tier for a
/// product; see [ShopKindCriteria.match] for the only place a tier is stated.
class ShopKindScreen extends StatelessWidget {
  const ShopKindScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('screen.shopKind'),
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(ShopKindCriteria.title),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: const SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(16),
          child: ShopKindContent(),
        ),
      ),
    );
  }
}

/// Opens the live ASPCA criteria page.
Future<void> openShopKindCriteria() async {
  try {
    await launchUrl(Uri.parse(ShopKindCriteria.criteriaUrl),
        mode: LaunchMode.externalApplication);
  } catch (_) {}
}

/// The ShopKind description itself, without a scroll view, so the Learn tab
/// can embed it.
class ShopKindContent extends StatelessWidget {
  const ShopKindContent({super.key});

  static const _sage = Color(0xFFC5C9BF);

  Widget _tier(String name, List<String> lines) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name,
              style: const TextStyle(
                  fontSize: 17, fontWeight: FontWeight.w900, color: Colors.black)),
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('•',
                      style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.bold,
                          color: Colors.black)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(line,
                        style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.black)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(ShopKindCriteria.title,
            style: TextStyle(
                fontSize: 30, fontWeight: FontWeight.w900, color: Colors.black)),
        const SizedBox(height: 16),
        const Text(ShopKindCriteria.intro,
            style: TextStyle(
                fontSize: 17, fontWeight: FontWeight.w600, color: Colors.black)),
        const SizedBox(height: 16),
        Container(
          key: const Key('shopKindCriteria'),
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _sage,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(ShopKindCriteria.chickenHeading,
                  style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                      color: Colors.black)),
              const SizedBox(height: 12),
              const Text(ShopKindCriteria.breedLine,
                  style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.bold,
                      color: Colors.black)),
              const SizedBox(height: 12),
              _tier(ShopKindTier.bestChoice.rawValue, ShopKindCriteria.bestChoice),
              const SizedBox(height: 12),
              _tier(ShopKindTier.secondBestChoice.rawValue,
                  ShopKindCriteria.secondBestChoice),
              const SizedBox(height: 12),
              Text(ShopKindCriteria.readLine,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.black.withValues(alpha: 0.7))),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text(ShopKindCriteria.checkLive,
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black)),
        const SizedBox(height: 16),
        InkWell(
          key: const Key('shopKindCriteriaLink'),
          onTap: openShopKindCriteria,
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.open_in_new, size: 18, color: Colors.blue),
                  SizedBox(width: 6),
                  Flexible(
                    child: Text(ShopKindCriteria.linkLabel,
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue)),
                  ),
                ],
              ),
              SizedBox(height: 3),
              Text(ShopKindCriteria.criteriaUrlDisplay,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.blue)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(ShopKindCriteria.notFAT,
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.black.withValues(alpha: 0.8))),
      ],
    );
  }
}
