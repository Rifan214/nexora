import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/network/api_exception.dart';
import '../core/theme/app_tokens.dart';
import '../services/cookie_file_picker_service.dart';
import 'instagram_manual_cookie_dialog.dart';
import 'nexora_button.dart';
import 'tiktok_manual_cookie_dialog.dart';
import 'x_manual_cookie_dialog.dart';

/// Configuration for a single credential token input field inside
/// [PlatformCookieImportDialog].
class PlatformTokenFieldConfig {
  const PlatformTokenFieldConfig({
    required this.name,
    required this.label,
    required this.hint,
    required this.required,
    required this.fieldKey,
    required this.toggleVisibilityKey,
    required this.pasteButtonKey,
  });

  final String name;
  final String label;
  final String hint;
  final bool required;
  final Key fieldKey;
  final Key toggleVisibilityKey;
  final Key pasteButtonKey;
}

/// Configuration binding a platform's cookie parser and auth controller to
/// [PlatformCookieImportDialog].
class PlatformCookieDialogConfig {
  const PlatformCookieDialogConfig({
    required this.platformLabel,
    required this.icon,
    required this.fields,
    required this.emptyInputMessage,
    required this.missingRequiredFieldsMessage,
    required this.onAuthenticateFromRawText,
    required this.onAuthenticateFromTokens,
    required this.mapParserError,
    required this.mapApiError,
    this.fileImportButtonKey = const Key('import_cookie_file_button'),
    this.pasteTextFieldKey = const Key('paste_cookie_text_field'),
    this.pasteTextButtonKey = const Key('paste_cookie_text_button'),
    this.errorTextKey = const Key('manual_cookie_error_text'),
    this.cancelButtonKey = const Key('manual_import_cancel_button'),
    this.connectButtonKey = const Key('manual_import_connect_button'),
  });

  final String platformLabel;
  final IconData icon;
  final List<PlatformTokenFieldConfig> fields;
  final String emptyInputMessage;
  final String missingRequiredFieldsMessage;
  final Future<void> Function(String rawContent) onAuthenticateFromRawText;
  final Future<void> Function(Map<String, String> tokenValues)
      onAuthenticateFromTokens;
  final String Function(String? rawMessage) mapParserError;
  final String Function(String? rawMessage) mapApiError;

  final Key fileImportButtonKey;
  final Key pasteTextFieldKey;
  final Key pasteTextButtonKey;
  final Key errorTextKey;
  final Key cancelButtonKey;
  final Key connectButtonKey;
}

/// Shared, consistent cookie-import dialog used across all cookie-authenticated
/// platforms (`X`, `TikTok`, `Instagram`).
class PlatformCookieImportDialog extends ConsumerStatefulWidget {
  const PlatformCookieImportDialog({
    super.key,
    required this.config,
  });

  final PlatformCookieDialogConfig config;

  @override
  ConsumerState<PlatformCookieImportDialog> createState() =>
      _PlatformCookieImportDialogState();
}

