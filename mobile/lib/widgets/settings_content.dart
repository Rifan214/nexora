import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../core/theme/app_tokens.dart';
import '../models/download_preferences.dart';
import '../providers/download_preferences_provider.dart';
import '../providers/theme_mode_provider.dart';
import '../screens/download_preferences_page.dart';
import '../utils/platform_display.dart';
import 'instagram_auth_card.dart';
import 'media_card_parts.dart';
import 'platform_brand_icon.dart';
import 'server_configuration_card.dart';
import 'tiktok_auth_card.dart';
import 'x_auth_card.dart';

class SettingsContent extends ConsumerWidget {
  const SettingsContent({super.key});

  static const _version = 'Version 0.1.0+1';
  static const _repository = 'github.com/Rifan214/nexora';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final preferencesState = ref.watch(downloadPreferencesProvider);
    final themeMode = ref.watch(themeModeProvider);
    final accentPalette = ref.watch(accentPaletteProvider);

    return SingleChildScrollView(
      padding: AppSpacing.pageHorizontal,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.contentMaxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Settings',
                style: textTheme.headlineMedium,
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                'Connection settings, download defaults, accounts, and platform support.',
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              const _SettingsSectionHeader(title: 'Server & Preferences'),
              const SizedBox(height: AppSpacing.sm),
              const ServerConfigurationCard(),
              const SizedBox(height: AppSpacing.md),
              _DownloadPreferencesNavigationCard(
                preferences:
                    preferencesState.valueOrNull ?? const DownloadPreferences(),
                onTap: () {
                  unawaited(_openDownloadPreferences(context));
                },
              ),
              const SizedBox(height: AppSpacing.md),
              _AppearanceCard(
                themeMode: themeMode,
                accentPalette: accentPalette,
                onThemeModeChanged: (mode) {
                  unawaited(
                    ref.read(themeModeProvider.notifier).setThemeMode(mode),
                  );
                },
                onAccentPaletteChanged: (palette) {
                  unawaited(
                    ref.read(accentPaletteProvider.notifier).setPalette(palette),
                  );
                },
              ),

              const SizedBox(height: AppSpacing.xxl),
              const _SettingsSectionHeader(title: 'Platform Accounts'),
              const SizedBox(height: AppSpacing.sm),
              const XAuthCard(),
              const SizedBox(height: AppSpacing.md),
              const TikTokAuthCard(),
              const SizedBox(height: AppSpacing.md),
              const InstagramAuthCard(),

              const SizedBox(height: AppSpacing.xxl),
              const _SettingsSectionHeader(title: 'Supported Platforms'),
              const SizedBox(height: AppSpacing.sm),
              const _SupportedPlatformsCard(),

              const SizedBox(height: AppSpacing.xxl),
              const _SettingsSectionHeader(title: 'About'),
              const SizedBox(height: AppSpacing.sm),
              const _AboutUnifiedCard(
                version: _version,
                repository: _repository,
              ),
              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openDownloadPreferences(BuildContext context) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const DownloadPreferencesPage(),
      ),
    );
  }
}

