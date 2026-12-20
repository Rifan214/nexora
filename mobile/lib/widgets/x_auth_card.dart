import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/x_auth_provider.dart';
import 'platform_auth_card.dart';
import 'x_manual_cookie_dialog.dart';

/// Settings card displaying X/Twitter authentication status and management controls.
class XAuthCard extends ConsumerWidget {
  const XAuthCard({super.key});

  PlatformAuthCardStatus _mapStatus(XAuthState authState) {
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
    final authState = ref.watch(xAuthProvider);

    return PlatformAuthCard(
      title: 'X Account',
      platformLabel: 'X',
      platformId: 'twitter',
      icon: Icons.alternate_email_rounded,
      status: _mapStatus(authState),
      remainingDuration: authState.session?.remainingDuration,
      guestDescription:
          'Download public X media freely without login. Connect your account to enable downloads for sensitive, NSFW, and protected posts.',
      connectedDescription:
          'Used to download protected, sensitive, and age-restricted X media.',
      expiredDescription:
          'Your previous X session has expired. Reconnect your account to continue accessing protected and sensitive media.',
      onImportSession: () {
        unawaited(XManualCookieDialog.show(context));
      },
      onDisconnect: () {
        unawaited(ref.read(xAuthProvider.notifier).logout());
      },
    );
  }
}
