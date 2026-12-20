import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/tiktok_auth_provider.dart';
import 'platform_auth_card.dart';
import 'tiktok_manual_cookie_dialog.dart';

/// Settings card displaying TikTok authentication status and management controls.
class TikTokAuthCard extends ConsumerWidget {
  const TikTokAuthCard({super.key});

  PlatformAuthCardStatus _mapStatus(TikTokAuthState authState) {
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
    final authState = ref.watch(tikTokAuthProvider);

    return PlatformAuthCard(
      title: 'TikTok Account',
      platformLabel: 'TikTok',
      platformId: 'tiktok',
      icon: Icons.music_note_rounded,
      status: _mapStatus(authState),
      remainingDuration: authState.session?.remainingDuration,
      guestDescription:
          'Download public TikTok videos freely without login. Connect your account to enable downloads for login-required, private, or age-restricted videos.',
      connectedDescription:
          'Used to download login-required, private, and age-restricted TikTok videos.',
      expiredDescription:
          'Your previous TikTok session has expired. Reconnect your account to continue accessing login-required and private videos.',
      onImportSession: () {
        unawaited(TikTokManualCookieDialog.show(context));
      },
      onDisconnect: () {
        unawaited(ref.read(tikTokAuthProvider.notifier).logout());
      },
    );
  }
}
