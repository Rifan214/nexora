import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexora/core/network/api_exception.dart';
import 'package:nexora/core/network/platform_auth_headers.dart';
import 'package:nexora/models/download_preferences.dart';
import 'package:nexora/models/instagram_auth_session.dart';
import 'package:nexora/models/media_download_type.dart';
import 'package:nexora/models/x_auth_session.dart';
import 'package:nexora/providers/batch_import_provider.dart';
import 'package:nexora/providers/download_preferences_provider.dart';
import 'package:nexora/providers/instagram_auth_provider.dart';
import 'package:nexora/providers/playlist_import_provider.dart';
import 'package:nexora/providers/x_auth_provider.dart';
import 'package:nexora/repositories/media_repository.dart';
import 'package:nexora/services/api_service.dart';
import 'package:nexora/services/device_file_service.dart';
import 'package:nexora/services/download_preferences_service.dart';
import 'package:nexora/services/web_socket_service.dart';
import 'package:nexora/utils/platform_display.dart';
import 'package:nexora/widgets/settings_content.dart';

class _FakePreferencesService extends DownloadPreferencesService {
  _FakePreferencesService(this._preferences);

  final DownloadPreferences _preferences;

  @override
  Future<DownloadPreferences> load() async => _preferences;

  @override
  Future<void> save(DownloadPreferences preferences) async {}
}

class _RecordedCall {
  const _RecordedCall({
    required this.path,
    required this.data,
    required this.headers,
  });

  final String path;
  final Map<String, dynamic>? data;
  final Map<String, dynamic>? headers;
}

class _ConsistencyApiService implements ApiService {
  final List<_RecordedCall> calls = [];
  ApiException? playlistError;

