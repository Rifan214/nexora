/// Canonical display names for supported media platforms shown in the mobile UI.
const List<String> kSupportedPlatformDisplayNames = <String>[
  'YouTube',
  'TikTok',
  'X / Twitter',
  'Instagram',
  'Facebook',
  'Reddit',
  'Hanime',
  'Danbooru',
  'Rule34Video',
];

const Map<String, String> _platformDisplayNames = <String, String>{
  'youtube': 'YouTube',
  'tiktok': 'TikTok',
  'twitter': 'X / Twitter',
  'x': 'X / Twitter',
  'instagram': 'Instagram',
  'facebook': 'Facebook',
  'reddit': 'Reddit',
  'hanime': 'Hanime',
  'danbooru': 'Danbooru',
  'rule34video': 'Rule34Video',
};

/// Formats a raw backend platform identifier (e.g. `twitter`) into a user-friendly
/// display name (e.g. `X / Twitter`).
String formatPlatformDisplayName(String platform) {
  final normalized = platform.trim().toLowerCase();
  if (normalized.isEmpty) {
    return 'Unknown';
  }
  final mapped = _platformDisplayNames[normalized];
  if (mapped != null) {
    return mapped;
  }
  return '${normalized[0].toUpperCase()}${normalized.substring(1)}';
}

const Set<String> _xHosts = <String>{
  'x.com',
  'www.x.com',
  'm.x.com',
  'mobile.x.com',
  'twitter.com',
  'www.twitter.com',
  'm.twitter.com',
  'mobile.twitter.com',
};

const Set<String> _youtubeHosts = <String>{
  'youtube.com',
  'www.youtube.com',
  'm.youtube.com',
  'youtu.be',
};

/// Quickly detects a displayable supported platform name from a pasted URL on the client.
/// Returns `null` if the URL host does not match a known supported platform.
String? detectDisplayPlatformFromUrl(String url) {
  final uri = Uri.tryParse(url.trim());
  if (uri == null ||
      (uri.scheme.toLowerCase() != 'http' &&
          uri.scheme.toLowerCase() != 'https')) {
    return null;
  }
  final host = uri.host.toLowerCase();
  if (host.isEmpty) {
    return null;
  }

  if (_youtubeHosts.contains(host)) {
    return 'YouTube';
  }
  if (host == 'tiktok.com' || host.endsWith('.tiktok.com')) {
    return 'TikTok';
  }
  if (_xHosts.contains(host)) {
    return 'X / Twitter';
  }
  if (host == 'instagram.com' || host.endsWith('.instagram.com')) {
    return 'Instagram';
  }
  if (host == 'facebook.com' ||
      host.endsWith('.facebook.com') ||
      host == 'fb.watch') {
    return 'Facebook';
  }
  if (host == 'reddit.com' ||
      host.endsWith('.reddit.com') ||
      host == 'redd.it' ||
      host == 'v.redd.it' ||
      host == 'redditmedia.com' ||
      host.endsWith('.redditmedia.com')) {
    return 'Reddit';
  }
  if (host == 'hanime.tv' || host == 'www.hanime.tv') {
    return 'Hanime';
  }
  if (host == 'danbooru.donmai.us') {
    return 'Danbooru';
  }
  if (host == 'rule34video.com' || host == 'www.rule34video.com') {
    return 'Rule34Video';
  }
  return null;
}
