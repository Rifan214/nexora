import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/theme/app_theme.dart';

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);

final accentPaletteProvider =
    NotifierProvider<AccentPaletteController, NexoraAccentPalette>(
  AccentPaletteController.new,
);

class ThemeModeController extends Notifier<ThemeMode> {
  static const _storageKey = 'appearance.theme_mode';

  @override
  ThemeMode build() {
    unawaited(_loadSavedThemeMode());
    return ThemeMode.system;
  }

  Future<void> _loadSavedThemeMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      final parsed = _fromStorage(raw);
      if (parsed != null && parsed != state) {
        state = parsed;
      }
    } catch (_) {
      // Fall back safely to system theme when storage is unavailable.
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, mode.name);
    } catch (_) {
      // Keep in-session theme selection even when persistence fails.
    }
  }

  static ThemeMode? _fromStorage(String? value) {
    for (final mode in ThemeMode.values) {
      if (mode.name == value) {
        return mode;
      }
    }
    return null;
  }
}

class AccentPaletteController extends Notifier<NexoraAccentPalette> {
  static const _storageKey = 'appearance.accent_palette';

  @override
  NexoraAccentPalette build() {
    unawaited(_loadSavedPalette());
    return NexoraAccentPalette.coral;
  }

  Future<void> _loadSavedPalette() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      final parsed = _fromStorage(raw);
      if (parsed != null && parsed != state) {
        state = parsed;
      }
    } catch (_) {
      // Fall back safely to default Coral palette when storage is unavailable.
    }
  }

  Future<void> setPalette(NexoraAccentPalette palette) async {
    state = palette;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, palette.name);
    } catch (_) {
      // Keep in-session accent selection even when persistence fails.
    }
  }

  static NexoraAccentPalette? _fromStorage(String? value) {
    for (final palette in NexoraAccentPalette.values) {
      if (palette.name == value) {
        return palette;
      }
    }
    return null;
  }
}
