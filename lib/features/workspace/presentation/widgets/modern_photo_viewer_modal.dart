import 'package:flutter/material.dart';

import '../../../../shared/theme/app_tokens.dart';
import 'site_photo_image.dart';

/// Full-screen modal photo viewer with zoom (0.9x–4.0x), pan gestures, and metadata (M5-09).
/// Matches prototype `ModernPhotoViewerModal`.
class ModernPhotoViewerModal extends StatefulWidget {
  final List<String> images;
  final int initialIndex;
  final String title;
  final String? subtitle;
  final String? date;

  const ModernPhotoViewerModal({
    super.key,
    required this.images,
    this.initialIndex = 0,
    required this.title,
    this.subtitle,
    this.date,
  });

  static Future<void> show(
    BuildContext context, {
    required String imagePath,
    List<String>? imagePaths,
    int initialIndex = 0,
    required String title,
    String? subtitle,
    String? date,
  }) {
    final list = imagePaths ?? [imagePath];
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.92),
      builder: (ctx) => ModernPhotoViewerModal(
        images: list,
        initialIndex: initialIndex,
        title: title,
        subtitle: subtitle,
        date: date,
      ),
    );
  }

  @override
  State<ModernPhotoViewerModal> createState() => _ModernPhotoViewerModalState();
}

class _ModernPhotoViewerModalState extends State<ModernPhotoViewerModal> {
  late int _currentIndex;
  final TransformationController _transformationController = TransformationController();

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, widget.images.isNotEmpty ? widget.images.length - 1 : 0);
  }

  @override
  void dispose() {
    _transformationController.dispose();
    super.dispose();
  }

  void _resetZoom() {
    _transformationController.value = Matrix4.identity();
  }

  @override
  Widget build(BuildContext context) {
    final hasMultiple = widget.images.length > 1;
    final currentPhoto = widget.images.isNotEmpty ? widget.images[_currentIndex] : '';

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            // Header Bar
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space16,
                vertical: AppTokens.space8,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (widget.subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            widget.subtitle!,
                            style: const TextStyle(
                              color: AppTokens.borderLight,
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (hasMultiple)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: AppTokens.space8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.space8,
                        vertical: AppTokens.space4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                      ),
                      child: Text(
                        '${_currentIndex + 1} / ${widget.images.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  IconButton(
                    tooltip: 'Close photo viewer',
                    icon: const Icon(Icons.close, color: Colors.white, size: 24),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Interactive Zoom Photo Body
            Expanded(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  InteractiveViewer(
                    transformationController: _transformationController,
                    minScale: 0.9,
                    maxScale: 4.0,
                    boundaryMargin: const EdgeInsets.all(AppTokens.space24),
                    child: Center(
                      child: currentPhoto.isNotEmpty
                          ? SitePhotoImage(
                              source: currentPhoto,
                              fit: BoxFit.contain,
                              errorFallback: Container(
                                padding: const EdgeInsets.all(AppTokens.space24),
                                decoration: BoxDecoration(
                                  color: AppTokens.surfaceSecondary,
                                  borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                                ),
                                child: const Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.broken_image_outlined,
                                      color: AppTokens.textMuted,
                                      size: 48,
                                    ),
                                    SizedBox(height: AppTokens.space8),
                                    Text(
                                      'Photo unavailable or draft media',
                                      style: TextStyle(
                                        color: AppTokens.textSecondary,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),

                  // Left Navigation Arrow
                  if (hasMultiple && _currentIndex > 0)
                    Positioned(
                      left: AppTokens.space12,
                      child: CircleAvatar(
                        backgroundColor: Colors.black.withValues(alpha: 0.5),
                        child: IconButton(
                          tooltip: 'Previous photo',
                          icon: const Icon(Icons.chevron_left, color: Colors.white),
                          onPressed: () {
                            _resetZoom();
                            setState(() => _currentIndex--);
                          },
                        ),
                      ),
                    ),

                  // Right Navigation Arrow
                  if (hasMultiple && _currentIndex < widget.images.length - 1)
                    Positioned(
                      right: AppTokens.space12,
                      child: CircleAvatar(
                        backgroundColor: Colors.black.withValues(alpha: 0.5),
                        child: IconButton(
                          tooltip: 'Next photo',
                          icon: const Icon(Icons.chevron_right, color: Colors.white),
                          onPressed: () {
                            _resetZoom();
                            setState(() => _currentIndex++);
                          },
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Footer metadata & reset zoom control
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space16,
                vertical: AppTokens.space12,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (widget.date != null)
                    Text(
                      'Captured: ${widget.date}',
                      style: const TextStyle(
                        color: AppTokens.borderLight,
                        fontSize: 11,
                      ),
                    )
                  else
                    const SizedBox.shrink(),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: AppTokens.constructionOrange,
                    ),
                    onPressed: _resetZoom,
                    icon: const Icon(Icons.refresh, size: 14),
                    label: const Text('Reset Zoom', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

