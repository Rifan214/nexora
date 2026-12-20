import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/theme/app_tokens.dart';

enum NexoraButtonSize {
  lg,
  md,
  sm,
}

enum NexoraButtonVariant {
  primary,
  secondary,
  outline,
  warning,
  destructive,
  ghost,
}

class NexoraButton extends StatelessWidget {
  const NexoraButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.size = NexoraButtonSize.lg,
    this.variant = NexoraButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.fullWidth = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final NexoraButtonSize size;
  final NexoraButtonVariant variant;
  final IconData? icon;
  final bool isLoading;
  final bool fullWidth;

  double get _height => switch (size) {
        NexoraButtonSize.lg => AppSizes.buttonLg,
        NexoraButtonSize.md => AppSizes.buttonMd,
        NexoraButtonSize.sm => AppSizes.buttonSm,
      };

  double get _fontSize => switch (size) {
        NexoraButtonSize.lg => 15,
        NexoraButtonSize.md => 14,
        NexoraButtonSize.sm => 12,
      };

  EdgeInsets get _padding => switch (size) {
        NexoraButtonSize.lg => const EdgeInsets.symmetric(horizontal: 20),
        NexoraButtonSize.md => const EdgeInsets.symmetric(horizontal: 16),
        NexoraButtonSize.sm => const EdgeInsets.symmetric(horizontal: 12),
      };

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final semantic = NexoraSemanticColors.of(context);
    final colors = _resolveColors(colorScheme, semantic);
    final effectiveOnPressed = isLoading ? null : onPressed;

    final style = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(
        Size(fullWidth ? double.infinity : 0, _height),
      ),
      maximumSize: WidgetStatePropertyAll(
        Size(double.infinity, _height),
      ),
      padding: WidgetStatePropertyAll(_padding),
      shape: const WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: AppRadii.button),
      ),
      elevation: const WidgetStatePropertyAll(0),
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return colorScheme.surfaceContainerHigh;
        }
        return colors.background;
      }),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return colorScheme.onSurfaceVariant;
        }
        return colors.foreground;
      }),
      side: colors.border == null
          ? null
          : WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.disabled)) {
                return BorderSide(color: semantic.hairlineBorder, width: 1);
              }
              return BorderSide(color: colors.border!, width: 1);
            }),
      textStyle: WidgetStatePropertyAll(
        TextStyle(
          fontFamily: 'Inter',
          fontSize: _fontSize,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    final child = isLoading
        ? SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: colors.foreground,
            ),
          )
        : Row(
            mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: size == NexoraButtonSize.sm ? 16 : 18),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          );

    return ElevatedButton(
      onPressed: effectiveOnPressed,
      style: style,
      child: child,
    );
  }

  _ButtonColors _resolveColors(
    ColorScheme colorScheme,
    NexoraSemanticColors semantic,
  ) {
    return switch (variant) {
      NexoraButtonVariant.primary => _ButtonColors(
          background: colorScheme.primary,
          foreground: colorScheme.onPrimary,
        ),
      NexoraButtonVariant.secondary => _ButtonColors(
          background: colorScheme.primaryContainer,
          foreground: colorScheme.onPrimaryContainer,
          border: colorScheme.primary.withAlpha(80),
        ),
      NexoraButtonVariant.outline => _ButtonColors(
          background: colorScheme.surfaceContainerLow,
          foreground: colorScheme.onSurface,
          border: semantic.hairlineBorder,
        ),
      NexoraButtonVariant.warning => _ButtonColors(
          background: semantic.warning,
          foreground: semantic.onWarning,
        ),
      NexoraButtonVariant.destructive => _ButtonColors(
          background: colorScheme.errorContainer,
          foreground: colorScheme.onErrorContainer,
          border: colorScheme.error.withAlpha(110),
        ),
      NexoraButtonVariant.ghost => _ButtonColors(
          background: Colors.transparent,
          foreground: colorScheme.onSurfaceVariant,
        ),
    };
  }
}

class _ButtonColors {
  const _ButtonColors({
    required this.background,
    required this.foreground,
    this.border,
  });

  final Color background;
  final Color foreground;
  final Color? border;
}

abstract final class NexoraDialogButtonStyles {
  static const Size _minSize = Size(0, AppSizes.buttonMd);
  static const Size _maxSize = Size(double.infinity, AppSizes.buttonMd);
  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: AppSpacing.md,
  );
  static const RoundedRectangleBorder _shape = RoundedRectangleBorder(
    borderRadius: AppRadii.button,
  );

  static ButtonStyle secondary(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final semantic = NexoraSemanticColors.of(context);
    return OutlinedButton.styleFrom(
      minimumSize: _minSize,
      maximumSize: _maxSize,
      padding: _padding,
      shape: _shape,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      side: BorderSide(color: semantic.hairlineBorder, width: 1),
      backgroundColor: colorScheme.surfaceContainerLow,
      foregroundColor: colorScheme.onSurface,
      textStyle: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  static ButtonStyle primary(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return FilledButton.styleFrom(
      minimumSize: _minSize,
      maximumSize: _maxSize,
      padding: _padding,
      shape: _shape,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      backgroundColor: colorScheme.primary,
      foregroundColor: colorScheme.onPrimary,
      textStyle: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  static ButtonStyle destructive(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return FilledButton.styleFrom(
      minimumSize: _minSize,
      maximumSize: _maxSize,
      padding: _padding,
      shape: _shape,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      backgroundColor: colorScheme.error,
      foregroundColor: colorScheme.onError,
      textStyle: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  static ButtonStyle warning(BuildContext context) {
    final semantic = NexoraSemanticColors.of(context);
    return FilledButton.styleFrom(
      minimumSize: _minSize,
      maximumSize: _maxSize,
      padding: _padding,
      shape: _shape,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      backgroundColor: semantic.warning,
      foregroundColor: semantic.onWarning,
      textStyle: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  static ButtonStyle ghost(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return TextButton.styleFrom(
      minimumSize: _minSize,
      maximumSize: _maxSize,
      padding: _padding,
      shape: _shape,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      foregroundColor: colorScheme.onSurfaceVariant,
      textStyle: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}
