import 'package:flutter/material.dart';
import '../../../../shared/theme/app_tokens.dart';

/// Loading view for Active Project Workspace (Dev6)
class WorkspaceLoadingView extends StatelessWidget {
  final String message;

  const WorkspaceLoadingView({
    super.key,
    this.message = 'Loading project workspace...',
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 36,
            height: 36,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: AlwaysStoppedAnimation<Color>(AppTokens.navyPrimary),
            ),
          ),
          const SizedBox(height: AppTokens.space16),
          Text(
            message,
            style: const TextStyle(
              fontSize: 14,
              color: AppTokens.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