class _PlatformCookieImportDialogState
    extends ConsumerState<PlatformCookieImportDialog> {
  static const int _maxTokenLength = 512;

  final _cookieTextController = TextEditingController();
  late final Map<String, TextEditingController> _tokenControllers;
  late final Map<String, bool> _obscureTokens;

  bool _isSubmitting = false;
  bool _isFileImporting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _tokenControllers = {
      for (final field in widget.config.fields)
        field.name: TextEditingController(),
    };
    _obscureTokens = {
      for (final field in widget.config.fields) field.name: true,
    };
  }

  @override
  void dispose() {
    _cookieTextController.dispose();
    for (final controller in _tokenControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _clearAllInputs() {
    _cookieTextController.clear();
    for (final controller in _tokenControllers.values) {
      controller.clear();
    }
  }

  Future<void> _pasteInto(
    TextEditingController controller, {
    bool truncate = true,
  }) async {
    if (_isSubmitting) return;
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final text = data?.text?.trim();
      if (text != null && text.isNotEmpty) {
        final processed = (truncate && text.length > _maxTokenLength)
            ? text.substring(0, _maxTokenLength)
            : text;
        controller.text = processed;
        if (mounted) {
          setState(() {
            _errorMessage = null;
          });
        }
      }
    } catch (_) {
      // Safe fallback if clipboard access is denied.
    }
  }

  Future<void> _handleFileImport() async {
    if (_isSubmitting || _isFileImporting) return;

    setState(() {
      _isSubmitting = true;
      _isFileImporting = true;
      _errorMessage = null;
    });

    try {
      final filePicker = ref.read(cookieFilePickerProvider);
      final content = await filePicker.pickAndReadCookieFile();
      if (content == null) {
        if (mounted) {
          setState(() {
            _isSubmitting = false;
            _isFileImporting = false;
          });
        }
        return;
      }
      if (content.trim().isEmpty) {
        if (mounted) {
          setState(() {
            _isSubmitting = false;
            _isFileImporting = false;
            _errorMessage = 'Selected file is empty or could not be read.';
          });
        }
        return;
      }

      await widget.config.onAuthenticateFromRawText(content);
      _clearAllInputs();

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on FormatException catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _isFileImporting = false;
          _errorMessage = widget.config.mapParserError(e.message);
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _isFileImporting = false;
          _errorMessage = widget.config.mapApiError(e.message);
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _isFileImporting = false;
          _errorMessage = 'Could not read or process the selected file.';
        });
      }
    }
  }

  Future<void> _handleConnect() async {
    if (_isSubmitting) return;

    final rawCookieText = _cookieTextController.text.trim();
    final tokenValues = <String, String>{
      for (final field in widget.config.fields)
        field.name: _tokenControllers[field.name]!.text.trim(),
    };
    final hasAnyToken = tokenValues.values.any((value) => value.isNotEmpty);

    if (rawCookieText.isEmpty && !hasAnyToken) {
      setState(() {
        _errorMessage = widget.config.emptyInputMessage;
      });
      return;
    }

    if (rawCookieText.isEmpty) {
      final missingRequired = widget.config.fields.any(
        (field) => field.required && (tokenValues[field.name]?.isEmpty ?? true),
      );
      if (missingRequired) {
        setState(() {
          _errorMessage = widget.config.missingRequiredFieldsMessage;
        });
        return;
      }
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      if (rawCookieText.isNotEmpty) {
        await widget.config.onAuthenticateFromRawText(rawCookieText);
      } else {
        await widget.config.onAuthenticateFromTokens(tokenValues);
      }

      _clearAllInputs();

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on FormatException catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _errorMessage = widget.config.mapParserError(e.message);
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _errorMessage = widget.config.mapApiError(e.message);
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _errorMessage = widget.config.mapApiError(null);
        });
      }
    }
  }

  void _handleCancel() {
    if (_isSubmitting) return;
    _clearAllInputs();
    Navigator.of(context).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final config = widget.config;

    return PopScope(
      canPop: !_isSubmitting,
      child: AlertDialog(
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.card),
        insetPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.lg,
        ),
        titlePadding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.xl,
          AppSpacing.xl,
          AppSpacing.sm,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: AppSpacing.xs,
        ),
        actionsPadding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.xs,
          AppSpacing.xl,
          AppSpacing.lg,
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.xs),
              decoration: BoxDecoration(
                color: colorScheme.secondaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                config.icon,
                size: 20,
                color: colorScheme.onSecondaryContainer,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Import ${config.platformLabel} Session',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Choose file, paste cookies, or enter tokens',
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: SizedBox(
            width: AppSizes.actionPanelMaxWidth,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Import cookies.txt or JSON from your browser extension, or enter session tokens. Nexora parses cookies locally and never asks for your password.',
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                if (_errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.errorContainer,
                      borderRadius: AppRadii.badge,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.error_outline_rounded,
                          color: colorScheme.onErrorContainer,
                          size: 18,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            key: config.errorTextKey,
                            style: textTheme.bodySmall?.copyWith(
                              color: colorScheme.onErrorContainer,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],

                OutlinedButton.icon(
                  key: config.fileImportButtonKey,
                  onPressed: _isSubmitting ? null : _handleFileImport,
                  icon: _isFileImporting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.file_upload_outlined, size: 20),
                  label: Text(
                    _isFileImporting
                        ? 'Importing file...'
                        : 'Import cookies.txt or JSON',
                  ),
                  style: NexoraDialogButtonStyles.secondary(context),
                ),
                const SizedBox(height: AppSpacing.sm),

                TextFormField(
                  key: config.pasteTextFieldKey,
                  controller: _cookieTextController,
                  enabled: !_isSubmitting,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Paste Cookie Text (Optional)',
                    hintText: 'Paste Netscape cookies.txt, JSON, or header...',
                    border: const OutlineInputBorder(
                      borderRadius: AppRadii.input,
                    ),
                    suffixIcon: IconButton(
                      key: config.pasteTextButtonKey,
                      icon: const Icon(Icons.paste_rounded, size: 20),
                      tooltip: 'Paste from clipboard',
                      onPressed: _isSubmitting
                          ? null
                          : () => _pasteInto(
                                _cookieTextController,
                                truncate: false,
                              ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                Row(
                  children: [
                    const Expanded(child: Divider()),
                    Flexible(
                      flex: 3,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                        ),
                        child: Text(
                          'OR ENTER TOKENS MANUALLY',
                          textAlign: TextAlign.center,
                          style: textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const Expanded(child: Divider()),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),

                for (var index = 0; index < config.fields.length; index++) ...[
                  if (index > 0) const SizedBox(height: AppSpacing.sm),
                  _buildTokenField(config.fields[index]),
                ],
              ],
            ),
          ),
        ),
        actions: [
          OutlinedButton(
            key: config.cancelButtonKey,
            onPressed: _isSubmitting ? null : _handleCancel,
            style: NexoraDialogButtonStyles.secondary(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: config.connectButtonKey,
            onPressed: _isSubmitting ? null : _handleConnect,
            style: NexoraDialogButtonStyles.primary(context),
            child: _isSubmitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Connect'),
          ),
        ],
      ),
    );
  }

  Widget _buildTokenField(PlatformTokenFieldConfig field) {
    final controller = _tokenControllers[field.name]!;
    final isObscured = _obscureTokens[field.name] ?? true;

    return TextFormField(
      key: field.fieldKey,
      controller: controller,
      obscureText: isObscured,
      enabled: !_isSubmitting,
      maxLength: _maxTokenLength,
      decoration: InputDecoration(
        labelText: field.label,
        hintText: field.hint,
        counterText: '',
        border: const OutlineInputBorder(
          borderRadius: AppRadii.input,
        ),
        suffixIcon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              key: field.toggleVisibilityKey,
              icon: Icon(
                isObscured
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 20,
              ),
              tooltip: isObscured ? 'Show' : 'Hide',
              onPressed: _isSubmitting
                  ? null
                  : () {
                      setState(() {
                        _obscureTokens[field.name] = !isObscured;
                      });
                    },
            ),
            IconButton(
              key: field.pasteButtonKey,
              icon: const Icon(Icons.paste_rounded, size: 20),
              tooltip: 'Paste',
              onPressed: _isSubmitting ? null : () => _pasteInto(controller),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens the matching unified cookie import dialog for a supported auth platform.
Future<bool?> showPlatformCookieImportDialog(
  BuildContext context,
  String platform,
) {
  switch (platform.trim().toLowerCase()) {
    case 'twitter':
    case 'x':
      return XManualCookieDialog.show(context);
    case 'tiktok':
      return TikTokManualCookieDialog.show(context);
    case 'instagram':
      return InstagramManualCookieDialog.show(context);
    default:
      return Future<bool?>.value(false);
  }
}
