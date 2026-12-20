import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/instagram_auth_provider.dart';
import '../utils/instagram_cookie_parser.dart';
import 'platform_cookie_import_dialog.dart';

/// Dialog allowing users to manually import or configure their Instagram session credentials.
class InstagramManualCookieDialog extends ConsumerWidget {
  const InstagramManualCookieDialog({super.key});

  static Future<bool?> show(BuildContext context) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const InstagramManualCookieDialog(),
    );
  }

  static String mapError(String? rawMessage) {
    if (rawMessage == null || rawMessage.trim().isEmpty) {
      return 'Unable to connect this Instagram session. Please verify the imported cookies and try again.';
    }
    final msg = rawMessage.toLowerCase();
    if (msg.contains('network') ||
        msg.contains('connection') ||
        msg.contains('socket') ||
        msg.contains('timeout')) {
      return 'Could not connect to the server. Please check your connection and try again.';
    }
    if (msg.contains('storage') || msg.contains('saved locally')) {
      return 'Instagram session was created, but could not be saved locally.';
    }
    return 'Unable to connect this Instagram session. Please verify the imported cookies and try again.';
  }

  static String mapParserError(String? rawMessage) {
    if (rawMessage == null || rawMessage.trim().isEmpty) {
      return 'Could not recognize valid Instagram cookies in the provided input.';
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
    return 'Could not recognize valid Instagram cookies in the provided input.';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PlatformCookieImportDialog(
      config: PlatformCookieDialogConfig(
        platformLabel: 'Instagram',
        icon: Icons.camera_alt_rounded,
        fields: const [
          PlatformTokenFieldConfig(
            name: 'sessionid',
            label: 'sessionid (Required)',
            hint: 'Enter sessionid cookie',
            required: true,
            fieldKey: Key('instagram_sessionid_field'),
            toggleVisibilityKey: Key('instagram_toggle_sessionid_visibility'),
            pasteButtonKey: Key('instagram_paste_sessionid_button'),
          ),
          PlatformTokenFieldConfig(
            name: 'ds_user_id',
            label: 'ds_user_id (Optional)',
            hint: 'Enter ds_user_id cookie',
            required: false,
            fieldKey: Key('instagram_ds_user_id_field'),
            toggleVisibilityKey: Key('instagram_toggle_ds_user_id_visibility'),
            pasteButtonKey: Key('instagram_paste_ds_user_id_button'),
          ),
        ],
        emptyInputMessage:
            'Please import a cookies.txt file, paste cookie text, or enter sessionid.',
        missingRequiredFieldsMessage:
            'Please enter the required sessionid cookie.',
        fileImportButtonKey: const Key('instagram_import_file_button'),
        pasteTextFieldKey: const Key('instagram_cookie_text_field'),
        pasteTextButtonKey: const Key('instagram_paste_cookie_text_button'),
        cancelButtonKey: const Key('instagram_cancel_button'),
        connectButtonKey: const Key('instagram_connect_button'),
        onAuthenticateFromRawText: (rawContent) async {
          final parsed = InstagramCookieParser.parse(rawContent);
          await ref
              .read(instagramAuthProvider.notifier)
              .authenticateWithCookies(
                sessionid: parsed.sessionid,
                dsUserId: parsed.dsUserId,
                csrftoken: parsed.csrftoken,
              );
        },
        onAuthenticateFromTokens: (tokens) async {
          final dsUserId = tokens['ds_user_id'];
          await ref
              .read(instagramAuthProvider.notifier)
              .authenticateWithCookies(
                sessionid: tokens['sessionid'] ?? '',
                dsUserId:
                    dsUserId != null && dsUserId.isNotEmpty ? dsUserId : null,
              );
        },
        mapParserError: mapParserError,
        mapApiError: mapError,
      ),
    );
  }
}
