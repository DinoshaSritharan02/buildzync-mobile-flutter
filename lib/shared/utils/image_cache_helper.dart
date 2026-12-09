import 'package:flutter/widgets.dart';

/// Computes a safe, finite pixel decode size (`cacheWidth` / `cacheHeight`)
/// for [Image] widgets based on display size and device pixel ratio.
///
/// Returns `null` when [logicalSize] is null, non-positive, or infinite so
/// unbounded layouts and zoomed viewers keep full resolution without crashes.
int? resolveImageCacheDimension(
  BuildContext context,
  double? logicalSize, {
  int minPx = 1,
  int maxPx = 1440,
}) {
  if (logicalSize == null || !logicalSize.isFinite || logicalSize <= 0) {
    return null;
  }
  final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 2.0;
  final safeDpr = (dpr.isFinite && dpr > 0) ? dpr : 2.0;
  final scaled = logicalSize * safeDpr;
  if (!scaled.isFinite) {
    return null;
  }
  return scaled.round().clamp(minPx, maxPx);
}