class _SettingsSectionHeader extends StatelessWidget {
  const _SettingsSectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
      child: Text(
        title,
        style: textTheme.labelLarge?.copyWith(
          color: colorScheme.primary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _DownloadPreferencesNavigationCard extends StatelessWidget {
  const _DownloadPreferencesNavigationCard({
    required this.preferences,
    required this.onTap,
  });

  final DownloadPreferences preferences;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final summary =
        'Video: ${preferences.videoQuality.label} \u2022 Audio: ${preferences.audio.label}';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Container(
                width: AppSizes.touchTarget + AppSpacing.xs,
                height: AppSizes.touchTarget + AppSpacing.xs,
                decoration: BoxDecoration(
                  color: colorScheme.secondaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.tune_rounded,
                  color: colorScheme.onSecondaryContainer,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Download Preferences', style: textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      summary,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AppearanceCard extends StatelessWidget {
  const _AppearanceCard({
    required this.themeMode,
    required this.accentPalette,
    required this.onThemeModeChanged,
    required this.onAccentPaletteChanged,
  });

  final ThemeMode themeMode;
  final NexoraAccentPalette accentPalette;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final ValueChanged<NexoraAccentPalette> onAccentPaletteChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: AppSizes.touchTarget + AppSpacing.xs,
                  height: AppSizes.touchTarget + AppSpacing.xs,
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHigh,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.palette_outlined,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Appearance', style: textTheme.titleMedium),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        'Choose how Nexora matches your device theme.',
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            SegmentedButton<ThemeMode>(
              showSelectedIcon: false,
              style: const ButtonStyle(
                padding: WidgetStatePropertyAll(
                  EdgeInsets.symmetric(horizontal: 4),
                ),
                visualDensity: VisualDensity.compact,
              ),
              segments: const [
                ButtonSegment<ThemeMode>(
                  value: ThemeMode.system,
                  icon: Icon(Icons.brightness_auto_rounded, size: 16),
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('System', maxLines: 1, softWrap: false),
                  ),
                ),
                ButtonSegment<ThemeMode>(
                  value: ThemeMode.light,
                  icon: Icon(Icons.light_mode_rounded, size: 16),
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Light', maxLines: 1, softWrap: false),
                  ),
                ),
                ButtonSegment<ThemeMode>(
                  value: ThemeMode.dark,
                  icon: Icon(Icons.dark_mode_rounded, size: 16),
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Dark', maxLines: 1, softWrap: false),
                  ),
                ),
              ],
              selected: <ThemeMode>{themeMode},
              onSelectionChanged: (selection) {
                if (selection.isNotEmpty) {
                  onThemeModeChanged(selection.first);
                }
              },
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Accent Color',
              style: textTheme.labelMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final palette in NexoraAccentPalette.values)
                  _AccentPaletteChip(
                    palette: palette,
                    isSelected: palette == accentPalette,
                    onTap: () => onAccentPaletteChanged(palette),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AccentPaletteChip extends StatelessWidget {
  const _AccentPaletteChip({
    required this.palette,
    required this.isSelected,
    required this.onTap,
  });

  final NexoraAccentPalette palette;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final semantic = NexoraSemanticColors.of(context);
    final swatch = palette == NexoraAccentPalette.monochrome
        ? (Theme.of(context).brightness == Brightness.dark
            ? Colors.white
            : const Color(0xFF111318))
        : palette.swatchColor;

    return Semantics(
      button: true,
      selected: isSelected,
      label: '${palette.label} theme color',
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.badge,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? colorScheme.primaryContainer
                : colorScheme.surfaceContainer,
            borderRadius: AppRadii.badge,
            border: Border.all(
              color: isSelected ? colorScheme.primary : semantic.hairlineBorder,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: swatch,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: semantic.hairlineBorder,
                    width: 1,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                palette.label,
                style: textTheme.labelMedium?.copyWith(
                  color: isSelected
                      ? colorScheme.onPrimaryContainer
                      : colorScheme.onSurface,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SupportedPlatformsCard extends StatelessWidget {
  const _SupportedPlatformsCard();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: AppSizes.touchTarget + AppSpacing.xs,
                  height: AppSizes.touchTarget + AppSpacing.xs,
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHigh,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.public_rounded,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    'Supported Platforms',
                    style: textTheme.titleMedium,
                  ),
                ),
                MediaBadge(
                  label: '${kSupportedPlatformDisplayNames.length} Available',
                  tone: MediaBadgeTone.success,
                  icon: Icons.check_circle_rounded,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const Divider(),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final id in kSupportedPlatformIds)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHigh,
                      borderRadius: AppRadii.badge,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PlatformBrandIcon(
                          platform: id,
                          size: 14,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          formatPlatformDisplayName(id),
                          style: textTheme.labelMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AboutUnifiedCard extends StatelessWidget {
  const _AboutUnifiedCard({
    required this.version,
    required this.repository,
  });

  final String version;
  final String repository;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: AppSizes.touchTarget + AppSpacing.xs,
                  height: AppSizes.touchTarget + AppSpacing.xs,
                  decoration: BoxDecoration(
                    color: colorScheme.secondaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.info_outline_rounded,
                    color: colorScheme.onSecondaryContainer,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('About Nexora', style: textTheme.titleMedium),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        version,
                        style: textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Paste a URL, choose an output, and save high-quality media to your device.',
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            const Divider(),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Icon(
                  Icons.code_rounded,
                  size: 18,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    repository,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
