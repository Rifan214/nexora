class PlatformAuthFieldSchema {
  const PlatformAuthFieldSchema({
    required this.name,
    required this.label,
    required this.required,
    this.hint,
  });

  final String name;
  final String label;
  final bool required;
  final String? hint;

  factory PlatformAuthFieldSchema.fromJson(Map<String, dynamic> json) {
    return PlatformAuthFieldSchema(
      name: (json['name'] as String? ?? '').trim(),
      label: (json['label'] as String? ?? '').trim(),
      required: json['required'] as bool? ?? true,
      hint: (json['hint'] as String?)?.trim(),
    );
  }
}

class PlatformCapability {
  const PlatformCapability({
    required this.id,
    required this.displayName,
    required this.supportsPlaylist,
    required this.authMode,
    this.authHeader,
    this.authFields = const <PlatformAuthFieldSchema>[],
  });

  final String id;
  final String displayName;
  final bool supportsPlaylist;
  final String authMode;
  final String? authHeader;
  final List<PlatformAuthFieldSchema> authFields;

  bool get supportsUserSession => authMode == 'user_session';

  factory PlatformCapability.fromJson(Map<String, dynamic> json) {
    final rawFields = json['auth_fields'];
    final fields = rawFields is List
        ? rawFields
            .whereType<Map>()
            .map(
              (item) => PlatformAuthFieldSchema.fromJson(
                Map<String, dynamic>.from(item),
              ),
            )
            .toList(growable: false)
        : const <PlatformAuthFieldSchema>[];

    return PlatformCapability(
      id: (json['id'] as String? ?? '').trim(),
      displayName: (json['display_name'] as String? ?? '').trim(),
      supportsPlaylist: json['supports_playlist'] as bool? ?? false,
      authMode: (json['auth_mode'] as String? ?? 'none').trim(),
      authHeader: (json['auth_header'] as String?)?.trim(),
      authFields: fields,
    );
  }
}
