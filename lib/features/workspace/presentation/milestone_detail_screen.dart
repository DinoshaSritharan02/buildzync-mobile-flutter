import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/storage/file_storage_repository.dart';
import '../../../../core/utils/formatters.dart';
import '../domain/models/active_project_models.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../../../../shared/widgets/owner_ui_kit.dart';
import 'providers/workspace_providers.dart';
import 'screens/project_messages_screen.dart';
import 'widgets/evidence_revision_comparison_modal.dart';
import 'widgets/modern_document_viewer_modal.dart';
import 'widgets/modern_photo_viewer_modal.dart';
import 'widgets/rectification_timeline_widget.dart';
import 'widgets/reinspection_action_panel.dart';
import 'widgets/returned_correction_card.dart';
import 'widgets/site_photo_image.dart';
import 'widgets/workspace_error_view.dart';
import 'widgets/workspace_loading_view.dart';

/// Milestone Detail & Task Photo Verification Screen (`OWN-SCR-020`)
///
/// Implements M5-09:
/// - Phase/stage context & planned target dates
/// - Published task inspection cards with site photo thumbnails
/// - Security rule: Private/unpublished supervisor draft tasks are absent or shielded
/// - Tap-to-zoom interactive photo inspection (0.9x–4.0x)
/// - Accept Work action with confirmation dialog & versioned decision
/// - Flag Issue action with bottom sheet & mandatory note validation
/// - Gated Milestone Quality Sign-Off (unlocked ONLY when all tasks are accepted)
/// - Advisory AI Visual Pre-Check card with disclaimer
class MilestoneDetailScreen extends ConsumerStatefulWidget {
  final String projectId;
  final String milestoneId;

  const MilestoneDetailScreen({
    super.key,
    required this.projectId,
    required this.milestoneId,
  });

  @override
  ConsumerState<MilestoneDetailScreen> createState() => _MilestoneDetailScreenState();
}

class _MilestoneDetailScreenState extends ConsumerState<MilestoneDetailScreen> {
  void _openPhotoViewer({
    required List<String> photos,
    required int initialIndex,
    required String taskTitle,
    String? subtitle,
    DateTime? date,
  }) {
    ModernPhotoViewerModal.show(
      context,
      imagePath: photos[initialIndex],
      imagePaths: photos,
      initialIndex: initialIndex,
      title: '$taskTitle · Photo #${initialIndex + 1}',
      subtitle: subtitle,
      date: date != null ? Formatters.formatDateShort(date) : null,
    );
  }

  void _openEvidenceDocument(ActiveTaskModel task, TaskEvidenceDocumentModel doc) {
    final lowerMime = doc.mimeType.toLowerCase();
    final lowerName = doc.fileName.toLowerCase();
    final isPdf = lowerMime.contains('pdf') || lowerName.endsWith('.pdf');
    final isImage = lowerMime.startsWith('image/') ||
        lowerName.endsWith('.png') ||
        lowerName.endsWith('.jpg') ||
        lowerName.endsWith('.jpeg') ||
        lowerName.endsWith('.webp');
    final assetId = (doc.fileAssetId ?? '').trim().isNotEmpty
        ? doc.fileAssetId!.trim()
        : RegExp(r'/v1/files/([^/?#]+)/download-url', caseSensitive: false)
            .firstMatch(doc.url)
            ?.group(1);

    Future<String> downloadDoc() async {
      final safeName = doc.fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final directory = Directory('${Directory.systemTemp.path}/BuildZync/task_evidence');
      await directory.create(recursive: true);
      final outFile = File('${directory.path}/${task.id}_$safeName');

      if (doc.url.startsWith('data:')) {
        final commaIdx = doc.url.indexOf(',');
        if (commaIdx != -1) {
          final bytes = base64Decode(doc.url.substring(commaIdx + 1));
          await outFile.writeAsBytes(bytes);
          return outFile.path;
        }
      }

      if (assetId != null && assetId.isNotEmpty) {
        final storage = ref.read(fileStorageRepositoryProvider);
        final grant = await storage.getDownloadUrl(Uri.decodeComponent(assetId), inline: false);
        final bytes = await storage.downloadBytesFromUrl(grant.downloadUrl);
        await outFile.writeAsBytes(bytes);
        return outFile.path;
      }

      if (doc.url.startsWith('http://') || doc.url.startsWith('https://')) {
        await Dio().download(doc.url, outFile.path);
        return outFile.path;
      }

      throw StateError('Download URL is unavailable for this document.');
    }

    ModernDocumentViewerModal.show(
      context,
      title: doc.fileName,
      documentType: isPdf
          ? 'Supporting Document (PDF)'
          : (isImage ? 'Supporting Image' : 'Supporting Document'),
      subtitle: 'Task evidence · ${task.title}',
      authorOrIssuer: task.assigneeName,
      publishedAt: task.completedAt,
      fileSize: doc.mimeType,
      isVerified: true,
      previewType: isImage ? 'image' : (isPdf ? 'pdf' : 'document'),
      onDownload: downloadDoc,
    );
  }

