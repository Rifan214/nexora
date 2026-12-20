import 'package:flutter/material.dart';

import 'app_tokens.dart';

enum NexoraAccentPalette {
  coral,
  monochrome,
  emerald,
  copper,
  violet,
}

extension NexoraAccentPaletteMeta on NexoraAccentPalette {
  String get label => switch (this) {
        NexoraAccentPalette.coral => 'Coral',
        NexoraAccentPalette.monochrome => 'Mono',
        NexoraAccentPalette.emerald => 'Emerald',
        NexoraAccentPalette.copper => 'Copper',
        NexoraAccentPalette.violet => 'Violet',
      };

  Color get swatchColor => switch (this) {
        NexoraAccentPalette.coral => const Color(0xFFE11D48),
        NexoraAccentPalette.monochrome => const Color(0xFF18181B),
        NexoraAccentPalette.emerald => const Color(0xFF10B981),
        NexoraAccentPalette.copper => const Color(0xFFF97316),
        NexoraAccentPalette.violet => const Color(0xFF7C3AED),
      };
}

@immutable
class NexoraSemanticColors extends ThemeExtension<NexoraSemanticColors> {
  const NexoraSemanticColors({
    required this.warning,
    required this.onWarning,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.warningTitle,
    required this.warningBorder,
    required this.success,
    required this.onSuccess,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.successBorder,
    required this.hairlineBorder,
  });

  final Color warning;
  final Color onWarning;
  final Color warningContainer;
  final Color onWarningContainer;
  final Color warningTitle;
  final Color warningBorder;
  final Color success;
  final Color onSuccess;
  final Color successContainer;
  final Color onSuccessContainer;
  final Color successBorder;
  final Color hairlineBorder;

  static const dark = NexoraSemanticColors(
    warning: Color(0xFFEAB308),
    onWarning: Color(0xFF111318),
    warningContainer: Color(0xFF241D0B),
    onWarningContainer: Color(0xFFFEF08A),
    warningTitle: Color(0xFFFACC15),
    warningBorder: Color(0xFFA16207),
    success: Color(0xFF34D399),
    onSuccess: Color(0xFF052E16),
    successContainer: Color(0xFF0D241C),
    onSuccessContainer: Color(0xFFA7F3D0),
    successBorder: Color(0xFF047857),
    hairlineBorder: Color(0xFF262A33),
  );

  static const light = NexoraSemanticColors(
    warning: Color(0xFFEAB308),
    onWarning: Color(0xFF111318),
    warningContainer: Color(0xFFFEFCE8),
    onWarningContainer: Color(0xFF713F12),
    warningTitle: Color(0xFF854D0E),
    warningBorder: Color(0xFFCA8A04),
    success: Color(0xFF047857),
    onSuccess: Color(0xFFFFFFFF),
    successContainer: Color(0xFFECFDF5),
    onSuccessContainer: Color(0xFF065F46),
    successBorder: Color(0xFFA7F3D0),
    hairlineBorder: Color(0xFFE5E7EB),
  );

  static NexoraSemanticColors of(BuildContext context) {
    final ext = Theme.of(context).extension<NexoraSemanticColors>();
    if (ext != null) {
      return ext;
    }
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }

  @override
  NexoraSemanticColors copyWith({
    Color? warning,
    Color? onWarning,
    Color? warningContainer,
    Color? onWarningContainer,
    Color? warningTitle,
    Color? warningBorder,
    Color? success,
    Color? onSuccess,
    Color? successContainer,
    Color? onSuccessContainer,
    Color? successBorder,
    Color? hairlineBorder,
  }) {
    return NexoraSemanticColors(
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      warningContainer: warningContainer ?? this.warningContainer,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
      warningTitle: warningTitle ?? this.warningTitle,
      warningBorder: warningBorder ?? this.warningBorder,
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      successContainer: successContainer ?? this.successContainer,
      onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
      successBorder: successBorder ?? this.successBorder,
      hairlineBorder: hairlineBorder ?? this.hairlineBorder,
    );
  }

