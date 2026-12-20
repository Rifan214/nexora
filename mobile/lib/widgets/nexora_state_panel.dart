import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/theme/app_tokens.dart';

enum NexoraStateTone {
  neutral,
  success,
  warning,
  error,
}

class NexoraStatePanel extends StatelessWidget {
  const NexoraStatePanel({
    super.key,
    required this.title,
    required this.message,
    this.tone = NexoraStateTone.neutral,
    this.icon,
    this.isLoading = false,
    this.categoryTag,
    this.statusChip,
    this.action,
  });

  final String title;
  final String message;
  final NexoraStateTone tone;
  final IconData? icon;
  final bool isLoading;
  final String? categoryTag;
  final Widget? statusChip;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = _panelColors(
      Theme.of(context).colorScheme,
      NexoraSemanticColors.of(context),
    );

    return Semantics(
      container: true,
      liveRegion: true,
      label: '$title. $message',
      child: Container(
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: AppRadii.card,
          border: Border.all(color: colors.cardBorder, width: 1),
        ),
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (statusChip != null) ...[
              Align(alignment: Alignment.centerLeft, child: statusChip!),
              const SizedBox(height: AppSpacing.sm),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: colors.iconBackground,
                      borderRadius: AppRadii.badge,
                    ),
                    child: Center(
                      child: isLoading
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                color: colors.iconForeground,
                                strokeWidth: 2.2,
                              ),
                            )
                          : Icon(
                              icon ?? _defaultIcon(),
                              color: colors.iconForeground,
                              size: 20,
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: textTheme.titleMedium?.copyWith(
                          color: colors.titleColor,
                        ),
                      ),
                      if (categoryTag != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          categoryTag!,
                          style: textTheme.labelSmall?.copyWith(
                            color: colors.tagColor,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              message,
              maxLines: 6,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodyMedium?.copyWith(
                color: colors.bodyColor,
              ),
            ),
            if (action != null) ...[
              const SizedBox(height: AppSpacing.sm),
              action!,
            ],
          ],
        ),
      ),
    );
  }

  IconData _defaultIcon() {
    switch (tone) {
      case NexoraStateTone.neutral:
        return Icons.info_outline_rounded;
      case NexoraStateTone.success:
        return Icons.check_circle_outline_rounded;
      case NexoraStateTone.warning:
        return Icons.warning_amber_rounded;
      case NexoraStateTone.error:
        return Icons.error_outline_rounded;
    }
  }

  _PanelColors _panelColors(
    ColorScheme colorScheme,
    NexoraSemanticColors semantic,
  ) {
    switch (tone) {
      case NexoraStateTone.neutral:
        return _PanelColors(
          cardBackground: colorScheme.surfaceContainerLow,
          cardBorder: semantic.hairlineBorder,
          iconBackground: colorScheme.surfaceContainerHigh,
          iconForeground: colorScheme.onSurface,
          titleColor: colorScheme.onSurface,
          tagColor: colorScheme.onSurfaceVariant,
          bodyColor: colorScheme.onSurfaceVariant,
        );
      case NexoraStateTone.success:
        return _PanelColors(
          cardBackground: semantic.successContainer,
          cardBorder: semantic.successBorder,
          iconBackground: semantic.success,
          iconForeground: semantic.onSuccess,
          titleColor: semantic.onSuccessContainer,
          tagColor: semantic.success,
          bodyColor: semantic.onSuccessContainer,
        );
      case NexoraStateTone.warning:
        return _PanelColors(
          cardBackground: semantic.warningContainer,
          cardBorder: semantic.warningBorder,
          iconBackground: semantic.warning,
          iconForeground: semantic.onWarning,
          titleColor: semantic.warningTitle,
          tagColor: semantic.warningTitle,
          bodyColor: semantic.onWarningContainer,
        );
      case NexoraStateTone.error:
        return _PanelColors(
          cardBackground: colorScheme.errorContainer,
          cardBorder: colorScheme.error.withAlpha(160),
          iconBackground: colorScheme.error,
          iconForeground: colorScheme.onError,
          titleColor: colorScheme.onErrorContainer,
          tagColor: colorScheme.error,
          bodyColor: colorScheme.onErrorContainer,
        );
    }
  }
}

class _PanelColors {
  const _PanelColors({
    required this.cardBackground,
    required this.cardBorder,
    required this.iconBackground,
    required this.iconForeground,
    required this.titleColor,
    required this.tagColor,
    required this.bodyColor,
  });

  final Color cardBackground;
  final Color cardBorder;
  final Color iconBackground;
  final Color iconForeground;
  final Color titleColor;
  final Color tagColor;
  final Color bodyColor;
}
