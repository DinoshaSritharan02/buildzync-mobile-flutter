import 'package:flutter/material.dart';

import '../../../../shared/theme/app_tokens.dart';

/// Quick Action Tiles Grid (OWN-SCR-018)
/// Provides shortcuts into Progress, Documents, Finance, Decisions, and Messages tabs.
class QuickActionsGrid extends StatelessWidget {
  final ValueChanged<int> onTabSelected;

  const QuickActionsGrid({super.key, required this.onTabSelected});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.bolt_outlined, size: 18, color: AppTokens.navyPrimary),
            SizedBox(width: AppTokens.space8),
            Text(
              'Quick Actions',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTokens.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.space12),
        _buildActionTile(
          title: 'Progress & Photos',
          subtitle: 'Site inspections',
          icon: Icons.camera_alt_outlined,
          color: AppTokens.infoBlue,
          onTap: () => onTabSelected(1),
        ),
        const SizedBox(height: AppTokens.space8),
        _buildActionTile(
          title: 'Drawings & Vault',
          subtitle: 'Controlled plans',
          icon: Icons.folder_open_outlined,
          color: AppTokens.navyPrimary,
          onTap: () => onTabSelected(2),
        ),
        const SizedBox(height: AppTokens.space8),
        _buildActionTile(
          title: 'Payment Claims',
          subtitle: 'Payment proofs',
          icon: Icons.receipt_long_outlined,
          color: AppTokens.emeraldDark,
          onTap: () => onTabSelected(3),
        ),
        const SizedBox(height: AppTokens.space8),
        _buildActionTile(
          title: 'Finish Decisions',
          subtitle: 'Material choices',
          icon: Icons.how_to_reg_outlined,
          color: AppTokens.amberDark,
          onTap: () => onTabSelected(4),
        ),
      ],
    );
  }

  Widget _buildActionTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space16,
          vertical: AppTokens.space12,
        ),
        decoration: BoxDecoration(
          color: AppTokens.surfaceWhite,
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          border: Border.all(color: AppTokens.borderLight),
          boxShadow: AppTokens.shadowSm,
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(AppTokens.space8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppTokens.radiusSm),
              ),
              child: Icon(icon, size: 22, color: color),
            ),
            const SizedBox(width: AppTokens.space8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppTokens.textPrimary,
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: AppTokens.space2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTokens.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              size: 22,
              color: AppTokens.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
