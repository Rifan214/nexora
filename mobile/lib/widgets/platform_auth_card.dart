import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/theme/app_tokens.dart';
import '../utils/platform_display.dart';
import 'nexora_button.dart';
import 'platform_brand_icon.dart';

enum PlatformAuthCardStatus {
  unauthenticated,
  restoring,
  authenticating,
  authenticated,
  expired,
}

/// Unified Settings card displaying a platform's authentication status and
/// consistent cookie-session import/reconnect/disconnect controls.
class PlatformAuthCard extends StatelessWidget {
  const PlatformAuthCard({
    super.key,
    required this.title,
    required this.platformLabel,
    required this.icon,
    required this.status,
    required this.guestDescription,
    required this.connectedDescription,
    required this.expiredDescription,
    required this.onImportSession,
    required this.onDisconnect,
    this.platformId,
    this.remainingDuration,
  });

  final String title;
  final String platformLabel;
  final IconData icon;
  final String? platformId;
  final PlatformAuthCardStatus status;
  final Duration? remainingDuration;
  final String guestDescription;
  final String connectedDescription;
  final String expiredDescription;
  final VoidCallback onImportSession;
  final VoidCallback onDisconnect;

  String _formatRemainingDuration(Duration remaining) {
    if (remaining.inSeconds <= 0) {
      return 'Expired';
    }
    final hours = remaining.inHours;
    final minutes = remaining.inMinutes % 60;
    if (hours > 0) {
      return 'Expires in ${hours}h ${minutes}m';
    }
    return 'Expires in ${minutes}m';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Tooltip(
                  message: platformId != null
                      ? formatPlatformDisplayName(platformId!)
                      : platformLabel,
                  triggerMode: TooltipTriggerMode.longPress,
                  showDuration: const Duration(seconds: 2),
                  preferBelow: false,
                  child: Container(
                    width: AppSizes.touchTarget,
                    height: AppSizes.touchTarget,
                    decoration: BoxDecoration(
                      color: colorScheme.secondaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: platformId != null
                          ? PlatformBrandIcon(
                              platform: platformId!,
                              size: 22,
                              color: colorScheme.onSecondaryContainer,
                            )
                          : Icon(
                              icon,
                              color: colorScheme.onSecondaryContainer,
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      _buildStatusBadge(context),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            _buildDescription(context),
            const SizedBox(height: AppSpacing.md),
            _buildActionButtons(context),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final semantic = NexoraSemanticColors.of(context);

    Color backgroundColor;
    Color textColor;
    IconData badgeIcon;
    String label;

    switch (status) {
      case PlatformAuthCardStatus.authenticating:
        backgroundColor = colorScheme.surfaceContainerHighest;
        textColor = colorScheme.onSurfaceVariant;
        badgeIcon = Icons.sync_rounded;
        label = 'Connecting...';
      case PlatformAuthCardStatus.restoring:
        backgroundColor = colorScheme.surfaceContainerHighest;
        textColor = colorScheme.onSurfaceVariant;
        badgeIcon = Icons.sync_rounded;
        label = 'Verifying...';
      case PlatformAuthCardStatus.authenticated:
        backgroundColor = semantic.successContainer;
        textColor = semantic.onSuccessContainer;
        badgeIcon = Icons.check_circle_rounded;
        label = 'Connected';
      case PlatformAuthCardStatus.expired:
        backgroundColor = semantic.warningContainer;
        textColor = semantic.warningTitle;
        badgeIcon = Icons.warning_amber_rounded;
        label = 'Session Expired';
      case PlatformAuthCardStatus.unauthenticated:
        backgroundColor = semantic.warningContainer;
        textColor = semantic.warningTitle;
        badgeIcon = Icons.warning_amber_rounded;
        label = 'Guest / Not Connected';
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: AppRadii.badge,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(badgeIcon, size: 14, color: textColor),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              color: textColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDescription(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    if (status == PlatformAuthCardStatus.authenticated &&
        remainingDuration != null) {
      final expiryText = _formatRemainingDuration(remainingDuration!);
      final baseStyle = textTheme.bodyMedium?.copyWith(
        color: colorScheme.onSurfaceVariant,
      );
      return Text.rich(
        TextSpan(
          style: baseStyle,
          children: [
            const TextSpan(text: 'Connected via ephemeral session. '),
            TextSpan(
              text: '$expiryText.',
              style: baseStyle?.copyWith(
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurface,
              ),
            ),
            TextSpan(text: ' $connectedDescription'),
          ],
        ),
      );
    }

    if (status == PlatformAuthCardStatus.expired) {
      return Text(
        expiredDescription,
        style: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      );
    }

    return Text(
      guestDescription,
      style: textTheme.bodyMedium?.copyWith(
        color: colorScheme.onSurfaceVariant,
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    final warningStyle = NexoraDialogButtonStyles.warning(context).copyWith(
      minimumSize: const WidgetStatePropertyAll(
        Size.fromHeight(AppSizes.buttonMd),
      ),
    );
    final secondaryStyle = NexoraDialogButtonStyles.secondary(context).copyWith(
      minimumSize: const WidgetStatePropertyAll(
        Size.fromHeight(AppSizes.buttonMd),
      ),
    );

    if (status == PlatformAuthCardStatus.restoring ||
        status == PlatformAuthCardStatus.authenticating) {
      return const SizedBox(
        height: AppSizes.buttonMd,
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
      );
    }

    if (status == PlatformAuthCardStatus.authenticated) {
      return OutlinedButton.icon(
        onPressed: onDisconnect,
        style: secondaryStyle,
        icon: const Icon(Icons.link_off_rounded),
        label: const Text('Disconnect'),
      );
    }

    if (status == PlatformAuthCardStatus.expired) {
      return FilledButton.icon(
        onPressed: onImportSession,
        style: warningStyle,
        icon: const Icon(Icons.refresh_rounded),
        label: Text('Reconnect $platformLabel Session'),
      );
    }

    return FilledButton.icon(
      onPressed: onImportSession,
      style: warningStyle,
      icon: const Icon(Icons.key_rounded),
      label: Text('Import $platformLabel Session'),
    );
  }
}
