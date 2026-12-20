import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/theme/app_tokens.dart';
import '../models/media_download_type.dart';
import '../models/media_metadata.dart';

enum MediaBadgeTone {
  primary,
  neutral,
  success,
  warning,
  error,
}

class NexoraMediaThumbnail extends StatelessWidget {
  const NexoraMediaThumbnail({
    super.key,
    required this.metadata,
    required this.mediaType,
    this.aspectRatio = 1.7777777777777777,
    this.compact = false,
  });

  final MediaMetadata metadata;
  final MediaDownloadType? mediaType;
  final double aspectRatio;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final semantic = NexoraSemanticColors.of(context);
    final thumbnailUrl = metadata.thumbnailUrl?.trim();
    final isAudio = mediaType == MediaDownloadType.audio;

    return Container(
      decoration: BoxDecoration(
        borderRadius: compact ? AppRadii.thumbnail : AppRadii.input,
        border: Border.all(color: semantic.hairlineBorder, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: AspectRatio(
        aspectRatio: compact ? 84 / 60 : aspectRatio,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (thumbnailUrl == null || thumbnailUrl.isEmpty)
              _MediaThumbnailPlaceholder(isAudio: isAudio, compact: compact)
            else
              Image.network(
                thumbnailUrl,
                fit: BoxFit.cover,
                semanticLabel: metadata.title,
                errorBuilder: (_, __, ___) {
                  return _MediaThumbnailPlaceholder(
                    isAudio: isAudio,
                    compact: compact,
                  );
                },
              ),
            if (compact)
              Center(
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: Colors.black.withAlpha(115),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isAudio ? Icons.audiotrack_rounded : Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 15,
                  ),
                ),
              ),
            if (metadata.durationSeconds != null)
              Positioned(
                right: compact ? 4 : AppSpacing.sm,
                bottom: compact ? 4 : AppSpacing.sm,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 5 : AppSpacing.xs,
                    vertical: compact ? 1 : AppSpacing.xxs,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withAlpha(200),
                    borderRadius: AppRadii.duration,
                  ),
                  child: Text(
                    _formatMediaDuration(metadata.durationSeconds!),
                    style: (compact ? textTheme.labelSmall : textTheme.labelMedium)
                        ?.copyWith(
                      color: Colors.white,
                      fontSize: compact ? 9 : null,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class MediaBadge extends StatelessWidget {
  const MediaBadge({
    super.key,
    required this.label,
    this.tone = MediaBadgeTone.primary,
    this.icon,
  });

  final String label;
  final MediaBadgeTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final semantic = NexoraSemanticColors.of(context);
    final foregroundColor = _foregroundColor(colorScheme, semantic);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: _backgroundColor(colorScheme, semantic),
        borderRadius: AppRadii.badge,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: foregroundColor, size: AppSpacing.md),
            const SizedBox(width: AppSpacing.xxs),
          ],
          Text(
            label,
            style: textTheme.labelMedium?.copyWith(
              color: foregroundColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Color _backgroundColor(
    ColorScheme colorScheme,
    NexoraSemanticColors semantic,
  ) {
    switch (tone) {
      case MediaBadgeTone.primary:
        return colorScheme.primaryContainer;
      case MediaBadgeTone.neutral:
        return colorScheme.surfaceContainerHigh;
      case MediaBadgeTone.success:
        return semantic.successContainer;
      case MediaBadgeTone.warning:
        return semantic.warningContainer;
      case MediaBadgeTone.error:
        return colorScheme.errorContainer;
    }
  }

  Color _foregroundColor(
    ColorScheme colorScheme,
    NexoraSemanticColors semantic,
  ) {
    switch (tone) {
      case MediaBadgeTone.primary:
        return colorScheme.onPrimaryContainer;
      case MediaBadgeTone.neutral:
        return colorScheme.onSurfaceVariant;
      case MediaBadgeTone.success:
        return semantic.onSuccessContainer;
      case MediaBadgeTone.warning:
        return semantic.warningTitle;
      case MediaBadgeTone.error:
        return colorScheme.onErrorContainer;
    }
  }
}

class _MediaThumbnailPlaceholder extends StatelessWidget {
  const _MediaThumbnailPlaceholder({
    required this.isAudio,
    this.compact = false,
  });

  final bool isAudio;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ColoredBox(
      color: colorScheme.surfaceContainerHigh,
      child: compact
          ? const SizedBox.expand()
          : Center(
              child: Icon(
                isAudio
                    ? Icons.audio_file_outlined
                    : Icons.image_not_supported_outlined,
                color: colorScheme.onSurfaceVariant,
                size: AppSizes.mediaPlaceholderIcon,
              ),
            ),
    );
  }
}

String _formatMediaDuration(int seconds) {
  final duration = Duration(seconds: seconds);
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
  final remainingSeconds =
      duration.inSeconds.remainder(60).toString().padLeft(2, '0');

  if (hours > 0) {
    return '$hours:$minutes:$remainingSeconds';
  }

  return '${duration.inMinutes}:$remainingSeconds';
}
