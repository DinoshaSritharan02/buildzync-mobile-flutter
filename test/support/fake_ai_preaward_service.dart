import 'package:buildzync_mobile_flutter/features/projects/domain/models/ai_budget_sanity.dart';
import 'package:buildzync_mobile_flutter/features/projects/domain/models/ai_scope_draft.dart';
import 'package:buildzync_mobile_flutter/features/projects/data/services/i_ai_preaward_service.dart';

/// Development-only Fake Pre-Award AI Service Adapter (AI 02 & AI 03).
/// Returns deterministic, domain-realistic Sri Lankan residential construction scopes
/// and regional cost benchmarks without calling external cloud AI APIs.
class FakeAiPreAwardService implements IAiPreAwardService {
  @override
  Future<AiScopeDraft> generateScopeDraft({
    required String prompt,
    required String locale,
    String? finishTier,
    String? buildingType,
  }) async {
    // Simulate network latency of AI reasoning
    await Future.delayed(const Duration(milliseconds: 600));

    final tier = finishTier ?? 'Semi-Luxury';
    final type = buildingType ?? 'Residential (Two-Storey Villa)';
    final detectedLang = _detectLanguage(prompt, locale);

    final generatedScope = StringBuffer();
    generatedScope.writeln('### 1. Project Overview & Typology');
    generatedScope.writeln(
        '- Construction of a $tier $type conforming to Sri Lankan CIDA standards and local municipal regulations.');
    generatedScope.writeln(
        '- Owner specifications synthesized from brief: "${prompt.trim().isEmpty ? 'Complete turnkey residential villa' : prompt.trim()}".');
    generatedScope.writeln('');

    generatedScope.writeln('### 2. Substructure & Earthworks');
    generatedScope.writeln(
        '- Site clearance, excavation up to firm stratum, anti-termite soil treatment.');
    generatedScope.writeln(
        '- Grade 25/20 reinforced concrete isolated column footings and tie beams with DPC barrier.');
    generatedScope.writeln('');

    generatedScope.writeln('### 3. Superstructure & Masonry');
    generatedScope.writeln(
        '- Grade 25 reinforced concrete columns, lintols, ring beams, and 125mm suspended upper floor slab.');
    generatedScope.writeln(
        '- 9" thick baked clay engineering brick exterior envelope and 4.5" partition walls finished with smooth cement plaster.');
    generatedScope.writeln('');

    generatedScope.writeln('### 4. Roof Structure & Ceiling');
    if (tier.contains('Luxury')) {
      generatedScope.writeln(
          '- Treated Kempas/Teak timber roof trusses with double-sided aluminum foil insulation and glazed terracotta roof tiles.');
    } else {
      generatedScope.writeln(
          '- Zinc-aluminum C-channel light steel roof framing with heat-reflective insulation and Roman profile roofing tiles.');
    }
    generatedScope.writeln('');

    generatedScope.writeln('### 5. Finishes & Joinery');
    if (tier.contains('Luxury')) {
      generatedScope.writeln(
          '- 1200x600mm imported porcelain floor tiles in living areas; teak wood flooring in master bedroom.');
      generatedScope.writeln(
          '- Solid Nadun timber main entrance pivot door and heavy-duty double glazed aluminum windows.');
    } else {
      generatedScope.writeln(
          '- 600x600mm homogeneous vitrified floor tiles with matching skirting throughout interior.');
      generatedScope.writeln(
          '- Treated Teak front door with mahogany internal sash doors and powder-coated aluminum sliding windows.');
    }
    generatedScope.writeln('');

    generatedScope.writeln('### 6. MEP (Mechanical, Electrical, Plumbing)');
    generatedScope.writeln(
        '- Concealed 3-phase wiring with ACL/Kelani copper cables, Schneider Vivace modular switches, and provision for solar PV system.');
    generatedScope.writeln(
        '- Hot & cold CPVC plumbing lines connected to solar water heater with Rocell/American Standard sanitaryware.');

    final keyItems = [
      'Reinforced Grade 25 concrete frame & foundation',
      'Solid clay brick exterior walls with double plaster',
      '$tier tile finishes and timber joinery',
      'Concealed 3-phase electrical & CPVC plumbing lines',
      'Provisions for solar inverter and roof insulation',
    ];

    return AiScopeDraft(
      generatedScope: generatedScope.toString(),
      detectedLanguage: detectedLang,
      keyItems: keyItems,
      summary:
          'Structured turnkey scope generated for $type in $tier finish category.',
      generatedAt: DateTime.now(),
    );
  }

