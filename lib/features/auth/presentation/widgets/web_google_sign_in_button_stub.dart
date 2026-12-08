import 'package:flutter/widgets.dart';

/// Non-web stub for [WebGoogleSignInButton]. Native platforms use [GoogleSignInButton].
class WebGoogleSignInButton extends StatelessWidget {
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
  Widget build(BuildContext context) => const SizedBox.shrink();
}
