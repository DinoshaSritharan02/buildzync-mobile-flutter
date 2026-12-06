import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/theme/app_colors.dart';
import 'app_update_service.dart';

/// Wraps the app shell and runs a silent one-time Android update check on launch.
class AppUpdateCheckerHost extends ConsumerStatefulWidget {
  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  const AppUpdateCheckerHost({
    super.key,
    required this.navigatorKey,
    required this.child,
  });

  @override
  ConsumerState<AppUpdateCheckerHost> createState() => _AppUpdateCheckerHostState();
}

class _AppUpdateCheckerHostState extends ConsumerState<AppUpdateCheckerHost> {
  bool _checked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkOnce());
  }

  Future<void> _checkOnce() async {
    if (_checked || !mounted) return;
    _checked = true;

    // Never fire background update HTTP requests during automated widget tests or non-Android platforms.
    final bindingName = WidgetsBinding.instance.runtimeType.toString();
    if (kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android ||
        bindingName.contains('Test')) {
      return;
    }

    try {
      // Allow splash transition to settle cleanly before surfacing dialog.
      await Future<void>.delayed(const Duration(seconds: 2));
      if (!mounted) return;

      final service = ref.read(appUpdateServiceProvider);
      final update = await service.checkForUpdate();
      if (!mounted) return;
      ref.read(availableAppUpdateProvider.notifier).setUpdate(update);
      if (update == null) return;

      final navContext = widget.navigatorKey.currentContext;
      if (navContext == null || !navContext.mounted) return;

      await showDialog<void>(
        context: navContext,
        barrierDismissible: !update.mandatory,
        builder: (_) => AppUpdateDialog(info: update, service: service),
      );
    } catch (_) {
      // Non-fatal: app continues normally when offline or server is unreachable.
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class AppUpdateDialog extends StatefulWidget {
  final AppUpdateInfo info;
  final AppUpdateService service;

  const AppUpdateDialog({
    super.key,
    required this.info,
    required this.service,
  });

  @override
  State<AppUpdateDialog> createState() => _AppUpdateDialogState();
}

class _AppUpdateDialogState extends State<AppUpdateDialog> {
  bool _downloading = false;
  bool _needsInstallPermission = false;
  double? _progress;
  String _statusText = '';
  String? _errorMessage;
  CancelToken? _cancelToken;

  @override
  void dispose() {
    _cancelToken?.cancel('dialog_closed');
    super.dispose();
  }

  Future<void> _startUpdate() async {
    setState(() {
      _errorMessage = null;
      _needsInstallPermission = false;
    });

    final allowed = await widget.service.canInstallPackages();
    if (!allowed) {
      if (!mounted) return;
      setState(() {
        _needsInstallPermission = true;
      });
      await widget.service.openUnknownSourcesSettings();
      return;
    }

    final cancelToken = CancelToken();
    setState(() {
      _cancelToken = cancelToken;
      _downloading = true;
      _progress = 0;
      _statusText = 'Starting download...';
    });

    try {
      await widget.service.downloadAndInstall(
        widget.info,
        cancelToken: cancelToken,
        onProgress: (received, total) {
          if (!mounted) return;
          setState(() {
            if (total > 0) {
              _progress = (received / total).clamp(0.0, 1.0);
              final pct = (_progress! * 100).round();
              final recMb = (received / (1024 * 1024)).toStringAsFixed(1);
              final totMb = (total / (1024 * 1024)).toStringAsFixed(1);
              _statusText = 'Downloading $recMb MB / $totMb MB ($pct%)';
            } else {
              _progress = null;
              final recMb = (received / (1024 * 1024)).toStringAsFixed(1);
              _statusText = 'Downloading $recMb MB...';
            }
          });
        },
      );

      if (!mounted) return;
      setState(() {
        _downloading = false;
        _statusText = 'Installer launched. Confirm Install to complete update.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _progress = null;
        _errorMessage = 'Download failed. Check your connection and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final sizeText = widget.info.sizeMb > 0
        ? '${widget.info.sizeMb.toStringAsFixed(1)} MB'
        : 'Android APK';

    return PopScope(
      canPop: !widget.info.mandatory && !_downloading,
      child: AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.system_update_rounded,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'App Update Available',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    'v${widget.info.versionName} (Build ${widget.info.versionCode}) • $sizeText',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.info.releaseNotes.isNotEmpty) ...[
              Text(
                widget.info.releaseNotes,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
            ],
            if (_needsInstallPermission)
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Allow "Install unknown apps" for BuildZync in Settings, then return and tap Update Now.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF92400E),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            if (_downloading) ...[
              LinearProgressIndicator(value: _progress),
              const SizedBox(height: 8),
              Text(
                _statusText,
                style: const TextStyle(fontSize: 12.5, color: AppColors.navy),
              ),
            ] else if (_statusText.isNotEmpty && _errorMessage == null) ...[
              Text(
                _statusText,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF047857),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (_errorMessage != null)
              Text(
                _errorMessage!,
                style: const TextStyle(fontSize: 12.5, color: AppColors.error),
              ),
          ],
        ),
        actions: [
          if (!widget.info.mandatory && !_downloading)
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Later'),
            ),
          FilledButton.icon(
            onPressed: _downloading ? null : _startUpdate,
            icon: const Icon(Icons.download_rounded, size: 18),
            label: Text(_downloading ? 'Downloading...' : 'Update Now'),
          ),
        ],
      ),
    );
  }
}
