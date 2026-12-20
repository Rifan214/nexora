import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/theme/app_tokens.dart';

class NexoraNavigationBar extends StatelessWidget {
  const NexoraNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.activeDownloadCount = 0,
  }) : assert(selectedIndex >= 0 && selectedIndex < _labels.length);

  static const downloadIndex = 0;
  static const downloadsIndex = 1;
  static const historyIndex = 2;
  static const settingsIndex = 3;

  static const _labels = <String>[
    'Home',
    'Downloads',
    'History',
    'Settings',
  ];

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final int activeDownloadCount;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final semantic = NexoraSemanticColors.of(context);

    return SafeArea(
      top: false,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLowest,
          border: Border(
            top: BorderSide(color: semantic.hairlineBorder, width: 1),
          ),
        ),
        child: SizedBox(
          height: AppSizes.navigationHeight,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavIconItem(
                label: _labels[0],
                selected: selectedIndex == downloadIndex,
                icon: Icons.home_outlined,
                selectedIcon: Icons.home_rounded,
                onTap: () => onDestinationSelected(downloadIndex),
              ),
              _NavIconItem(
                label: _labels[1],
                selected: selectedIndex == downloadsIndex,
                icon: Icons.downloading_outlined,
                selectedIcon: Icons.downloading_rounded,
                badgeCount: activeDownloadCount,
                onTap: () => onDestinationSelected(downloadsIndex),
              ),
              _NavIconItem(
                label: _labels[2],
                selected: selectedIndex == historyIndex,
                icon: Icons.history_outlined,
                selectedIcon: Icons.history_rounded,
                onTap: () => onDestinationSelected(historyIndex),
              ),
              _NavIconItem(
                label: _labels[3],
                selected: selectedIndex == settingsIndex,
                icon: Icons.tune_outlined,
                selectedIcon: Icons.tune_rounded,
                onTap: () => onDestinationSelected(settingsIndex),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavIconItem extends StatelessWidget {
  const _NavIconItem({
    required this.label,
    required this.selected,
    required this.icon,
    required this.selectedIcon,
    required this.onTap,
    this.badgeCount = 0,
  });

  final String label;
  final bool selected;
  final IconData icon;
  final IconData selectedIcon;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final iconColor =
        selected ? colorScheme.onPrimaryContainer : colorScheme.onSurfaceVariant;
    final iconWidget = Icon(
      selected ? selectedIcon : icon,
      color: iconColor,
      size: 23,
    );

    final badgedIcon = badgeCount > 0
        ? Badge.count(
            count: badgeCount,
            backgroundColor: colorScheme.primary,
            textColor: colorScheme.onPrimary,
            child: iconWidget,
          )
        : Badge.count(
            count: 0,
            isLabelVisible: false,
            child: iconWidget,
          );

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Tooltip(
        message: label,
        child: InkResponse(
          onTap: onTap,
          radius: 28,
          child: AnimatedContainer(
            duration: AppDurations.short,
            curve: Curves.easeOutCubic,
            width: 52,
            height: 36,
            decoration: BoxDecoration(
              color: selected ? colorScheme.primaryContainer : Colors.transparent,
              borderRadius: AppRadii.navIndicator,
            ),
            child: Center(child: badgedIcon),
          ),
        ),
      ),
    );
  }
}
