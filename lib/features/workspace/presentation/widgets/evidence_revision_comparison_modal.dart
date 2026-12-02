import 'package:flutter/material.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../../domain/models/published_evidence_revision.dart';
import 'modern_photo_viewer_modal.dart';
import 'site_photo_image.dart';

/// Modal bottom sheet allowing the Project Owner to compare Previous (flagged)
/// evidence photos with Current (rectified) PM-published verification photos.
class EvidenceRevisionComparisonModal extends StatelessWidget {
  final String taskTitle;
  final List<PublishedEvidenceRevision> revisions;
  final List<String> currentPhotos;
  final int currentVersion;
  final String? currentCompletionNote;

  const EvidenceRevisionComparisonModal({
    super.key,
    required this.taskTitle,
    required this.revisions,
    required this.currentPhotos,
    required this.currentVersion,
    this.currentCompletionNote,
  });

  static Future<void> show(
    BuildContext context, {
    required String taskTitle,
    required List<PublishedEvidenceRevision> revisions,
    required List<String> currentPhotos,
    required int currentVersion,
    String? currentCompletionNote,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => EvidenceRevisionComparisonModal(
        taskTitle: taskTitle,
        revisions: revisions,
        currentPhotos: currentPhotos,
        currentVersion: currentVersion,
        currentCompletionNote: currentCompletionNote,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final previousRevision = revisions.isNotEmpty ? revisions.first : null;

    return Container(
      constraints: BoxConstraints(
        maxHeight: mediaQuery.size.height * 0.85,
      ),
      decoration: const BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTokens.radiusXl),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: AppTokens.space12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppTokens.borderMedium,
                borderRadius: BorderRadius.circular(AppTokens.radiusFull),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.space16,
              AppTokens.space12,
              AppTokens.space16,
              AppTokens.space8,
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.compare,
                  color: AppTokens.navyPrimary,
                  size: 22,
                ),
                const SizedBox(width: AppTokens.space8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Evidence Revision Comparison',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppTokens.navyPrimary,
                        ),
                      ),
                      Text(
                        taskTitle,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTokens.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Close revision comparison',
                  icon: const Icon(Icons.close, color: AppTokens.textSecondary),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppTokens.borderLight),

          // Scrollable Comparison Body
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppTokens.space16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Previous Revision Section
                  if (previousRevision != null) ...[
                    _buildRevisionSection(
                      context: context,
                      title: 'Previous Revision (v${previousRevision.revisionNumber})',
                      subtitle: 'Flagged with defect note',
                      badgeColor: AppTokens.dangerRedLight,
                      badgeTextColor: AppTokens.dangerRed,
                      badgeLabel: 'Flagged',
                      photos: previousRevision.photoUrls,
                      note: previousRevision.defectNoteAtRevision,
                      notePrefix: 'Defect Reason:',
                      noteColor: AppTokens.dangerRedLight,
                    ),
                    const SizedBox(height: AppTokens.space20),
                  ],

                  // Current Published Revision Section
                  _buildRevisionSection(
                    context: context,
                    title: 'Current Published Evidence (v$currentVersion)',
                    subtitle: 'Rectified and published by PM for reinspection',
                    badgeColor: AppTokens.emeraldLight,
                    badgeTextColor: AppTokens.emeraldDark,
                    badgeLabel: 'Ready for Reinspection',
                    photos: currentPhotos,
                    note: currentCompletionNote ?? 'Contractor PM published verified rectification.',
                    notePrefix: 'Rectification Summary:',
                    noteColor: AppTokens.emeraldLight.withValues(alpha: 0.5),
                  ),
                ],
              ),
            ),
          ),

          // Done CTA
          Padding(
            padding: EdgeInsets.fromLTRB(
              AppTokens.space16,
              AppTokens.space8,
              AppTokens.space16,
              mediaQuery.padding.bottom + AppTokens.space12,
            ),
            child: SizedBox(
              height: 46,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTokens.navyPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                  ),
                ),
                child: const Text(
                  'Close Comparison',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRevisionSection({
    required BuildContext context,
    required String title,
    required String subtitle,
    required Color badgeColor,
    required Color badgeTextColor,
    required String badgeLabel,
    required List<String> photos,
    String? note,
    String? notePrefix,
    Color? noteColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppTokens.space12),
      decoration: BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        border: Border.all(color: AppTokens.borderLight, width: 1.2),
        boxShadow: AppTokens.shadowSm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppTokens.navyPrimary,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeColor,
                  borderRadius: BorderRadius.circular(AppTokens.radiusFull),
                ),
                child: Text(
                  badgeLabel,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color: badgeTextColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space12),

          // Note Box
          if (note != null && note.isNotEmpty) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppTokens.space8),
              decoration: BoxDecoration(
                color: noteColor ?? AppTokens.surfaceSecondary,
                borderRadius: BorderRadius.circular(AppTokens.radiusSm),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (notePrefix != null)
                    Text(
                      notePrefix,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppTokens.navyDark,
                      ),
                    ),
                  Text(
                    note,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTokens.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTokens.space12),
          ],

          // Photo Gallery Thumbnails
          if (photos.isEmpty)
            const Text(
              'No verification photos attached.',
              style: TextStyle(
                fontSize: 12,
                fontStyle: FontStyle.italic,
                color: AppTokens.textMuted,
              ),
            )
          else
            SizedBox(
              height: 85,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: photos.length,
                separatorBuilder: (context, index) => const SizedBox(width: AppTokens.space8),
                itemBuilder: (ctx, idx) {
                  return GestureDetector(
                    onTap: () {
                      ModernPhotoViewerModal.show(
                        context,
                        imagePath: photos[idx],
                        imagePaths: photos,
                        initialIndex: idx,
                        title: title,
                      );
                    },
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      child: Container(
                        width: 85,
                        height: 85,
                        color: AppTokens.navyPrimary.withValues(alpha: 0.05),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            SitePhotoImage(
                              source: photos[idx],
                              fit: BoxFit.cover,
                              errorFallback: const Center(
                                child: Icon(
                                  Icons.broken_image,
                                  size: 24,
                                  color: AppTokens.textMuted,
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 4,
                              right: 4,
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: const BoxDecoration(
                                  color: Colors.black54,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.zoom_in,
                                  size: 14,
                                  color: Colors.white,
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
      ),
    );
  }
}
