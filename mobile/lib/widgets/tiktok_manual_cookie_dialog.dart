import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/tiktok_auth_provider.dart';
import '../utils/tiktok_cookie_parser.dart';
import 'platform_cookie_import_dialog.dart';

/// Dialog allowing users to manually import or configure their TikTok session credentials.
class TikTokManualCookieDialog extends ConsumerWidget {
  const TikTokManualCookieDialog({super.key});

  static Future<bool?> show(BuildContext context) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const TikTokManualCookieDialog(),
    );
  }

  static String mapError(String? rawMessage) {
    if (rawMessage == null || rawMessage.trim().isEmpty) {
      return 'Unable to connect this TikTok session. Please verify the imported cookies and try again.';
    }
    final msg = rawMessage.toLowerCase();
    if (msg.contains('network') ||
        msg.contains('connection') ||
        msg.contains('socket') ||
        msg.contains('timeout')) {
      return 'Could not connect to the server. Please check your connection and try again.';
    }
    if (msg.contains('storage') || msg.contains('saved locally')) {
      return 'TikTok session was created, but could not be saved locally.';
    }
    return 'Unable to connect this TikTok session. Please verify the imported cookies and try again.';
  }

  static String mapParserError(String? rawMessage) {
    if (rawMessage == null || rawMessage.trim().isEmpty) {
      return 'Could not recognize valid TikTok cookies in the provided input.';
    }
    final msg = rawMessage.toLowerCase();
    if (msg.contains('missing') && msg.contains('sessionid')) {
      return 'sessionid cookie was not found in the imported cookie data.';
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
    return 'Could not recognize valid TikTok cookies in the provided input.';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PlatformCookieImportDialog(
      config: PlatformCookieDialogConfig(
        platformLabel: 'TikTok',
        icon: Icons.music_note_rounded,
        fields: const [
          PlatformTokenFieldConfig(
            name: 'sessionid',
            label: 'sessionid (Required)',
            hint: 'Enter sessionid cookie',
            required: true,
            fieldKey: Key('manual_sessionid_field'),
            toggleVisibilityKey: Key('toggle_sessionid_visibility'),
            pasteButtonKey: Key('paste_sessionid_button'),
          ),
          PlatformTokenFieldConfig(
            name: 'sid_tt',
            label: 'sid_tt (Optional)',
            hint: 'Enter sid_tt cookie',
            required: false,
            fieldKey: Key('manual_sid_tt_field'),
            toggleVisibilityKey: Key('toggle_sid_tt_visibility'),
            pasteButtonKey: Key('paste_sid_tt_button'),
          ),
        ],
        emptyInputMessage:
            'Please import a cookies.txt file, paste cookie text, or enter sessionid.',
        missingRequiredFieldsMessage:
            'Please enter the required sessionid cookie.',
        onAuthenticateFromRawText: (rawContent) async {
          final parsed = TikTokCookieParser.parse(rawContent);
          await ref.read(tikTokAuthProvider.notifier).authenticateWithCookies(
                sessionid: parsed.sessionid,
                sidTt: parsed.sidTt,
              );
        },
        onAuthenticateFromTokens: (tokens) async {
          final sidTt = tokens['sid_tt'];
          await ref.read(tikTokAuthProvider.notifier).authenticateWithCookies(
                sessionid: tokens['sessionid'] ?? '',
                sidTt: sidTt != null && sidTt.isNotEmpty ? sidTt : null,
              );
        },
        mapParserError: mapParserError,
        mapApiError: mapError,
      ),
    );
  }
}