  @override
  NexoraSemanticColors lerp(
    covariant ThemeExtension<NexoraSemanticColors>? other,
    double t,
  ) {
    if (other is! NexoraSemanticColors) {
      return this;
    }
    return NexoraSemanticColors(
      warning: Color.lerp(warning, other.warning, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
      warningContainer: Color.lerp(warningContainer, other.warningContainer, t)!,
      onWarningContainer:
          Color.lerp(onWarningContainer, other.onWarningContainer, t)!,
      warningTitle: Color.lerp(warningTitle, other.warningTitle, t)!,
      warningBorder: Color.lerp(warningBorder, other.warningBorder, t)!,
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      successContainer: Color.lerp(successContainer, other.successContainer, t)!,
      onSuccessContainer:
          Color.lerp(onSuccessContainer, other.onSuccessContainer, t)!,
      successBorder: Color.lerp(successBorder, other.successBorder, t)!,
      hairlineBorder: Color.lerp(hairlineBorder, other.hairlineBorder, t)!,
    );
  }
}

class _AccentTokens {
  const _AccentTokens({
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.secondary,
    required this.onSecondary,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
  });

  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color secondary;
  final Color onSecondary;
  final Color secondaryContainer;
  final Color onSecondaryContainer;
}

abstract final class AppTheme {
  static ThemeData get light => lightFor(NexoraAccentPalette.coral);

  static ThemeData get dark => darkFor(NexoraAccentPalette.coral);

  static ThemeData lightFor(NexoraAccentPalette palette) {
    final accent = _lightTokens(palette);
    final scheme = ColorScheme(
      brightness: Brightness.light,
      primary: accent.primary,
      onPrimary: accent.onPrimary,
      primaryContainer: accent.primaryContainer,
      onPrimaryContainer: accent.onPrimaryContainer,
      secondary: accent.secondary,
      onSecondary: accent.onSecondary,
      secondaryContainer: accent.secondaryContainer,
      onSecondaryContainer: accent.onSecondaryContainer,
      tertiary: NexoraSemanticColors.light.success,
      onTertiary: NexoraSemanticColors.light.onSuccess,
      tertiaryContainer: NexoraSemanticColors.light.successContainer,
      onTertiaryContainer: NexoraSemanticColors.light.onSuccessContainer,
      error: const Color(0xFFDC2626),
      onError: const Color(0xFFFFFFFF),
      errorContainer: const Color(0xFFFEF2F2),
      onErrorContainer: const Color(0xFF991B1B),
      surface: const Color(0xFFF8F9FA),
      onSurface: const Color(0xFF111318),
      surfaceContainerLowest: const Color(0xFFFFFFFF),
      surfaceContainerLow: const Color(0xFFFFFFFF),
      surfaceContainer: const Color(0xFFF3F4F6),
      surfaceContainerHigh: const Color(0xFFE5E7EB),
      surfaceContainerHighest: const Color(0xFFD1D5DB),
      onSurfaceVariant: const Color(0xFF525866),
      outline: const Color(0xFF9CA3AF),
      outlineVariant: const Color(0xFFE5E7EB),
      shadow: Colors.black,
      inverseSurface: const Color(0xFF111318),
      onInverseSurface: const Color(0xFFF4F4F5),
      inversePrimary: accent.primaryContainer,
    );
    return _buildTheme(scheme, NexoraSemanticColors.light);
  }

  static ThemeData darkFor(NexoraAccentPalette palette) {
    final accent = _darkTokens(palette);
    final scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: accent.primary,
      onPrimary: accent.onPrimary,
      primaryContainer: accent.primaryContainer,
      onPrimaryContainer: accent.onPrimaryContainer,
      secondary: accent.secondary,
      onSecondary: accent.onSecondary,
      secondaryContainer: accent.secondaryContainer,
      onSecondaryContainer: accent.onSecondaryContainer,
      tertiary: NexoraSemanticColors.dark.success,
      onTertiary: NexoraSemanticColors.dark.onSuccess,
      tertiaryContainer: NexoraSemanticColors.dark.successContainer,
      onTertiaryContainer: NexoraSemanticColors.dark.onSuccessContainer,
      error: const Color(0xFFF87171),
      onError: const Color(0xFF450A0A),
      errorContainer: const Color(0xFF261114),
      onErrorContainer: const Color(0xFFFECACA),
      surface: const Color(0xFF0B0C0E),
      onSurface: const Color(0xFFF4F4F5),
      surfaceContainerLowest: const Color(0xFF0E1014),
      surfaceContainerLow: const Color(0xFF14161B),
      surfaceContainer: const Color(0xFF171A21),
      surfaceContainerHigh: const Color(0xFF1E222B),
      surfaceContainerHighest: const Color(0xFF272B35),
      onSurfaceVariant: const Color(0xFF9CA3AF),
      outline: const Color(0xFF525866),
      outlineVariant: const Color(0xFF262A33),
      shadow: Colors.black,
      inverseSurface: const Color(0xFFF4F4F5),
      onInverseSurface: const Color(0xFF111318),
      inversePrimary: accent.primaryContainer,
    );
    return _buildTheme(scheme, NexoraSemanticColors.dark);
  }

