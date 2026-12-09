import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/services/native_document_tools_service.dart';
import '../../../../shared/theme/app_tokens.dart';

enum _ResolvedDocumentKind {
  none,
  image,
  pdf,
  text,
  externalOnly,
}

/// Interactive Document Preview & Download Modal conforming to BuildZync prototype.
/// Supports in-app image zoom, native Android multi-page PDF rendering, readable
/// text preview, external app opening, and real Downloads export.
class ModernDocumentViewerModal extends StatefulWidget {
  final String title;
  final String documentType;
  final String? subtitle;
  final String? authorOrIssuer;
  final DateTime? publishedAt;
  final String fileSize;
  final bool isVerified;
  final bool isDownloadPermitted;
  final String? previewAssetPath;
  final String previewType; // 'image', 'pdf', 'document', 'unsupported'
  final String? documentCode;
  final int? revisionNumber;
  final Future<String> Function()? onDownload;

  const ModernDocumentViewerModal({
    super.key,
    required this.title,
    this.documentType = 'PDF Document',
    this.subtitle,
    this.authorOrIssuer,
    this.publishedAt,
    this.fileSize = '2.4 MB',
    this.isVerified = true,
    this.isDownloadPermitted = true,
    this.previewAssetPath,
    this.previewType = 'image',
    this.documentCode,
    this.revisionNumber,
    this.onDownload,
  });

  static Future<void> show(
    BuildContext context, {
    required String title,
    String documentType = 'PDF Document',
    String? subtitle,
    String? authorOrIssuer,
    DateTime? publishedAt,
    String fileSize = '2.4 MB',
    bool isVerified = true,
    bool isDownloadPermitted = true,
    String? previewAssetPath,
    String previewType = 'image',
    String? documentCode,
    int? revisionNumber,
    Future<String> Function()? onDownload,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => ModernDocumentViewerModal(
        title: title,
        documentType: documentType,
        subtitle: subtitle,
        authorOrIssuer: authorOrIssuer,
        publishedAt: publishedAt,
        fileSize: fileSize,
        isVerified: isVerified,
        isDownloadPermitted: isDownloadPermitted,
        previewAssetPath: previewAssetPath,
        previewType: previewType,
        documentCode: documentCode,
        revisionNumber: revisionNumber,
        onDownload: onDownload,
      ),
    );
  }

  @override
  State<ModernDocumentViewerModal> createState() => _ModernDocumentViewerModalState();
}

class _ModernDocumentViewerModalState extends State<ModernDocumentViewerModal> {
  bool _isDownloading = false;
  bool _isLoadingPreview = false;
  String? _previewLoadError;
  String? _resolvedFilePath;
  Uint8List? _loadedBytes;
  _ResolvedDocumentKind _resolvedKind = _ResolvedDocumentKind.none;
  List<String> _pdfPagePaths = const [];
  int _totalPdfPages = 0;
  int _currentPageIndex = 0;
  PageController? _pageController;