  @override
  Future<AiBudgetSanity> checkBudgetSanity({
    required String district,
    required double areaSqFt,
    required String buildingType,
    required int plannedBudgetMinorUnits,
  }) async {
    await Future.delayed(const Duration(milliseconds: 500));

    // Determine baseline rate per sq ft based on district
    double baseMinRate;
    double baseMaxRate;

    final lowerDistrict = district.toLowerCase();
    if (lowerDistrict.contains('colombo')) {
      baseMinRate = 7200.0;
      baseMaxRate = 9200.0;
    } else if (lowerDistrict.contains('kandy') ||
        lowerDistrict.contains('gampaha') ||
        lowerDistrict.contains('kalutara') ||
        lowerDistrict.contains('galle')) {
      baseMinRate = 6600.0;
      baseMaxRate = 8400.0;
    } else {
      baseMinRate = 5900.0;
      baseMaxRate = 7500.0;
    }

    final double effectiveArea = areaSqFt <= 0 ? 2500.0 : areaSqFt;

    final double benchmarkMinLkr = baseMinRate * effectiveArea;
    final double benchmarkMaxLkr = baseMaxRate * effectiveArea;

    final int calculatedMinMinorUnits = (benchmarkMinLkr * 100).round();
    final int calculatedMaxMinorUnits = (benchmarkMaxLkr * 100).round();

    final double plannedLkr = plannedBudgetMinorUnits / 100.0;

    BudgetSanityStatus status;
    double variancePercentage = 0.0;
    String advisory;

    if (plannedLkr < benchmarkMinLkr) {
      status = BudgetSanityStatus.belowMarket;
      variancePercentage = ((benchmarkMinLkr - plannedLkr) / benchmarkMinLkr) * 100;
      advisory =
          'Your target budget (LKR ${(plannedLkr / 1000000).toStringAsFixed(2)}M) is approximately ${variancePercentage.toStringAsFixed(1)}% below the regional baseline for $district (est. LKR ${(benchmarkMinLkr / 1000000).toStringAsFixed(2)}M – ${(benchmarkMaxLkr / 1000000).toStringAsFixed(2)}M). Contractors may exclude premium finishes or report unpriced items in their BOQs.';
    } else if (plannedLkr > benchmarkMaxLkr) {
      status = BudgetSanityStatus.aboveMarket;
      variancePercentage = ((plannedLkr - benchmarkMaxLkr) / benchmarkMaxLkr) * 100;
      advisory =
          'Your target budget (LKR ${(plannedLkr / 1000000).toStringAsFixed(2)}M) provides a generous allowance (+${variancePercentage.toStringAsFixed(1)}% above typical regional ceiling). This comfortably accommodates luxury finishes, imported sanitaryware, and smart automation.';
    } else {
      status = BudgetSanityStatus.withinMarket;
      variancePercentage = 0.0;
      advisory =
          'Target budget aligns well with current Q4 2026 CIDA residential construction cost indices for $district (~LKR ${baseMinRate.toStringAsFixed(0)}–${baseMaxRate.toStringAsFixed(0)} / sq ft for $effectiveArea sq ft).';
    }

    return AiBudgetSanity(
      status: status,
      benchmarkMinPerSqFtLkr: baseMinRate,
      benchmarkMaxPerSqFtLkr: baseMaxRate,
      calculatedMinBudgetMinorUnits: calculatedMinMinorUnits,
      calculatedMaxBudgetMinorUnits: calculatedMaxMinorUnits,
      variancePercentage: variancePercentage,
      advisoryMessage: advisory,
      confidence: 'High (CIDA Q4 2026 Regional Index)',
      provenance: 'Sri Lanka Institute of Builders (SLIB) & CIDA Historical Bids',
      analyzedAt: DateTime.now(),
    );
  }

  String _detectLanguage(String prompt, String defaultLocale) {
    if (prompt.contains(RegExp(r'[\u0D80-\u0DFF]'))) {
      return 'si'; // Sinhala Unicode block
    }
    if (prompt.contains(RegExp(r'[\u0B80-\u0BFF]'))) {
      return 'ta'; // Tamil Unicode block
    }
    return defaultLocale;
  }
}