  static _AccentTokens _darkTokens(NexoraAccentPalette palette) {
    return switch (palette) {
      NexoraAccentPalette.coral => const _AccentTokens(
          primary: Color(0xFFE11D48),
          onPrimary: Color(0xFFFFFFFF),
          primaryContainer: Color(0xFF290F17),
          onPrimaryContainer: Color(0xFFFB7185),
          secondary: Color(0xFFFB7185),
          onSecondary: Color(0xFF290F17),
          secondaryContainer: Color(0xFF290F17),
          onSecondaryContainer: Color(0xFFFECDD3),
        ),
      NexoraAccentPalette.monochrome => const _AccentTokens(
          primary: Color(0xFFFFFFFF),
          onPrimary: Color(0xFF111318),
          primaryContainer: Color(0xFF272A33),
          onPrimaryContainer: Color(0xFFFFFFFF),
          secondary: Color(0xFFD4D4D8),
          onSecondary: Color(0xFF111318),
          secondaryContainer: Color(0xFF1E222B),
          onSecondaryContainer: Color(0xFFF4F4F5),
        ),
      NexoraAccentPalette.emerald => const _AccentTokens(
          primary: Color(0xFF10B981),
          onPrimary: Color(0xFF052E16),
          primaryContainer: Color(0xFF0D261E),
          onPrimaryContainer: Color(0xFF34D399),
          secondary: Color(0xFF34D399),
          onSecondary: Color(0xFF052E16),
          secondaryContainer: Color(0xFF0D261E),
          onSecondaryContainer: Color(0xFFA7F3D0),
        ),
      NexoraAccentPalette.copper => const _AccentTokens(
          primary: Color(0xFFF97316),
          onPrimary: Color(0xFF1A0C03),
          primaryContainer: Color(0xFF26160B),
          onPrimaryContainer: Color(0xFFFB923C),
          secondary: Color(0xFFFB923C),
          onSecondary: Color(0xFF1A0C03),
          secondaryContainer: Color(0xFF26160B),
          onSecondaryContainer: Color(0xFFFED7AA),
        ),
      NexoraAccentPalette.violet => const _AccentTokens(
          primary: Color(0xFF7C3AED),
          onPrimary: Color(0xFFFFFFFF),
          primaryContainer: Color(0xFF1D1333),
          onPrimaryContainer: Color(0xFFA78BFA),
          secondary: Color(0xFFA78BFA),
          onSecondary: Color(0xFF1D1333),
          secondaryContainer: Color(0xFF1D1333),
          onSecondaryContainer: Color(0xFFDDD6FE),
        ),
    };
  }

  static _AccentTokens _lightTokens(NexoraAccentPalette palette) {
    return switch (palette) {
      NexoraAccentPalette.coral => const _AccentTokens(
          primary: Color(0xFFBE123C),
          onPrimary: Color(0xFFFFFFFF),
          primaryContainer: Color(0xFFFFE4E6),
          onPrimaryContainer: Color(0xFF9F1239),
          secondary: Color(0xFFE11D48),
          onSecondary: Color(0xFFFFFFFF),
          secondaryContainer: Color(0xFFFFF1F2),
          onSecondaryContainer: Color(0xFF9F1239),
        ),
      NexoraAccentPalette.monochrome => const _AccentTokens(
          primary: Color(0xFF111318),
          onPrimary: Color(0xFFFFFFFF),
          primaryContainer: Color(0xFFE5E7EB),
          onPrimaryContainer: Color(0xFF111318),
          secondary: Color(0xFF374151),
          onSecondary: Color(0xFFFFFFFF),
          secondaryContainer: Color(0xFFF3F4F6),
          onSecondaryContainer: Color(0xFF111318),
        ),
      NexoraAccentPalette.emerald => const _AccentTokens(
          primary: Color(0xFF047857),
          onPrimary: Color(0xFFFFFFFF),
          primaryContainer: Color(0xFFD1FAE5),
          onPrimaryContainer: Color(0xFF065F46),
          secondary: Color(0xFF059669),
          onSecondary: Color(0xFFFFFFFF),
          secondaryContainer: Color(0xFFECFDF5),
          onSecondaryContainer: Color(0xFF065F46),
        ),
      NexoraAccentPalette.copper => const _AccentTokens(
          primary: Color(0xFFC2410C),
          onPrimary: Color(0xFFFFFFFF),
          primaryContainer: Color(0xFFFFEDD5),
          onPrimaryContainer: Color(0xFF9A3412),
          secondary: Color(0xFFEA580C),
          onSecondary: Color(0xFFFFFFFF),
          secondaryContainer: Color(0xFFFFF7ED),
          onSecondaryContainer: Color(0xFF9A3412),
        ),
      NexoraAccentPalette.violet => const _AccentTokens(
          primary: Color(0xFF6D28D9),
          onPrimary: Color(0xFFFFFFFF),
          primaryContainer: Color(0xFFEDE9FE),
          onPrimaryContainer: Color(0xFF5B21B6),
          secondary: Color(0xFF7C3AED),
          onSecondary: Color(0xFFFFFFFF),
          secondaryContainer: Color(0xFFF5F3FF),
          onSecondaryContainer: Color(0xFF5B21B6),
        ),
    };
  }