  void _confirmAcceptTask(ActiveTaskModel task) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const BzDialogHeader(
          title: 'Accept Task Work',
          icon: Icons.check_circle_outline_rounded,
          iconColor: AppTokens.emeraldDark,
          badgeColor: AppTokens.emeraldLight,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Are you sure you want to verify and accept "${task.title}"?',
              style: const TextStyle(fontSize: 13, color: AppTokens.textPrimary),
            ),
            const SizedBox(height: AppTokens.space8),
            const Text(
              'This certifies that you have reviewed the uploaded site verification photos and accept the completed quality for this task.',
              style: TextStyle(fontSize: 12, color: AppTokens.textSecondary),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTokens.emeraldDark,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.of(ctx).pop();
              final success = await ref.read(workspaceInspectionNotifierProvider.notifier).acceptTask(
                    projectId: widget.projectId,
                    milestoneId: widget.milestoneId,
                    taskId: task.id,
                    version: task.version,
                  );

              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      success
                          ? 'Task "${task.title}" verified and accepted.'
                          : 'Failed to accept task. Please try again.',
                    ),
                    backgroundColor: success ? AppTokens.emeraldDark : AppTokens.dangerRed,
                  ),
                );
              }
            },
            child: const Text('Confirm Accept'),
          ),
        ],
      ),
    );
  }

  void _openFlagIssueModal(ActiveTaskModel task) {
    final titleCtrl = TextEditingController(text: 'Defect: ${task.title}');
    final noteCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppTokens.sheetRadius)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: AppTokens.space20,
          right: AppTokens.space20,
          top: AppTokens.space12,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + AppTokens.space24,
        ),
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Flag Task Quality Issue',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: AppTokens.navyPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      icon: const Icon(Icons.close, color: AppTokens.textMuted),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                Text(
                  'Task: ${task.title}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTokens.constructionOrange,
                  ),
                ),
                const SizedBox(height: AppTokens.space6),
                const Text(
                  'Contractor PM will see this defect on the task card and dispatch a rectification instruction to the site team.',
                  style: TextStyle(fontSize: 12, color: AppTokens.textSecondary),
                ),
                const SizedBox(height: AppTokens.space16),
                TextFormField(
                  controller: titleCtrl,
                  decoration: InputDecoration(
                    labelText: 'Issue Title *',
                    filled: true,
                    fillColor: AppTokens.surfaceSecondary,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      borderSide: const BorderSide(color: AppTokens.borderLight),
                    ),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Please enter an issue title';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppTokens.space12),
                TextFormField(
                  controller: noteCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Defect / Rectification Note *',
                    hintText: 'Describe what needs to be rectified based on the site photos...',
                    filled: true,
                    fillColor: AppTokens.surfaceSecondary,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      borderSide: const BorderSide(color: AppTokens.borderLight),
                    ),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Please enter a detailed rectification note';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppTokens.space20),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTokens.amberDark,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: AppTokens.space12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    ),
                  ),
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    Navigator.pop(ctx);

                    final success = await ref.read(workspaceInspectionNotifierProvider.notifier).flagIssue(
                          projectId: widget.projectId,
                          milestoneId: widget.milestoneId,
                          taskId: task.id,
                          version: task.version,
                          issueTitle: titleCtrl.text.trim(),
                          issueNote: noteCtrl.text.trim(),
                        );

                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            success
                                ? 'Issue flagged to Contractor PM for task rectification.'
                                : 'Failed to flag issue. Please try again.',
                          ),
                          backgroundColor: success ? AppTokens.amberDark : AppTokens.dangerRed,
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.report_problem_rounded, size: 16),
                  label: const Text(
                    'Send Defect to Contractor PM',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _confirmAcceptReinspection(ActiveTaskModel task) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const BzDialogHeader(
          title: 'Accept Reinspection',
          icon: Icons.check_circle_outline_rounded,
          iconColor: AppTokens.emeraldDark,
          badgeColor: AppTokens.emeraldLight,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Accept rectified evidence (Revision v${task.version}) for "${task.title}"?',
              style: const TextStyle(fontSize: 13, color: AppTokens.textPrimary),
            ),
            const SizedBox(height: AppTokens.space8),
            const Text(
              'This certifies that you have reinspected the newly PM-published verification photos and confirm that the flagged defect has been successfully rectified.',
              style: TextStyle(fontSize: 12, color: AppTokens.textSecondary),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTokens.emeraldDark,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.of(ctx).pop();
              final success = await ref
                  .read(workspaceInspectionNotifierProvider.notifier)
                  .reinspectTask(
                    projectId: widget.projectId,
                    milestoneId: widget.milestoneId,
                    taskId: task.id,
                    version: task.version,
                    accept: true,
                  );

              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      success
                          ? 'Reinspected work for "${task.title}" accepted.'
                          : 'Failed to accept reinspection. Please check if revision changed.',
                    ),
                    backgroundColor: success ? AppTokens.emeraldDark : AppTokens.dangerRed,
                  ),
                );
              }
            },
            child: const Text('Confirm Accept'),
          ),
        ],
      ),
    );
  }

  void _openFlagFurtherIssueModal(ActiveTaskModel task) {
    final noteCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppTokens.sheetRadius)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: AppTokens.space20,
          right: AppTokens.space20,
          top: AppTokens.space12,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + AppTokens.space24,
        ),
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Flag Remaining / Further Defect',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: AppTokens.dangerRed,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      icon: const Icon(Icons.close, color: AppTokens.textMuted),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                Text(
                  'Task: ${task.title} (Revision v${task.version})',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTokens.navyPrimary,
                  ),
                ),
                const SizedBox(height: AppTokens.space12),
                TextFormField(
                  controller: noteCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Further Defect Description *',
                    hintText: 'Explain why the rectified evidence does not resolve the defect...',
                    border: OutlineInputBorder(),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Please enter a detailed description of the remaining defect';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppTokens.space20),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTokens.dangerRed,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: AppTokens.space12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    ),
                  ),
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    Navigator.pop(ctx);

                    final success = await ref
                        .read(workspaceInspectionNotifierProvider.notifier)
                        .reinspectTask(
                          projectId: widget.projectId,
                          milestoneId: widget.milestoneId,
                          taskId: task.id,
                          version: task.version,
                          accept: false,
                          furtherIssueNote: noteCtrl.text.trim(),
                        );

                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            success
                                ? 'Further defect flagged to Contractor PM.'
                                : 'Failed to flag further defect.',
                          ),
                          backgroundColor: success ? AppTokens.dangerRed : AppTokens.textSecondary,
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.report_problem_rounded, size: 16),
                  label: const Text(
                    'Submit Further Defect',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openEvidenceComparison(ActiveTaskModel task) async {
    final revisions = await ref.read(workspaceRepositoryProvider).getTaskEvidenceRevisions(
          projectId: widget.projectId,
          milestoneId: widget.milestoneId,
          taskId: task.id,
        );

    if (!mounted) return;

    EvidenceRevisionComparisonModal.show(
      context,
      taskTitle: task.title,
      revisions: revisions,
      currentPhotos: task.verificationPhotos,
      currentVersion: task.version,
      currentCompletionNote: task.completionNote,
    );
  }

  void _confirmAcceptMilestoneQuality(ActiveMilestoneModel ms) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const BzDialogHeader(
          title: 'Sign Off Milestone Quality',
          icon: Icons.verified_rounded,
          iconColor: AppTokens.emeraldDark,
          badgeColor: AppTokens.emeraldLight,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Formally sign off on quality acceptance for "${ms.title}"?',
              style: const TextStyle(fontSize: 13, color: AppTokens.textPrimary),
            ),
            const SizedBox(height: AppTokens.space8),
            const Text(
              'All published tasks in this milestone have been verified and accepted. This records owner quality certification for this construction stage.',
              style: TextStyle(fontSize: 12, color: AppTokens.textSecondary),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTokens.emeraldDark,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.of(ctx).pop();
              final success = await ref
                  .read(workspaceInspectionNotifierProvider.notifier)
                  .acceptMilestoneQuality(
                    projectId: widget.projectId,
                    milestoneId: widget.milestoneId,
                  );

              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      success
                          ? 'Milestone "${ms.title}" formally accepted and certified!'
                          : 'Failed to sign off milestone. Please ensure all tasks are accepted.',
                    ),
                    backgroundColor: success ? AppTokens.emeraldDark : AppTokens.dangerRed,
                  ),
                );
              }
            },
            child: const Text('Confirm Sign-Off'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final queryKey = MilestoneQueryKey(projectId: widget.projectId, milestoneId: widget.milestoneId);
    final milestoneAsync = ref.watch(workspaceMilestoneDetailProvider(queryKey));

    return Scaffold(
      backgroundColor: AppTokens.backgroundLight,
      appBar: AppBar(
        backgroundColor: AppTokens.navyPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
        ),
        title: milestoneAsync.when(
          data: (ms) => Text(
            ms.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
          ),
          loading: () => const Text('Loading Milestone...', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
          error: (_, _) => const Text('Milestone Inspection', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
        ),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        actions: [
          Consumer(
            builder: (context, ref, _) {
              final unread = ref.watch(
                unreadRevisionNotificationsCountProvider(widget.projectId),
              );
              return IconButton(
                icon: Badge(
                  isLabelVisible: unread > 0,
                  label: Text('$unread'),
                  backgroundColor: AppTokens.constructionOrange,
                  child: const Icon(
                    Icons.notifications_outlined,
                    color: Colors.white,
                  ),
                ),
                tooltip: 'Revision Notifications',
                onPressed: () {
                  context.push('/workspace/${widget.projectId}/notifications');
                },
              );
            },
          ),
        ],
      ),
      body: milestoneAsync.when(
        loading: () => const WorkspaceLoadingView(message: 'Loading milestone evidence and site photos...'),
        error: (err, _) => WorkspaceErrorView(
          title: 'Unable to Load Milestone',
          message: err,
          onRetry: () => ref.invalidate(workspaceMilestoneDetailProvider(queryKey)),
          onBack: () => Navigator.of(context).maybePop(),
        ),
        data: (ms) => _buildContent(ms),
      ),
    );
  }

  Widget _buildContent(ActiveMilestoneModel ms) {
    final publishedTasks = ms.tasks.where((t) => t.publishedToOwner).toList();
    final publishedIds = publishedTasks.map((t) => t.id).toSet();
    final scheduleOnlyTasks =
        ms.wbsTasks.where((t) => !t.publishedToOwner && !publishedIds.contains(t.id)).toList();
    final acceptedCount = ms.displayAcceptedTasksCount;
    final totalTasksCount = ms.displayTotalTasksCount;
    final isMilestoneAccepted = ms.status == 'Accepted' ||
        (totalTasksCount > 0 && acceptedCount >= totalTasksCount);
    final isEligibleForSignOff = ms.isEligibleForQualitySignOff;

    return RefreshIndicator(
      color: AppTokens.navyPrimary,
      onRefresh: () async {
        ref.invalidate(workspaceMilestoneDetailProvider(
          MilestoneQueryKey(projectId: widget.projectId, milestoneId: widget.milestoneId),
        ));
        await ref.read(workspaceMilestoneDetailProvider(
          MilestoneQueryKey(projectId: widget.projectId, milestoneId: widget.milestoneId),
        ).future);
      },
      child: ListView(
        padding: const EdgeInsets.all(AppTokens.space16),
        children: [
          // 1. Status Header Card
          _buildMilestoneHeaderCard(ms),
          const SizedBox(height: AppTokens.space12),

          // Milestone Discussion Button (Synced with Contractor WBS Client Chat)
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space16,
                vertical: AppTokens.space12,
              ),
              backgroundColor: AppTokens.surfaceWhite,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
              ),
              side: const BorderSide(
                color: AppTokens.constructionOrange,
                width: 1.25,
              ),
            ),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ProjectMessagesScreen(
                    projectId: widget.projectId,
                    initialTopicPrefix: '[${ms.title}] ',
                  ),
                ),
              );
            },
            icon: const Icon(
              Icons.chat_bubble_outline_rounded,
              color: AppTokens.constructionOrange,
              size: 16,
            ),
            label: const Text(
              'Discuss Milestone with Contractor',
              style: TextStyle(
                color: AppTokens.constructionOrange,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(height: AppTokens.space16),

          // 2. Published Tasks Header & Cards
          _buildTasksSectionHeader(
            acceptedCount: acceptedCount,
            publishedCount: publishedTasks.length,
            totalCount: totalTasksCount,
          ),
          const SizedBox(height: AppTokens.space12),

          if (publishedTasks.isEmpty && scheduleOnlyTasks.isEmpty)
            _buildEmptyTasksCard()
          else ...[
            if (publishedTasks.isNotEmpty)
              ...publishedTasks.map((task) => _buildTaskCard(task, ms)),
            if (scheduleOnlyTasks.isNotEmpty) ...[
              const SizedBox(height: AppTokens.space8),
              _buildScheduleTasksCard(scheduleOnlyTasks),
            ],
          ],

          const SizedBox(height: AppTokens.space20),

          // 4. Milestone Quality Acceptance Action Section
          _buildMilestoneQualitySignOffSection(
            ms: ms,
            isMilestoneAccepted: isMilestoneAccepted,
            isEligible: isEligibleForSignOff,
            acceptedCount: acceptedCount,
            totalCount: totalTasksCount,
          ),
          const SizedBox(height: AppTokens.space32),
        ],
      ),
    );
  }

  Widget _buildMilestoneHeaderCard(ActiveMilestoneModel ms) {
    final phaseLabel = ms.phase ?? 'PHASE ${ms.order.toString().padLeft(2, '0')}';
    final targetDateStr = ms.targetDate != null ? Formatters.formatDateShort(ms.targetDate!) : 'Scheduled';

    Color badgeBg;
    Color badgeColor;
    String statusTitle;
    IconData statusIcon;

    switch (ms.status) {
      case 'Accepted':
        badgeBg = AppTokens.emeraldLight;
        badgeColor = AppTokens.emeraldDark;
        statusTitle = 'Accepted';
        statusIcon = Icons.check_circle_rounded;
        break;
      case 'Reported':
        badgeBg = AppTokens.infoBlueLight;
        badgeColor = AppTokens.infoBlue;
        statusTitle = 'Pending Verification';
        statusIcon = Icons.pending_actions_rounded;
        break;
      case 'Blocked':
        badgeBg = AppTokens.dangerRedLight;
        badgeColor = AppTokens.dangerRed;
        statusTitle = 'Blocked';
        statusIcon = Icons.warning_amber_rounded;
        break;
      case 'InProgress':
      default:
        badgeBg = AppTokens.surfaceSecondary;
        badgeColor = AppTokens.navyPrimary;
        statusTitle = 'In Progress';
        statusIcon = Icons.trending_up;
        break;
    }

    return Container(
      padding: const EdgeInsets.all(AppTokens.space16),
      decoration: BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        border: Border.all(color: AppTokens.borderLight),
        boxShadow: AppTokens.shadowSm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Milestone Stage: $phaseLabel',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTokens.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: AppTokens.space8),
              Flexible(
                flex: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.space8,
                    vertical: AppTokens.space4,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(AppTokens.radiusFull),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, size: 12, color: badgeColor),
                      const SizedBox(width: AppTokens.space4),
                      Text(
                        statusTitle,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: badgeColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space8),
          Text(
            ms.title,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: AppTokens.navyPrimary,
            ),
          ),
          const SizedBox(height: AppTokens.space8),
          Wrap(
            spacing: AppTokens.space12,
            runSpacing: AppTokens.space6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.calendar_today_outlined, size: 13, color: AppTokens.textMuted),
                  const SizedBox(width: AppTokens.space6),
                  Text(
                    'Planned Target: $targetDateStr',
                    style: const TextStyle(fontSize: 12, color: AppTokens.textSecondary),
                  ),
                ],
              ),
              if (ms.acceptedDate != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.verified_rounded, size: 13, color: AppTokens.emeraldDark),
                    const SizedBox(width: AppTokens.space4),
                    Text(
                      'Accepted: ${Formatters.formatDateShort(ms.acceptedDate!)}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTokens.emeraldDark,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTasksSectionHeader({
    required int acceptedCount,
    required int publishedCount,
    required int totalCount,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Expanded(
          child: Text(
            'Tasks & Site Evidence Inspection',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppTokens.navyPrimary,
            ),
          ),
        ),
        const SizedBox(width: AppTokens.space8),
        Flexible(
          flex: 0,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.space8,
              vertical: AppTokens.space4,
            ),
            decoration: BoxDecoration(
              color: AppTokens.surfaceSecondary,
              borderRadius: BorderRadius.circular(AppTokens.radiusFull),
            ),
            child: Text(
              '$acceptedCount / $totalCount Accepted',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppTokens.navyPrimary,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildScheduleTasksCard(List<WbsTaskStatusItem> pendingTasks) {
    return Container(
      padding: const EdgeInsets.all(14.0),
      decoration: BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        border: Border.all(color: AppTokens.borderLight),
        boxShadow: AppTokens.shadowSm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.playlist_add_check_rounded, size: 17, color: AppTokens.navyPrimary),
              SizedBox(width: AppTokens.space6),
              Expanded(
                child: Text(
                  'Work-in-Progress & Upcoming Tasks',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: AppTokens.navyPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Tasks below become inspectable here once site completion evidence is verified by Contractor PM.',
            style: TextStyle(fontSize: 11.5, color: AppTokens.textSecondary),
          ),
          const SizedBox(height: 10.0),
          ...pendingTasks.map((t) {
            final (label, bg, fg, icon) = switch (t.status) {
              'PendingPMVerification' => (
                  'PM Verifying',
                  const Color(0xFFE0E7FF),
                  const Color(0xFF3730A3),
                  Icons.fact_check_outlined,
                ),
              'InProgress' => (
                  'In Progress',
                  const Color(0xFFFEF3C7),
                  AppTokens.amberDark,
                  Icons.engineering_outlined,
                ),
              _ => (
                  'Pending',
                  AppTokens.surfaceSecondary,
                  AppTokens.textSecondary,
                  Icons.schedule_rounded,
                ),
            };
            return Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Row(
                children: [
                  Icon(icon, size: 15, color: fg),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.title,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppTokens.navyPrimary,
                          ),
                        ),
                        Text(
                          t.assigneeName,
                          style: const TextStyle(fontSize: 11, color: AppTokens.textMuted),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(AppTokens.radiusFull),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: fg),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildEmptyTasksCard() {
    return Container(
      padding: const EdgeInsets.all(AppTokens.space24),
      decoration: BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: AppTokens.borderLight),
      ),
      child: const Center(
        child: Column(
          children: [
            Icon(Icons.hourglass_empty_rounded, size: 36, color: AppTokens.textMuted),
            SizedBox(height: AppTokens.space8),
            Text(
              'No published tasks ready for owner inspection yet.',
              style: TextStyle(fontSize: 13, color: AppTokens.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTaskCard(ActiveTaskModel task, ActiveMilestoneModel ms) {
    final hasOpenIssue = task.hasOpenIssue;

    Color cardBorder = AppTokens.borderLight;
    if (task.ownerAccepted) {
      cardBorder = AppTokens.emeraldDark.withValues(alpha: 0.4);
    } else if (hasOpenIssue) {
      cardBorder = AppTokens.dangerRed.withValues(alpha: 0.4);
    } else if (task.verificationPhotos.isNotEmpty) {
      cardBorder = AppTokens.navyPrimary.withValues(alpha: 0.3);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: AppTokens.space12),
      padding: const EdgeInsets.all(14.0),
      decoration: BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        border: Border.all(color: cardBorder, width: 1.2),
        boxShadow: AppTokens.shadowSm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Task Title & Status Pill
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                        color: AppTokens.navyPrimary,
                      ),
                    ),
                    const SizedBox(height: AppTokens.space4),
                    Text(
                      task.assigneeName,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppTokens.space8),
              _buildTaskInspectionBadge(task, hasOpenIssue),
            ],
          ),

          // Completion Note
          if (task.completionNote != null && task.completionNote!.isNotEmpty) ...[
            const SizedBox(height: 10.0),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppTokens.space8),
              decoration: BoxDecoration(
                color: AppTokens.surfaceSecondary,
                borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                border: Border.all(color: AppTokens.borderLight),
              ),
              child: Text(
                task.completionNote!,
                style: const TextStyle(fontSize: 12, color: AppTokens.textPrimary, height: 1.3),
              ),
            ),
          ],

          // Site Verification Photos Horizontal Thumbnails
          if (task.verificationPhotos.isNotEmpty) ...[
            const SizedBox(height: AppTokens.space12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Site Verification Photos (${task.verificationPhotos.length})',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppTokens.navyPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: AppTokens.space8),
                const Flexible(
                  flex: 0,
                  child: Text(
                    'Tap photo to inspect 🔍',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTokens.constructionOrange,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.space8),
            SizedBox(
              height: 94,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: task.verificationPhotos.length,
                separatorBuilder: (_, _) => const SizedBox(width: AppTokens.space8),
                itemBuilder: (context, idx) {
                  final photoPath = task.verificationPhotos[idx];
                  return InkWell(
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    onTap: () => _openPhotoViewer(
                      photos: task.verificationPhotos,
                      initialIndex: idx,
                      taskTitle: task.title,
                      subtitle: task.completionNote,
                      date: task.completedAt,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      child: SizedBox(
                        width: 130,
                        height: 94,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            SitePhotoImage(
                              source: photoPath,
                              fit: BoxFit.cover,
                              errorFallback: Container(
                                color: AppTokens.surfaceSecondary,
                                child: const Icon(
                                  Icons.image_not_supported_outlined,
                                  color: AppTokens.textMuted,
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 4,
                              left: 4,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppTokens.space6,
                                  vertical: AppTokens.space2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.65),
                                  borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                                ),
                                child: Text(
                                  'Photo #${idx + 1} 🔍',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],

          // Supporting Documents Attached Alongside Verification Photos
          if (task.evidenceDocuments.isNotEmpty) ...[
            const SizedBox(height: AppTokens.space12),
            Text(
              'Supporting Documents (${task.evidenceDocuments.length})',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppTokens.navyPrimary,
              ),
            ),
            const SizedBox(height: AppTokens.space8),
            ...task.evidenceDocuments.map(
              (doc) => Padding(
                padding: const EdgeInsets.only(bottom: AppTokens.space6),
                child: Material(
                  color: AppTokens.surfaceSecondary,
                  borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    onTap: () => _openEvidenceDocument(task, doc),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.space12,
                        vertical: AppTokens.space8,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                        border: Border.all(color: AppTokens.borderLight),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.description_outlined,
                            size: 18,
                            color: AppTokens.navyPrimary,
                          ),
                          const SizedBox(width: AppTokens.space8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  doc.fileName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppTokens.navyPrimary,
                                  ),
                                ),
                                Text(
                                  doc.mimeType,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppTokens.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppTokens.space8),
                          const Text(
                            'View',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppTokens.constructionOrange,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],

          // Flagged Defect Alert Box
          if (hasOpenIssue && task.ownerIssueNote != null) ...[
            const SizedBox(height: 10.0),
            Container(
              padding: const EdgeInsets.all(10.0),
              decoration: BoxDecoration(
                color: AppTokens.dangerRedLight,
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                border: Border.all(color: AppTokens.dangerRed.withValues(alpha: 0.3)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.report_problem_rounded, color: AppTokens.dangerRed, size: 16),
                  const SizedBox(width: AppTokens.space6),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'DEFECT FLAGGED TO CONTRACTOR PM',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppTokens.dangerRed,
                          ),
                        ),
                        const SizedBox(height: AppTokens.space2),
                        Text(
                          task.ownerIssueNote!,
                          style: const TextStyle(fontSize: 12, color: AppTokens.textPrimary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Action Buttons: Reinspection / Returned / Accept / Flag Issue
          const SizedBox(height: AppTokens.space12),
          if (task.status == 'ReinspectionRequired' || task.ownerIssueStatus == 'Rectified') ...[
            Consumer(
              builder: (context, ref, _) {
                final actionState = ref.watch(workspaceInspectionNotifierProvider);
                final isLoading = actionState is InspectionActionLoading;
                final isStale = actionState is InspectionActionError &&
                    actionState.errorMessage.contains('Stale');
                return ReinspectionActionPanel(
                  currentVersion: task.version,
                  isLoading: isLoading,
                  isStale: isStale,
                  onCompareEvidence: () => _openEvidenceComparison(task),
                  onAcceptReinspection: () => _confirmAcceptReinspection(task),
                  onFlagFurtherIssue: () => _openFlagFurtherIssueModal(task),
                  onRefreshStale: () => ref.invalidate(
                    workspaceMilestoneDetailProvider(
                      MilestoneQueryKey(
                        projectId: widget.projectId,
                        milestoneId: widget.milestoneId,
                      ),
                    ),
                  ),
                );
              },
            ),
          ] else if (task.status == 'ReturnedCorrection' || task.ownerIssueStatus == 'Returned') ...[
            ReturnedCorrectionCard(returnReason: task.completionNote),
          ] else if (!task.ownerAccepted) ...[
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTokens.emeraldDark,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 10.0),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      ),
                    ),
                    onPressed: () => _confirmAcceptTask(task),
                    icon: const Icon(Icons.check_circle_outline, size: 16),
                    label: const Text(
                      'Accept Task',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(width: AppTokens.space8),
                Flexible(
                  flex: 0,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTokens.amberDark,
                      side: const BorderSide(color: AppTokens.amberDark),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.space12,
                        vertical: 10.0,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      ),
                    ),
                    onPressed: () => _openFlagIssueModal(task),
                    icon: const Icon(Icons.report_problem_outlined, size: 16),
                    label: const Text(
                      'Flag Issue',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ] else ...[
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10.0,
                vertical: AppTokens.space8,
              ),
              decoration: BoxDecoration(
                color: AppTokens.emeraldLight,
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                border: Border.all(color: AppTokens.emeraldDark.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.verified_rounded, size: 16, color: AppTokens.emeraldDark),
                  const SizedBox(width: AppTokens.space6),
                  Expanded(
                    child: Text(
                      task.ownerAcceptedAt != null
                          ? 'Site photos verified & task accepted on ${Formatters.formatDateShort(task.ownerAcceptedAt!)}'
                          : 'Site photos verified & task accepted by Owner',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppTokens.emeraldDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // M5-10: Task-Linked Rectification History Timeline
          Consumer(
            builder: (context, ref, _) {
              final historyAsync = ref.watch(
                taskRectificationHistoryProvider(
                  TaskQueryKey(
                    projectId: widget.projectId,
                    milestoneId: widget.milestoneId,
                    taskId: task.id,
                  ),
                ),
              );
              return historyAsync.maybeWhen(
                data: (entries) => RectificationTimelineWidget(
                  entries: entries,
                  initialExpanded: hasOpenIssue ||
                      task.ownerIssueStatus == 'Rectified' ||
                      task.status == 'ReinspectionRequired',
                ),
                orElse: () => const SizedBox.shrink(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTaskInspectionBadge(ActiveTaskModel task, bool hasOpenIssue) {
    if (task.ownerAccepted) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: AppTokens.space6, vertical: AppTokens.space2),
        decoration: BoxDecoration(
          color: AppTokens.emeraldLight,
          borderRadius: BorderRadius.circular(AppTokens.radiusSm),
        ),
        child: const Text(
          'Accepted by Owner',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTokens.emeraldDark),
        ),
      );
    }
    if (task.status == 'ReinspectionRequired' || task.ownerIssueStatus == 'Rectified') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: AppTokens.space6, vertical: AppTokens.space2),
        decoration: BoxDecoration(
          color: AppTokens.constructionOrangeLight,
          borderRadius: BorderRadius.circular(AppTokens.radiusSm),
        ),
        child: Text(
          'Reinspection (v${task.version})',
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTokens.constructionOrange),
        ),
      );
    }
    if (task.status == 'ReturnedCorrection' || task.ownerIssueStatus == 'Returned') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: AppTokens.space6, vertical: AppTokens.space2),
        decoration: BoxDecoration(
          color: AppTokens.amberLight,
          borderRadius: BorderRadius.circular(AppTokens.radiusSm),
        ),
        child: const Text(
          'Returned for Rework',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTokens.amberDark),
        ),
      );
    }
    if (hasOpenIssue) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: AppTokens.space6, vertical: AppTokens.space2),
        decoration: BoxDecoration(
          color: AppTokens.dangerRedLight,
          borderRadius: BorderRadius.circular(AppTokens.radiusSm),
        ),
        child: const Text(
          'Issue Raised',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTokens.dangerRed),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppTokens.space6, vertical: AppTokens.space2),
      decoration: BoxDecoration(
        color: AppTokens.infoBlueLight,
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
      ),
      child: const Text(
        'Inspect Photos',
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTokens.infoBlue),
      ),
    );
  }

  Widget _buildMilestoneQualitySignOffSection({
    required ActiveMilestoneModel ms,
    required bool isMilestoneAccepted,
    required bool isEligible,
    required int acceptedCount,
    required int totalCount,
  }) {
    if (isMilestoneAccepted) {
      return Container(
        padding: const EdgeInsets.all(14.0),
        decoration: BoxDecoration(
          color: AppTokens.emeraldLight,
          borderRadius: BorderRadius.circular(AppTokens.radiusLg),
          border: Border.all(color: AppTokens.emeraldDark.withValues(alpha: 0.3)),
        ),
        child: const Row(
          children: [
            Icon(Icons.check_circle_rounded, color: AppTokens.emeraldDark, size: 22),
            SizedBox(width: 10.0),
            Expanded(
              child: Text(
                'This milestone is formally accepted and certified by the Project Owner.',
                style: TextStyle(
                  color: AppTokens.emeraldDark,
                  fontWeight: FontWeight.bold,
                  fontSize: 12.5,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!isEligible) ...[
          Container(
            padding: const EdgeInsets.all(AppTokens.space12),
            decoration: BoxDecoration(
              color: AppTokens.amberLight,
              borderRadius: BorderRadius.circular(AppTokens.radiusMd),
              border: Border.all(color: AppTokens.amberDark.withValues(alpha: 0.3)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, color: AppTokens.amberDark, size: 16),
                const SizedBox(width: AppTokens.space8),
                Expanded(
                  child: Text(
                    'All tasks in this milestone must be completed by the site team, verified by PM, and accepted by you ($acceptedCount/$totalCount completed) before formal stage quality sign-off.',
                    style: const TextStyle(fontSize: 12, color: AppTokens.textPrimary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10.0),
        ],
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: isEligible ? AppTokens.emeraldDark : AppTokens.borderLight,
            foregroundColor: isEligible ? Colors.white : AppTokens.textMuted,
            padding: const EdgeInsets.symmetric(vertical: 14.0),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTokens.radiusLg),
            ),
            elevation: isEligible ? 2 : 0,
          ),
          onPressed: isEligible ? () => _confirmAcceptMilestoneQuality(ms) : null,
          icon: const Icon(Icons.verified_rounded, size: 18),
          label: Text(
            isEligible
                ? 'Accept Milestone Work & Sign Off'
                : 'Accept All Tasks First ($acceptedCount/$totalCount)',
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}

