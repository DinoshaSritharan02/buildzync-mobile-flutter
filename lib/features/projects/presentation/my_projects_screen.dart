import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/routes/route_paths.dart';
import '../../../core/utils/formatters.dart';
import '../../../mock/fixtures/active_project_fixture.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../../shared/widgets/bz_app_bar.dart';
import '../../../shared/widgets/bz_card.dart';
import '../../../shared/widgets/dual_progress_bar.dart';
import '../../../shared/widgets/status_badge.dart';

/// My Projects Screen (OWN-SCR-007)
class MyProjectsScreen extends StatelessWidget {
  const MyProjectsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final activeProject = ActiveProjectFixture.colomboVilla;

    return Scaffold(
      appBar: BzAppBar(
        title: 'My Projects',
        showBackButton: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            tooltip: 'Account & Profile',
            onPressed: () => context.push(RoutePaths.profile),
          ),
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Project Intake Wizard (M2-06) coming next!')),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.space16),
        children: [
          const Text(
            'Active Projects',
            style: TextStyle(
              fontSize: AppTokens.fontSizeSectionHeading,
              fontWeight: FontWeight.bold,
              color: AppTokens.textPrimary,
            ),
          ),
          const SizedBox(height: AppTokens.space12),

          // Active Project Card -> Navigates to Dev6's Workspace
          BzCard(
            onTap: () {
              context.go(
                RoutePaths.workspace.replaceFirst(':projectId', activeProject.id),
              );
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        activeProject.title,
                        style: const TextStyle(
                          fontSize: AppTokens.fontSizeCardTitle,
                          fontWeight: FontWeight.bold,
                          color: AppTokens.textPrimary,
                        ),
                      ),
                    ),
                    StatusBadge(status: activeProject.status),
                  ],
                ),
                const SizedBox(height: AppTokens.space4),
                Text(
                  '${activeProject.contractorName} (${activeProject.contractorGrade})',
                  style: const TextStyle(
                    fontSize: AppTokens.fontSizeSecondaryBody,
                    color: AppTokens.textSecondary,
                  ),
                ),
                const SizedBox(height: AppTokens.space8),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined, size: 14, color: AppTokens.textMuted),
                    const SizedBox(width: AppTokens.space4),
                    Text(
                      activeProject.siteLocation,
                      style: const TextStyle(fontSize: AppTokens.fontSizeCaption, color: AppTokens.textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: AppTokens.space12),
                DualProgressBar(
                  reportedProgress: activeProject.reportedProgress,
                  acceptedProgress: activeProject.acceptedProgress,
                ),
                const SizedBox(height: AppTokens.space12),
                const Divider(),
                const SizedBox(height: AppTokens.space8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Value: ${Formatters.formatLkr(activeProject.contractAmountMinorUnits)}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTokens.navyPrimary,
                      ),
                    ),
                    const Row(
                      children: [
                        Text(
                          'Open Workspace',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTokens.infoBlue,
                          ),
                        ),
                        Icon(Icons.arrow_forward_ios, size: 12, color: AppTokens.infoBlue),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space24),

          const Text(
            'Tenders & Drafts',
            style: TextStyle(
              fontSize: AppTokens.fontSizeSectionHeading,
              fontWeight: FontWeight.bold,
              color: AppTokens.textPrimary,
            ),
          ),
          const SizedBox(height: AppTokens.space12),

          // Sample Draft / Tender Card
          BzCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Kandy Holiday Bungalow',
                      style: TextStyle(
                        fontSize: AppTokens.fontSizeCardTitle,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    StatusBadge(status: 'TENDER'),
                  ],
                ),
                const SizedBox(height: AppTokens.space4),
                const Text(
                  'Peradeniya, Kandy • 3 Bids Received',
                  style: TextStyle(fontSize: AppTokens.fontSizeCaption, color: AppTokens.textSecondary),
                ),
                const SizedBox(height: AppTokens.space12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Est. Budget: LKR 18.5M', style: TextStyle(fontSize: AppTokens.fontSizeSecondaryBody, fontWeight: FontWeight.w500)),
                    TextButton(
                      onPressed: () {},
                      child: const Text('Review Quotes'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
