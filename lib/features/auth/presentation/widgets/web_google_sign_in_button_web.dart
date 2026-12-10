import 'dart:async';
import 'dart:js_interop';

import 'package:flutter/material.dart';
import 'package:google_identity_services_web/id.dart' as gis;
import 'package:web/web.dart' as web;

import '../../../../shared/widgets/google_sign_in_button.dart';

@JS('google.accounts.id')
external JSAny? get _gisAccountsIdGlobal;

/// Renders the official Google Identity Services (GIS) button on Flutter Web
/// and invokes [onCredential] with the verified Google ID token on completion.
class WebGoogleSignInButton extends StatefulWidget {
  final String clientId;
  final String nonce;
  final void Function(String idToken) onCredential;
  final void Function(String message)? onError;

  const WebGoogleSignInButton({
    super.key,
    required this.clientId,
    required this.nonce,
    required this.onCredential,
    this.onError,
  });

  @override
  State<WebGoogleSignInButton> createState() => _WebGoogleSignInButtonState();
}

class _WebGoogleSignInButtonState extends State<WebGoogleSignInButton> {
  bool _sdkReady = false;
  bool _disposed = false;
  web.HTMLDivElement? _hostElement;

  @override
  void initState() {
    super.initState();
    _waitForGisAndRender();
  }

  @override
  void didUpdateWidget(covariant WebGoogleSignInButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.clientId != widget.clientId ||
            oldWidget.nonce != widget.nonce) &&
        _sdkReady &&
        _hostElement != null) {
      _mountGisIntoHost(_hostElement!);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> _waitForGisAndRender() async {
    final deadline = DateTime.now().add(const Duration(seconds: 6));
    while (!_disposed && DateTime.now().isBefore(deadline)) {
      if (_isGisLoaded()) {
        if (mounted) {
          setState(() => _sdkReady = true);
        }
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    if (!_disposed && mounted) {
      widget.onError?.call(
        'Google Sign-In script could not load. Please check your connection or use email sign-in.',
      );
    }
  }

  bool _isGisLoaded() {
    try {
      return _gisAccountsIdGlobal != null;
    } catch (_) {
      return false;
    }
  }

  void _mountGisIntoHost(web.HTMLDivElement host) {
    host.style.display = 'flex';
    host.style.justifyContent = 'center';
    host.style.alignItems = 'center';
    host.style.width = '100%';
    host.style.height = '100%';
    host.style.opacity = '0.01';
    host.style.cursor = 'pointer';
    host.style.overflow = 'hidden';
    host.innerHTML = ''.toJS;

    gis.id.initialize(
      gis.IdConfiguration(
        client_id: widget.clientId,
        nonce: widget.nonce,
        ux_mode: gis.UxMode.popup,
        use_fedcm_for_prompt: false,
        callback: (gis.CredentialResponse response) {
          final token = response.credential?.trim() ?? '';
          if (token.isEmpty) {
            widget.onError?.call('Google Sign-In did not return an ID token.');
            return;
          }
          widget.onCredential(token);
        },
      ),
    );

    gis.id.renderButton(
      host,
      gis.GsiButtonConfiguration(
        type: gis.ButtonType.standard,
        theme: gis.ButtonTheme.outline,
        size: gis.ButtonSize.large,
        text: gis.ButtonText.continue_with,
        shape: gis.ButtonShape.rectangular,
        locale: 'en',
        width: 400,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_sdkReady) {
      return GoogleSignInButton(
        text: 'Continue with Google',
        isLoading: true,
        onPressed: () {},
      );
    }

    return SizedBox(
      height: 52,
      width: double.infinity,
      child: Stack(
        alignment: Alignment.center,
        children: [
          IgnorePointer(
            child: GoogleSignInButton(
              text: 'Continue with Google',
              onPressed: () {},
            ),
          ),
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: HtmlElementView.fromTagName(
                tagName: 'div',
                onElementCreated: (Object element) {
                  final div = element as web.HTMLDivElement;
                  _hostElement = div;
                  _mountGisIntoHost(div);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
