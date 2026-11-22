import 'package:flutter/material.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../../shared/widgets/bz_app_bar.dart';
import '../../../shared/widgets/bz_card.dart';
import '../../../shared/widgets/status_badge.dart';

/// Contractor Directory Screen (OWN-SCR-005)
class ContractorDirectoryScreen extends StatelessWidget {
  const ContractorDirectoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BzAppBar(
        title: 'Find Verified Contractors',
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.space16),
        children: [
          // Search & Filter Box
          TextField(
            decoration: InputDecoration(
              hintText: 'Search by company name, district, or CIDA grade...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                icon: const Icon(Icons.tune),
                onPressed: () {},
              ),
            ),
          ),
          const SizedBox(height: AppTokens.space16),

          // Sample Contractor Card 1
          _buildContractorCard(
            name: 'PrimeBuild Construction Ltd',
            district: 'Colombo & Western Province',
            cidaGrade: 'CIDA C1',
            completedProjects: 48,
            rating: 4.9,
          ),
          const SizedBox(height: AppTokens.space12),

          // Sample Contractor Card 2
          _buildContractorCard(
            name: 'Lanka Heritage Builders',
            district: 'Kandy & Central Province',
            cidaGrade: 'CIDA C2',
            completedProjects: 32,
            rating: 4.8,
          ),
          const SizedBox(height: AppTokens.space12),

          // Sample Contractor Card 3
          _buildContractorCard(
            name: 'Southern Coastal Engineering',
            district: 'Galle & Matara',
            cidaGrade: 'CIDA C3',
            completedProjects: 21,
            rating: 4.7,
          ),
        ],
      ),
    );
  }

  Widget _buildContractorCard({
    required String name,
    required String district,
    required String cidaGrade,
    required int completedProjects,
    required double rating,
  }) {
    return BzCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(
                    fontSize: AppTokens.fontSizeCardTitle,
                    fontWeight: FontWeight.bold,
                    color: AppTokens.textPrimary,
                  ),
                ),
              ),
              const StatusBadge(status: 'VERIFIED'),
            ],
          ),
          const SizedBox(height: AppTokens.space4),
          Text(
            district,
            style: const TextStyle(fontSize: AppTokens.fontSizeCaption, color: AppTokens.textSecondary),
          ),
          const SizedBox(height: AppTokens.space12),
          Row(
            children: [
              _buildBadge(cidaGrade, AppTokens.navyPrimary),
              const SizedBox(width: AppTokens.space8),
              _buildBadge('$completedProjects Projects', AppTokens.textSecondary),
              const Spacer(),
              const Icon(Icons.star, size: 16, color: AppTokens.amber),
              const SizedBox(width: AppTokens.space4),
              Text(
                rating.toString(),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppTokens.fontSizeSecondaryBody),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppTokens.surfaceSecondary,
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: AppTokens.fontSizeBadge, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }
}