  static ThemeData _buildTheme(
    ColorScheme colorScheme,
    NexoraSemanticColors semanticColors,
  ) {
    final textTheme = _textTheme(colorScheme);
    final isLight = colorScheme.brightness == Brightness.light;
    final inputFillColor = isLight
        ? const Color(0xFFFFFFFF)
        : const Color(0xFF0E1014);
    final inputBorder = OutlineInputBorder(
      borderRadius: AppRadii.input,
      borderSide: BorderSide(color: semanticColors.hairlineBorder, width: 1),
    );
    const buttonShape = RoundedRectangleBorder(borderRadius: AppRadii.button);

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      extensions: [semanticColors],
      scaffoldBackgroundColor: colorScheme.surface,
      fontFamily: 'Inter',
      typography: Typography.material2021(),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surfaceContainerLowest,
        foregroundColor: colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: colorScheme.onSurface,
          fontWeight: FontWeight.w700,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, AppSizes.buttonLg),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          shape: buttonShape,
          disabledBackgroundColor: colorScheme.surfaceContainerHigh,
          disabledForegroundColor: colorScheme.onSurfaceVariant,
          animationDuration: AppDurations.short,
          textStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(0, AppSizes.buttonMd),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          shape: buttonShape,
          backgroundColor: colorScheme.surfaceContainerHigh,
          foregroundColor: colorScheme.onSurface,
          elevation: 0,
          animationDuration: AppDurations.short,
          textStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, AppSizes.buttonMd),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          foregroundColor: colorScheme.onSurface,
          side: BorderSide(color: semanticColors.hairlineBorder, width: 1),
          shape: buttonShape,
          animationDuration: AppDurations.short,
          textStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(0, AppSizes.buttonSm),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          shape: buttonShape,
          animationDuration: AppDurations.short,
          textStyle: textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: colorScheme.surfaceContainerLow,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.card,
          side: BorderSide(color: semanticColors.hairlineBorder, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.card,
          side: BorderSide(color: semanticColors.hairlineBorder, width: 1),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.xs,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: semanticColors.hairlineBorder,
        thickness: 1,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colorScheme.primary,
        linearTrackColor: colorScheme.surfaceContainerHigh,
        linearMinHeight: 6,
        borderRadius: AppRadii.pill,
        circularTrackColor: colorScheme.surfaceContainerHigh,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? colorScheme.onPrimary
              : colorScheme.outline;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return colorScheme.primary;
          }
          return colorScheme.surfaceContainerHigh;
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colorScheme.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onInverseSurface,
        ),
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.input),
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: inputFillColor,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
        prefixIconColor: colorScheme.onSurfaceVariant,
        suffixIconColor: colorScheme.primary,
        border: inputBorder,
        enabledBorder: inputBorder,
        disabledBorder: inputBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadii.input,
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadii.input,
          borderSide: BorderSide(color: colorScheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppRadii.input,
          borderSide: BorderSide(color: colorScheme.error, width: 1.5),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: AppSizes.navigationHeight,
        backgroundColor: colorScheme.surfaceContainerLowest,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        indicatorColor: colorScheme.primaryContainer,
        indicatorShape: const RoundedRectangleBorder(
          borderRadius: AppRadii.navIndicator,
        ),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: isSelected
                ? colorScheme.onPrimaryContainer
                : colorScheme.onSurfaceVariant,
            size: 24,
          );
        }),
      ),
    );
  }

  static TextTheme _textTheme(ColorScheme colorScheme) {
    return const TextTheme(
      displayLarge: TextStyle(
        fontSize: 40,
        fontWeight: FontWeight.w700,
        height: 1.17,
        letterSpacing: -0.5,
      ),
      headlineLarge: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        height: 1.25,
        letterSpacing: -0.3,
      ),
      headlineMedium: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        height: 1.27,
        letterSpacing: -0.2,
      ),
      titleLarge: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        height: 1.33,
      ),
      titleMedium: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        height: 1.35,
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.3,
      ),
      bodyLarge: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.48,
      ),
      bodyMedium: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        height: 1.45,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.4,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 1.33,
      ),
      labelSmall: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        height: 1.25,
      ),
    ).apply(
      fontFamily: 'Inter',
      bodyColor: colorScheme.onSurface,
      displayColor: colorScheme.onSurface,
    );
  }
}