  @override
  void initState() {
    super.initState();
    if (widget.previewType != 'unsupported' &&
        widget.previewAssetPath == null &&
        widget.onDownload != null &&
        widget.isDownloadPermitted) {
      _loadRemotePreview();
    }
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  Future<void> _loadRemotePreview() async {
    setState(() {
      _isLoadingPreview = true;
      _previewLoadError = null;
    });

    try {
      final path = await widget.onDownload!();
      if (!mounted) return;

      final file = File(path);
      if (!file.existsSync()) {
        setState(() {
          _isLoadingPreview = false;
          _previewLoadError = 'Document file could not be read from cache.';
        });
        return;
      }

      final bytes = await file.readAsBytes();
      if (!mounted) return;

      final kind = _detectDocumentKind(bytes, path);
      List<String> renderedPages = const [];
      int totalPages = 0;

      if (kind == _ResolvedDocumentKind.pdf && NativeDocumentToolsService.isAndroidSupported) {
        final pdfResult = await NativeDocumentToolsService.renderPdfPages(path);
        if (!mounted) return;
        if (pdfResult != null && pdfResult.pageImagePaths.isNotEmpty) {
          renderedPages = pdfResult.pageImagePaths;
          totalPages = pdfResult.pageCount;
          _pageController?.dispose();
          _pageController = PageController();
        }
      }

      setState(() {
        _resolvedFilePath = path;
        _loadedBytes = bytes;
        _resolvedKind = kind;
        _pdfPagePaths = renderedPages;
        _totalPdfPages = totalPages;
        _currentPageIndex = 0;
        _isLoadingPreview = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingPreview = false;
        _previewLoadError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  _ResolvedDocumentKind _detectDocumentKind(Uint8List bytes, String filePath) {
    final lowerPath = filePath.toLowerCase();
    final lowerTitle = widget.title.toLowerCase();

    if (_hasImageMagicBytes(bytes) ||
        lowerPath.endsWith('.png') ||
        lowerPath.endsWith('.jpg') ||
        lowerPath.endsWith('.jpeg') ||
        lowerPath.endsWith('.webp') ||
        lowerPath.endsWith('.gif')) {
      return _ResolvedDocumentKind.image;
    }

    if (_hasPdfMagicBytes(bytes)) {
      return _ResolvedDocumentKind.pdf;
    }

    if (lowerPath.endsWith('.txt') || lowerPath.endsWith('.log') || lowerPath.endsWith('.csv') || _isReadableUtf8Text(bytes)) {
      return _ResolvedDocumentKind.text;
    }

    if (lowerPath.endsWith('.pdf') || lowerTitle.endsWith('.pdf') || widget.previewType == 'pdf') {
      return _ResolvedDocumentKind.pdf;
    }

    return _ResolvedDocumentKind.externalOnly;
  }

  bool _hasPdfMagicBytes(Uint8List bytes) {
    if (bytes.length < 5) return false;
    return bytes[0] == 0x25 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x44 &&
        bytes[3] == 0x46 &&
        bytes[4] == 0x2D; // %PDF-
  }

  bool _hasImageMagicBytes(Uint8List bytes) {
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return true; // PNG
    }
    if (bytes.length >= 3 && bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
      return true; // JPEG
    }
    if (bytes.length >= 6 &&
        bytes[0] == 0x47 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x38) {
      return true; // GIF
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return true; // WEBP
    }
    return false;
  }

  bool _isReadableUtf8Text(Uint8List bytes) {
    if (bytes.isEmpty || bytes.length > 512 * 1024) return false;
    // Reject binary files containing NUL or ZIP headers (PK..)
    if (bytes.length >= 2 && bytes[0] == 0x50 && bytes[1] == 0x4B) return false;
    for (final b in bytes) {
      if (b == 0) return false;
    }
    try {
      final text = utf8.decode(bytes);
      return text.trim().isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  String _guessMimeType() {
    if (_resolvedKind == _ResolvedDocumentKind.pdf) return 'application/pdf';
    if (_resolvedKind == _ResolvedDocumentKind.text) return 'text/plain';
    final path = (_resolvedFilePath ?? widget.title).toLowerCase();
    if (path.endsWith('.png')) return 'image/png';
    if (path.endsWith('.jpg') || path.endsWith('.jpeg')) return 'image/jpeg';
    if (path.endsWith('.webp')) return 'image/webp';
    if (path.endsWith('.docx')) {
      return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
    }
    if (path.endsWith('.doc')) return 'application/msword';
    if (path.endsWith('.xlsx')) {
      return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
    }
    return 'application/pdf';
  }

  String _suggestedExportFileName() {
    if (_resolvedFilePath != null && _resolvedFilePath!.isNotEmpty) {
      final name = _resolvedFilePath!.split(Platform.pathSeparator).last;
      if (name.isNotEmpty) return name;
    }
    final base = (widget.documentCode?.isNotEmpty == true ? widget.documentCode! : widget.title)
        .replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    if (base.contains('.')) return base;
    if (_resolvedKind == _ResolvedDocumentKind.image) return '$base.png';
    if (_resolvedKind == _ResolvedDocumentKind.text) return '$base.txt';
    return '$base.pdf';
  }

  Future<void> _openExternally() async {
    final path = _resolvedFilePath;
    if (path == null) return;
    final opened = await NativeDocumentToolsService.openFileExternally(
      path,
      mimeType: _guessMimeType(),
    );
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No compatible reader app found on this device.'),
          backgroundColor: AppTokens.dangerRed,
        ),
      );
    }
  }

  Future<void> _triggerDownload() async {
    if (!widget.isDownloadPermitted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Download is restricted for this document.'),
          backgroundColor: AppTokens.dangerRed,
        ),
      );
      return;
    }

    setState(() {
      _isDownloading = true;
    });

    try {
      String localPath;
      if (_resolvedFilePath != null && File(_resolvedFilePath!).existsSync()) {
        localPath = _resolvedFilePath!;
      } else {
        if (widget.onDownload == null) {
          throw StateError('A download is not available for this document yet.');
        }
        localPath = await widget.onDownload!();
        _resolvedFilePath = localPath;
      }

      String savedDisplayPath = localPath;
      if (NativeDocumentToolsService.isAndroidSupported) {
        final downloadsPath = await NativeDocumentToolsService.saveToDownloads(
          localPath,
          fileName: _suggestedExportFileName(),
          mimeType: _guessMimeType(),
        );
        if (downloadsPath != null && downloadsPath.isNotEmpty) {
          savedDisplayPath = downloadsPath;
        }
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppTokens.navyPrimary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTokens.radiusLg)),
          action: NativeDocumentToolsService.isAndroidSupported
              ? SnackBarAction(
                  label: 'Open',
                  textColor: AppTokens.constructionOrange,
                  onPressed: _openExternally,
                )
              : null,
          content: Row(
            children: [
              const Icon(Icons.download_done, color: AppTokens.emerald, size: 22),
              const SizedBox(width: AppTokens.space12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Downloaded ${widget.documentCode ?? widget.title}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      'Saved to: $savedDisplayPath',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Download failed: $e'),
          backgroundColor: AppTokens.dangerRed,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isDownloading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return Container(
      height: screenHeight * 0.90,
      decoration: const BoxDecoration(
        color: AppTokens.navyDark,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppTokens.radius2Xl)),
      ),
      child: Column(
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTokens.constructionOrange.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                  ),
                  child: Icon(
                    widget.documentType.toUpperCase().contains('DWG')
                        ? Icons.architecture
                        : (_resolvedKind == _ResolvedDocumentKind.image
                            ? Icons.image_outlined
                            : Icons.picture_as_pdf),
                    color: AppTokens.constructionOrange,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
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
                      const SizedBox(height: 2),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 4,
                        runSpacing: 2,
                        children: [
                          Text(
                            widget.documentType,
                            style: const TextStyle(
                              color: AppTokens.constructionOrange,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Text(' · ', style: TextStyle(color: Colors.white38)),
                          Text(
                            widget.fileSize,
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white70),
                  tooltip: 'Close Preview',
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),

          const Divider(height: 1, color: Colors.white12),

          // Document Sheet Preview Canvas (InteractiveViewer with Zoom)
          Expanded(
            child: Container(
              color: const Color(0xFF1E293B),
              alignment: Alignment.center,
              padding: const EdgeInsets.all(14),
              child: _buildPreviewContent(),
            ),
          ),

          const Divider(height: 1, color: Colors.white12),

          // Bottom Control Bar (Pagination / Info & Actions)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: const Color(0xFF0F172A),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                // Sheet / Page Info
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.layers_outlined, size: 16, color: Colors.white54),
                    const SizedBox(width: 6),
                    Text(
                      _totalPdfPages > 0
                          ? 'Page ${_currentPageIndex + 1} / $_totalPdfPages'
                          : (widget.revisionNumber != null
                              ? 'Revision rev ${widget.revisionNumber}'
                              : 'Published Revision'),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),

                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (NativeDocumentToolsService.isAndroidSupported &&
                        _resolvedFilePath != null &&
                        widget.isDownloadPermitted)
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white24),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                          ),
                        ),
                        onPressed: _openExternally,
                        icon: const Icon(Icons.open_in_new_rounded, size: 15),
                        label: const Text(
                          'Open',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                        ),
                      ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: widget.isDownloadPermitted
                            ? AppTokens.constructionOrange
                            : Colors.white24,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                        ),
                      ),
                      onPressed: _isDownloading || widget.onDownload == null
                          ? null
                          : _triggerDownload,
                      icon: _isDownloading
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Icon(
                              widget.isDownloadPermitted ? Icons.download_rounded : Icons.lock_outline,
                              size: 16,
                            ),
                      label: Text(
                        _isDownloading
                            ? 'Downloading...'
                            : (widget.onDownload == null
                                ? 'File unavailable'
                                : widget.isDownloadPermitted
                                    ? 'Download File'
                                    : 'Download Restricted'),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                      ),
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

  Widget _buildPreviewContent() {
    if (widget.previewType == 'unsupported') {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.insert_drive_file_outlined,
                size: 56,
                color: Colors.white38,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Preview Not Supported',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 36),
              child: Text(
                '${widget.documentType} preview cannot be rendered in-app. Please download the file to inspect in an external CAD/BIM viewer.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white60,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (widget.previewAssetPath != null) {
      return _wrapWhiteSheet(
        InteractiveViewer(
          maxScale: 4.0,
          minScale: 0.8,
          child: Image.asset(
            widget.previewAssetPath!,
            fit: BoxFit.contain,
            errorBuilder: (ctx, err, stack) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.broken_image_outlined, size: 40, color: AppTokens.textSecondary),
                    const SizedBox(height: 8),
                    Text(
                      'Preview asset unavailable: ${widget.previewAssetPath}',
                      style: const TextStyle(color: AppTokens.textSecondary, fontSize: 12),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (_isLoadingPreview) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: AppTokens.constructionOrange),
            SizedBox(height: 14),
            Text(
              'Loading document preview...',
              style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      );
    }

    if (_previewLoadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.06),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.cloud_off_rounded,
                  size: 46,
                  color: AppTokens.constructionOrange,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Unable to Load Preview',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                _previewLoadError!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white60, fontSize: 12, height: 1.4),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white30),
                ),
                onPressed: _loadRemotePreview,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (_resolvedKind == _ResolvedDocumentKind.image && _loadedBytes != null) {
      return _wrapWhiteSheet(
        InteractiveViewer(
          maxScale: 4.0,
          minScale: 0.8,
          child: Image.memory(
            _loadedBytes!,
            fit: BoxFit.contain,
            errorBuilder: (ctx, err, stack) => const Center(
              child: Text(
                'Unable to decode image preview.',
                style: TextStyle(color: AppTokens.textSecondary, fontSize: 12),
              ),
            ),
          ),
        ),
      );
    }

    if (_resolvedKind == _ResolvedDocumentKind.pdf && _pdfPagePaths.isNotEmpty) {
      return Column(
        children: [
          if (_pdfPagePaths.length > 1)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.chevron_left_rounded, color: Colors.white70),
                    onPressed: _currentPageIndex > 0
                        ? () => _pageController?.previousPage(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOut,
                            )
                        : null,
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black38,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Page ${_currentPageIndex + 1} of $_totalPdfPages',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.chevron_right_rounded, color: Colors.white70),
                    onPressed: _currentPageIndex < _pdfPagePaths.length - 1
                        ? () => _pageController?.nextPage(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOut,
                            )
                        : null,
                  ),
                ],
              ),
            ),
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: _pdfPagePaths.length,
              onPageChanged: (index) {
                setState(() => _currentPageIndex = index);
              },
              itemBuilder: (ctx, index) {
                return Center(
                  child: _wrapWhiteSheet(
                    InteractiveViewer(
                      minScale: 0.9,
                      maxScale: 4.0,
                      child: Image.file(
                        File(_pdfPagePaths[index]),
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      );
    }

    if (_resolvedKind == _ResolvedDocumentKind.text && _loadedBytes != null) {
      final decoded = utf8.decode(_loadedBytes!, allowMalformed: true);
      return _wrapWhiteSheet(
        SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: SizedBox(
            width: double.infinity,
            child: SelectableText(
              decoded,
              style: const TextStyle(
                color: AppTokens.textPrimary,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ),
        ),
      );
    }

    if (_resolvedKind == _ResolvedDocumentKind.pdf ||
        _resolvedKind == _ResolvedDocumentKind.externalOnly) {
      final isPdf = _resolvedKind == _ResolvedDocumentKind.pdf;
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.06),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isPdf ? Icons.picture_as_pdf_outlined : Icons.description_outlined,
                  size: 54,
                  color: AppTokens.constructionOrange,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isPdf ? 'PDF Ready to View' : 'Document Ready to Open',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                NativeDocumentToolsService.isAndroidSupported
                    ? 'Open this file in a reader app or download a copy to your Downloads folder.'
                    : 'Use Download File to inspect this ${widget.documentType} locally.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white60, fontSize: 12, height: 1.4),
              ),
              if (NativeDocumentToolsService.isAndroidSupported && _resolvedFilePath != null) ...[
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white12,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                  ),
                  onPressed: _openExternally,
                  icon: const Icon(Icons.open_in_new_rounded, size: 17),
                  label: Text(isPdf ? 'Open in PDF Reader' : 'Open in External App'),
                ),
              ],
            ],
          ),
        ),
      );
    }

    // Metadata-only compliance/verification document (no downloadable binary attached)
    return Center(
      child: _wrapWhiteSheet(
        SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(
                    widget.isVerified ? Icons.verified_rounded : Icons.description_outlined,
                    color: widget.isVerified ? AppTokens.emeraldDark : AppTokens.constructionOrange,
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.documentType,
                      style: const TextStyle(
                        color: AppTokens.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              Text(
                widget.title,
                style: const TextStyle(
                  color: AppTokens.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              if (widget.subtitle != null) ...[
                const SizedBox(height: 8),
                Text(
                  widget.subtitle!,
                  style: const TextStyle(color: AppTokens.textSecondary, fontSize: 13, height: 1.4),
                ),
              ],
              if (widget.authorOrIssuer != null) ...[
                const SizedBox(height: 14),
                Text(
                  'Issued by: ${widget.authorOrIssuer!}',
                  style: const TextStyle(
                    color: AppTokens.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _wrapWhiteSheet(Widget child) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 460),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: child,
      ),
    );
  }
}
