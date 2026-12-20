import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/instagram_auth_provider.dart';
import 'instagram_manual_cookie_dialog.dart';
import 'platform_auth_card.dart';

/// Settings card displaying Instagram authentication status and management controls.
class InstagramAuthCard extends ConsumerWidget {
  const InstagramAuthCard({super.key});

  PlatformAuthCardStatus _mapStatus(InstagramAuthState authState) {
    if (authState.isAuthenticating) {
      return PlatformAuthCardStatus.authenticating;
    }
    if (authState.isRestoring) {
      return PlatformAuthCardStatus.restoring;
    }
    if (authState.isAuthenticated) {
      return PlatformAuthCardStatus.authenticated;
    }
    if (authState.isExpired) {
      return PlatformAuthCardStatus.expired;
    }
    return PlatformAuthCardStatus.unauthenticated;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(instagramAuthProvider);

    return PlatformAuthCard(
      title: 'Instagram Account',
      platformLabel: 'Instagram',
      platformId: 'instagram',
      icon: Icons.camera_alt_rounded,
      status: _mapStatus(authState),
      remainingDuration: authState.session?.remainingDuration,
      guestDescription:
          'Download public Instagram posts freely without login. Connect your account to enable downloads for login-required, private, or age-restricted posts.',
      connectedDescription:
          'Used to download login-required, private, and empty-media Instagram posts/reels.',
      expiredDescription:
          'Your previous Instagram session has expired. Reconnect your account to continue accessing login-required and private posts.',
      onImportSession: () {
        unawaited(InstagramManualCookieDialog.show(context));
      },
      onDisconnect: () {
        unawaited(ref.read(instagramAuthProvider.notifier).logout());
      },
    );
  }
}
