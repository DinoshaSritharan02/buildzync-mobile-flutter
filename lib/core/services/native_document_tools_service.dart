import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class RenderedPdfResult {
  final int pageCount;
  final List<String> pageImagePaths;

  const RenderedPdfResult({
    required this.pageCount,
    required this.pageImagePaths,
  });
}

/// Bridges Flutter document viewer to native Android PDF rendering, external
/// file viewer intents, and MediaStore Downloads export without external plugins.
class NativeDocumentToolsService {
  static const MethodChannel _channel = MethodChannel('com.buildzync/document_tools');

  static bool get isAndroidSupported => !kIsWeb && Platform.isAndroid;

  static Future<RenderedPdfResult?> renderPdfPages(
    String filePath, {
    int maxPages = 25,
  }) async {
    if (!isAndroidSupported || filePath.trim().isEmpty) {
      return null;
    }
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>('renderPdfPages', {
        'path': filePath,
        'maxPages': maxPages,
      });
      if (raw == null) return null;
      final pageCount = (raw['pageCount'] as num?)?.toInt() ?? 0;
      final rawPages = raw['renderedPages'] as List? ?? const [];
      final pages = rawPages.map((e) => e.toString()).where((p) => p.isNotEmpty).toList();
      if (pages.isEmpty) return null;
      return RenderedPdfResult(pageCount: pageCount, pageImagePaths: pages);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<bool> openFileExternally(
    String filePath, {
    String mimeType = '*/*',
  }) async {
    if (!isAndroidSupported || filePath.trim().isEmpty) {
      return false;
    }
    try {
      final opened = await _channel.invokeMethod<bool>('openFileExternally', {
        'path': filePath,
        'mimeType': mimeType,
      });
      return opened == true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } catch (_) {
      return false;
    }
  }

  static Future<String?> saveToDownloads(
    String filePath, {
    required String fileName,
    String mimeType = 'application/octet-stream',
  }) async {
    if (!isAndroidSupported || filePath.trim().isEmpty) {
      return null;
    }
    try {
      return await _channel.invokeMethod<String>('saveToDownloads', {
        'path': filePath,
        'fileName': fileName,
        'mimeType': mimeType,
      });
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    } catch (_) {
      return null;
    }
  }
}
