import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../../../../shared/utils/image_cache_helper.dart';

/// Unified image renderer for construction site evidence photos across Flutter.
/// Supports local Flutter asset paths, `data:image/...;base64,...` URIs,
/// server-relative `/v1/...` or `/assets/...` paths, and full HTTP/HTTPS URLs.
class SitePhotoImage extends StatelessWidget {
  final String source;
  final BoxFit fit;
  final double? width;
  final double? height;
  final Widget? errorFallback;

  const SitePhotoImage({
    super.key,
    required this.source,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.errorFallback,
  });

  Widget _defaultFallback() {
    return errorFallback ??
        Container(
          width: width,
          height: height,
          color: AppTokens.surfaceSecondary,
          child: const Center(
            child: Icon(
              Icons.image_not_supported_outlined,
              color: AppTokens.textMuted,
            ),
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = source.trim();
    if (trimmed.isEmpty) {
      return _defaultFallback();
    }

    final cacheW = resolveImageCacheDimension(context, width);
    final cacheH = cacheW == null ? resolveImageCacheDimension(context, height) : null;

    if (trimmed.startsWith('data:image/')) {
      final commaIdx = trimmed.indexOf(',');
      if (commaIdx != -1) {
        try {
          final Uint8List bytes = base64Decode(trimmed.substring(commaIdx + 1));
          return Image.memory(
            bytes,
            fit: fit,
            width: width,
            height: height,
            cacheWidth: cacheW,
            cacheHeight: cacheH,
            errorBuilder: (_, _, _) => _defaultFallback(),
          );
        } catch (_) {
          return _defaultFallback();
        }
      }
    }

    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return Image.network(
        trimmed,
        fit: fit,
        width: width,
        height: height,
        cacheWidth: cacheW,
        cacheHeight: cacheH,
        errorBuilder: (_, _, _) => _defaultFallback(),
      );
    }

    if (trimmed.startsWith('/')) {
      String baseUrl = const String.fromEnvironment('API_BASE_URL', defaultValue: ApiEndpoints.defaultBaseUrl);
      if (baseUrl.trim().isEmpty) {
        baseUrl = ApiEndpoints.defaultBaseUrl;
      }
      try {
        baseUrl = ProviderScope.containerOf(context, listen: false).read(apiBaseUrlProvider);
      } catch (_) {
        // Widget rendered outside ProviderScope (e.g. standalone widget tests)
      }
      final resolvedUrl = '$baseUrl$trimmed';
      return Image.network(
        resolvedUrl,
        fit: fit,
        width: width,
        height: height,
        cacheWidth: cacheW,
        cacheHeight: cacheH,
        errorBuilder: (_, _, _) => _defaultFallback(),
      );
    }

    return Image.asset(
      trimmed,
      fit: fit,
      width: width,
      height: height,
      cacheWidth: cacheW,
      cacheHeight: cacheH,
      errorBuilder: (_, _, _) => _defaultFallback(),
    );
  }
}