  @override
  Future<Map<String, dynamic>> postJson(
    String path, {
    Map<String, dynamic>? data,
    Map<String, dynamic>? headers,
    CancelToken? cancelToken,
  }) async {
    calls.add(_RecordedCall(path: path, data: data, headers: headers));
    final url = data?['url'] as String? ?? '';

    if (path.contains('/media/playlist/info')) {
      if (playlistError != null) {
        throw playlistError!;
      }
      return {
        'success': true,
        'message': 'Success',
        'data': {
          'title': 'Test Playlist',
          'total_count': 1,
          'items': [
            {
              'title': 'Clip 1',
              'webpage_url': url,
            },
          ],
        },
      };
    }

    if (path.contains('/media/info')) {
      return {
        'success': true,
        'message': 'Success',
        'data': {
          'id': 'item_1',
          'platform': 'youtube',
          'title': 'Sample Video',
          'webpage_url': url,
          'extractor': 'youtube',
          'extractor_key': 'Youtube',
          'video_qualities': [
            {'label': '720p HD', 'height': 720, 'extension': 'mp4'},
            {'label': '1080p Full HD', 'height': 1080, 'extension': 'mp4'},
          ],
          'audio_options': [
            {'label': 'MP3', 'extension': 'mp3'},
          ],
        },
      };
    }

    return {'success': true};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeInstagramAuthController extends InstagramAuthController {
  _FakeInstagramAuthController(this._session);

  final InstagramAuthSession? _session;
  bool invalidated = false;
  bool wasExpired = false;
  String? invalidationReason;

  @override
  InstagramAuthState build() {
    if (_session != null) {
      return InstagramAuthState.authenticated(_session);
    }
    return const InstagramAuthState.unauthenticated();
  }

  @override
  Future<void> handleSessionInvalidated({
    bool isExpired = false,
    String? reason,
  }) async {
    invalidated = true;
    wasExpired = isExpired;
    invalidationReason = reason;
    state = isExpired
        ? InstagramAuthState.expired(reason ?? 'Expired')
        : const InstagramAuthState.unauthenticated();
  }
}

class _FakeXAuthController extends XAuthController {
  _FakeXAuthController(this._session);

  final XAuthSession? _session;

  @override
  XAuthState build() {
    if (_session != null) {
      return XAuthState.authenticated(_session);
    }
    return const XAuthState.unauthenticated();
  }
}

void main() {
  group('Platform Display Name & Settings Consistency', () {
    test('formats all 9 supported platforms plus aliases and fallbacks', () {
      expect(formatPlatformDisplayName('youtube'), 'YouTube');
      expect(formatPlatformDisplayName('tiktok'), 'TikTok');
      expect(formatPlatformDisplayName('twitter'), 'X / Twitter');
      expect(formatPlatformDisplayName('x'), 'X / Twitter');
      expect(formatPlatformDisplayName('instagram'), 'Instagram');
      expect(formatPlatformDisplayName('facebook'), 'Facebook');
      expect(formatPlatformDisplayName('reddit'), 'Reddit');
      expect(formatPlatformDisplayName('hanime'), 'Hanime');
      expect(formatPlatformDisplayName('danbooru'), 'Danbooru');
      expect(formatPlatformDisplayName('rule34video'), 'Rule34Video');
      expect(formatPlatformDisplayName(''), 'Unknown');
      expect(formatPlatformDisplayName('  '), 'Unknown');
      expect(formatPlatformDisplayName('dailymotion'), 'Dailymotion');
    });

    testWidgets(
      'SettingsContent renders Supported Platforms with all 9 platforms Available and zero Coming Soon',
      (tester) async {
        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              home: Scaffold(
                body: SettingsContent(),
              ),
            ),
          ),
        );

        expect(find.text('Supported Platforms'), findsAtLeastNWidgets(1));
        expect(find.text('9 Available'), findsOneWidget);
        expect(find.text('Download Preferences'), findsOneWidget);
        expect(find.text('Appearance'), findsOneWidget);
        expect(find.text('Future Support'), findsNothing);
        expect(find.text('Coming Soon'), findsNothing);

        for (final name in kSupportedPlatformDisplayNames) {
          expect(find.text(name), findsOneWidget);
        }
      },
    );
  });

  group('Batch Import DownloadPreferences Auto-Selection Consistency', () {
    test('default askEveryTime preference leaves batch item unselected',
        () async {
      final apiService = _ConsistencyApiService();
      final container = ProviderContainer(
        overrides: [
          apiServiceProvider.overrideWithValue(apiService),
          mediaRepositoryProvider.overrideWithValue(
            MediaRepository(
              apiService,
              const WebSocketService(),
              const DeviceFileService(),
            ),
          ),
          downloadPreferencesServiceProvider.overrideWithValue(
            _FakePreferencesService(const DownloadPreferences()),
          ),
        ],
      );
      addTearDown(container.dispose);

      final controller = container.read(batchImportProvider.notifier);
      await controller
          .analyzeUrls(['https://www.youtube.com/watch?v=dQw4w9WgXcQ']);

      final state = container.read(batchImportProvider);
      expect(state.items, hasLength(1));
      expect(state.items.first.hasSelection, isFalse);
      expect(state.selectedReadyCount, 0);
    });

    test('bestAvailable preference auto-selects highest quality in Batch Import',
        () async {
      final apiService = _ConsistencyApiService();
      final container = ProviderContainer(
        overrides: [
          apiServiceProvider.overrideWithValue(apiService),
          mediaRepositoryProvider.overrideWithValue(
            MediaRepository(
              apiService,
              const WebSocketService(),
              const DeviceFileService(),
            ),
          ),
          downloadPreferencesServiceProvider.overrideWithValue(
            _FakePreferencesService(
              const DownloadPreferences(
                videoQuality: VideoQualityPreference.bestAvailable,
              ),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      final controller = container.read(batchImportProvider.notifier);
      await controller
          .analyzeUrls(['https://www.youtube.com/watch?v=dQw4w9WgXcQ']);

      final state = container.read(batchImportProvider);
      expect(state.items.first.hasSelection, isTrue);
      expect(state.items.first.mediaType, MediaDownloadType.video);
      expect(state.items.first.selectedVideoQuality?.height, 1080);
      expect(state.selectedReadyCount, 1);
    });

    test('MP3 audio preference auto-selects MP3 option in Batch Import',
        () async {
      final apiService = _ConsistencyApiService();
      final container = ProviderContainer(
        overrides: [
          apiServiceProvider.overrideWithValue(apiService),
          mediaRepositoryProvider.overrideWithValue(
            MediaRepository(
              apiService,
              const WebSocketService(),
              const DeviceFileService(),
            ),
          ),
          downloadPreferencesServiceProvider.overrideWithValue(
            _FakePreferencesService(
              const DownloadPreferences(
                videoQuality: VideoQualityPreference.askEveryTime,
                audio: AudioPreference.mp3,
              ),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      final controller = container.read(batchImportProvider.notifier);
      await controller
          .analyzeUrls(['https://www.youtube.com/watch?v=dQw4w9WgXcQ']);

      final state = container.read(batchImportProvider);
      expect(state.items.first.hasSelection, isTrue);
      expect(state.items.first.mediaType, MediaDownloadType.audio);
      expect(state.items.first.selectedAudioOptionLabel, 'MP3');
      expect(state.selectedReadyCount, 1);
    });
  });

  group('Playlist Import Auth Header & Host Consistency', () {
    test(
      'PlaylistImportController sends platform auth headers and handles session invalidation',
      () async {
        final apiService = _ConsistencyApiService();
        final igController = _FakeInstagramAuthController(
          InstagramAuthSession(
            sessionId: 'ig_playlist_sess_1',
            source: 'user_session',
            status: 'available',
            authenticated: true,
            expiresAt: DateTime.now().toUtc().add(const Duration(hours: 2)),
          ),
        );
        final xController = _FakeXAuthController(
          XAuthSession(
            sessionId: 'x_playlist_sess_1',
            source: 'user_session',
            status: 'available',
            authenticated: true,
            expiresAt: DateTime.now().toUtc().add(const Duration(hours: 2)),
          ),
        );

        final container = ProviderContainer(
          overrides: [
            apiServiceProvider.overrideWithValue(apiService),
            mediaRepositoryProvider.overrideWithValue(
              MediaRepository(
                apiService,
                const WebSocketService(),
                const DeviceFileService(),
              ),
            ),
            instagramAuthProvider.overrideWith(() => igController),
            xAuthProvider.overrideWith(() => xController),
          ],
        );
        addTearDown(container.dispose);

        final playlistController =
            container.read(playlistImportProvider.notifier);

        // Instagram URL
        playlistController
            .updateUrl('https://www.instagram.com/p/C123456/');
        await playlistController.previewPlaylist();
        expect(
          apiService.calls.last.headers,
          {'Instagram-Session-ID': 'ig_playlist_sess_1'},
        );

        // X URL
        playlistController
            .updateUrl('https://x.com/user/status/1234567890');
        await playlistController.previewPlaylist();
        expect(
          apiService.calls.last.headers,
          {'X-Session-ID': 'x_playlist_sess_1'},
        );

        // YouTube URL gets null headers
        playlistController
            .updateUrl('https://www.youtube.com/playlist?list=PL123');
        await playlistController.previewPlaylist();
        expect(apiService.calls.last.headers, isNull);

        // Expired Instagram session invalidation on error
        apiService.playlistError =
            const ApiException('Instagram authentication session has expired.');
        playlistController
            .updateUrl('https://www.instagram.com/p/C123456/');
        await playlistController.previewPlaylist();

        expect(igController.invalidated, isTrue);
        expect(igController.wasExpired, isTrue);
      },
    );

    test('isTikTokUrl and isXUrl strictly match backend hostname policies', () {
      expect(isTikTokUrl('https://tiktok.com/@user/video/123'), isTrue);
      expect(isTikTokUrl('https://www.tiktok.com/@user/video/123'), isTrue);
      expect(isTikTokUrl('https://vt.tiktok.com/ZS123456/'), isTrue);
      expect(isTikTokUrl('https://vm.tiktok.com/ZM123456/'), isTrue);
      expect(isTikTokUrl('https://vxtiktok.com/@user/video/123'), isFalse);

      expect(isXUrl('https://x.com/user/status/123'), isTrue);
      expect(isXUrl('https://www.x.com/user/status/123'), isTrue);
      expect(isXUrl('https://m.x.com/user/status/123'), isTrue);
      expect(isXUrl('https://mobile.x.com/user/status/123'), isTrue);
      expect(isXUrl('https://twitter.com/user/status/123'), isTrue);
      expect(isXUrl('https://www.twitter.com/user/status/123'), isTrue);
      expect(isXUrl('https://m.twitter.com/user/status/123'), isTrue);
      expect(isXUrl('https://mobile.twitter.com/user/status/123'), isTrue);
      expect(isXUrl('https://evil.x.com/user/status/123'), isFalse);
      expect(isXUrl('https://evil.twitter.com/user/status/123'), isFalse);
    });
  });
}
