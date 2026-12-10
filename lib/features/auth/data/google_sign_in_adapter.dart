import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/errors/exceptions.dart';
import '../../../core/errors/problem_details.dart';

/// Verified Google ID credential returned by the native/web Google Sign-In SDK.
class GoogleProofCredential {
  final String idToken;
  final String email;
  final String? displayName;

  const GoogleProofCredential({
    required this.idToken,
    required this.email,
    this.displayName,
  });
}

/// Abstraction over `google_sign_in` v7 so repository unit tests can inject
/// deterministic adapters while production runs the real SDK.
abstract interface class GoogleSignInAdapter {
  Future<GoogleProofCredential> authenticate({
    required String clientId,
    required String nonce,
  });

  Future<void> signOut();
}

/// Production implementation backed by `package:google_sign_in` v7.
class GoogleSignInSdkAdapter implements GoogleSignInAdapter {
  GoogleSignInSdkAdapter({GoogleSignIn? client})
      : _client = client ?? GoogleSignIn.instance;

  final GoogleSignIn _client;

  @override
  Future<GoogleProofCredential> authenticate({
    required String clientId,
    required String nonce,
  }) async {
    if (kIsWeb) {
      throw ApiException(
        const ProblemDetails(
          type: 'urn:buildzync:error:google-web-unsupported',
          title: 'Google Sign-In Unavailable on Web Shell',
          status: 501,
          detail:
              'Flutter Web requires a rendered Google Identity Services button. Use Android/iOS or email sign-in.',
        ),
      );
    }

    try {
      await _client.initialize(
        clientId: defaultTargetPlatform == TargetPlatform.iOS ? clientId : null,
        serverClientId: clientId,
        nonce: nonce,
      );

      if (!_client.supportsAuthenticate()) {
        throw ApiException(
          const ProblemDetails(
            type: 'urn:buildzync:error:google-platform-unsupported',
            title: 'Google Sign-In Unsupported',
            status: 501,
            detail:
                'This platform does not support interactive Google Sign-In authentication.',
          ),
        );
      }

      final account = await _client.authenticate();
      final idToken = account.authentication.idToken?.trim();
      if (idToken == null || idToken.isEmpty) {
        throw ApiException(
          const ProblemDetails(
            type: 'urn:buildzync:error:google-missing-id-token',
            title: 'Google ID Token Missing',
            status: 502,
            detail:
                'Google did not return an ID token. Verify the Google OAuth Web Client ID and Android SHA-1 configuration.',
          ),
        );
      }

      return GoogleProofCredential(
        idToken: idToken,
        email: account.email,
        displayName: account.displayName,
      );
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw ApiException(
          const ProblemDetails(
            type: 'urn:buildzync:error:google-sign-in-canceled',
            title: 'Google Sign-In Cancelled',
            status: 400,
            detail: 'Google sign-in was cancelled before completion.',
          ),
        );
      }

      throw ApiException(
        ProblemDetails(
          type: 'urn:buildzync:error:google-sdk-failed',
          title: 'Google Sign-In Failed',
          status: 401,
          detail: e.description ?? 'Google authentication failed (${e.code.name}).',
        ),
      );
    }
  }

  @override
  Future<void> signOut() async {
    if (kIsWeb) return;
    try {
      await _client.signOut();
    } catch (_) {
      // Best-effort Google SDK sign-out
    }
  }
}
