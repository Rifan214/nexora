import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/x_auth_provider.dart';
import '../utils/x_cookie_parser.dart';
import 'platform_cookie_import_dialog.dart';

/// Dialog allowing users to securely import an existing X session
/// via file import (cookies.txt / JSON), raw cookie text, or direct manual tokens.
class XManualCookieDialog extends ConsumerWidget {
  const XManualCookieDialog({super.key});

  static Future<bool?> show(BuildContext context) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const XManualCookieDialog(),
    );
  }

  static String mapError(String? rawMessage) {
    if (rawMessage == null || rawMessage.trim().isEmpty) {
      return 'Unable to connect this X session. Please verify the imported cookies and try again.';
    }
    final msg = rawMessage.toLowerCase();
    if (msg.contains('network') ||
        msg.contains('connection') ||
        msg.contains('socket') ||
        msg.contains('timeout')) {
      return 'Could not connect to the server. Please check your connection and try again.';
    }
    if (msg.contains('storage') || msg.contains('saved locally')) {
      return 'X session was created, but could not be saved locally.';
    }
    return 'Unable to connect this X session. Please verify the imported cookies and try again.';
  }

  static String mapParserError(String? rawMessage) {
    if (rawMessage == null || rawMessage.trim().isEmpty) {
      return 'Could not recognize valid X cookies in the provided input.';
    }
    final msg = rawMessage.toLowerCase();
    if (msg.contains('missing') && msg.contains('auth_token')) {
      return 'auth_token cookie was not found in the imported cookie data.';
    }
    if (msg.contains('missing') && msg.contains('ct0')) {
      return 'ct0 (CSRF token) cookie was not found in the imported cookie data.';
    }
    if (msg.contains('empty')) {
      return 'Imported cookie data contains empty credential values.';
    }
    if (msg.contains('length') || msg.contains('exceeds')) {
      return 'Imported cookie value exceeds maximum allowed length.';
    }
    if (msg.contains('json')) {
      return 'Invalid JSON cookie export format.';
    }
    return 'Could not recognize valid X cookies in the provided input.';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PlatformCookieImportDialog(
      config: PlatformCookieDialogConfig(
        platformLabel: 'X',
        icon: Icons.alternate_email_rounded,
        fields: const [
          PlatformTokenFieldConfig(
            name: 'auth_token',
            label: 'auth_token',
            hint: 'Enter auth_token cookie',
            required: true,
            fieldKey: Key('manual_auth_token_field'),
            toggleVisibilityKey: Key('toggle_auth_token_visibility'),
            pasteButtonKey: Key('paste_auth_token_button'),
          ),
          PlatformTokenFieldConfig(
            name: 'ct0',
            label: 'ct0 (CSRF Token)',
            hint: 'Enter ct0 cookie',
            required: true,
            fieldKey: Key('manual_ct0_field'),
            toggleVisibilityKey: Key('toggle_ct0_visibility'),
            pasteButtonKey: Key('paste_ct0_button'),
          ),
        ],
        emptyInputMessage:
            'Please import a cookies.txt file, paste cookie text, or enter both tokens.',
        missingRequiredFieldsMessage: 'Please enter both X session cookies.',
        onAuthenticateFromRawText: (rawContent) async {
          final parsed = XCookieParser.parse(rawContent);
          await ref.read(xAuthProvider.notifier).authenticateWithCookies(
                authToken: parsed.authToken,
                ct0: parsed.ct0,
              );
        },
        onAuthenticateFromTokens: (tokens) async {
          await ref.read(xAuthProvider.notifier).authenticateWithCookies(
                authToken: tokens['auth_token'] ?? '',
                ct0: tokens['ct0'] ?? '',
              );
        },
        mapParserError: mapParserError,
        mapApiError: mapError,
      ),
    );
  }
}
