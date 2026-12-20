import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexora/core/network/api_exception.dart';
import 'package:nexora/models/batch_import.dart';
import 'package:nexora/models/download_history_item.dart';
import 'package:nexora/models/download_preferences.dart';
import 'package:nexora/models/media_download_type.dart';
import 'package:nexora/providers/batch_import_provider.dart';
import 'package:nexora/providers/download_preferences_provider.dart';
import 'package:nexora/repositories/media_repository.dart';
import 'package:nexora/services/api_service.dart';
import 'package:nexora/services/cookie_file_picker_service.dart';
import 'package:nexora/services/device_file_service.dart';
import 'package:nexora/services/download_preferences_service.dart';
import 'package:nexora/services/web_socket_service.dart';
import 'package:nexora/utils/platform_display.dart';
import 'package:nexora/widgets/download_progress_status.dart';
import 'package:nexora/widgets/instagram_auth_card.dart';
import 'package:nexora/widgets/instagram_manual_cookie_dialog.dart';
import 'package:nexora/widgets/nexora_navigation_bar.dart';
import 'package:nexora/widgets/platform_auth_card.dart';
import 'package:nexora/widgets/platform_cookie_import_dialog.dart';
import 'package:nexora/widgets/tiktok_auth_card.dart';
import 'package:nexora/widgets/x_auth_card.dart';

class _FakePreferencesService extends DownloadPreferencesService {
  _FakePreferencesService(this._preferences);

  final DownloadPreferences _preferences;

  @override
  Future<DownloadPreferences> load() async => _preferences;

  @override
  Future<void> save(DownloadPreferences preferences) async {}
}

class _BatchFakeApiService implements ApiService {
  @override
  Future<Map<String, dynamic>> postJson(
    String path, {
    Map<String, dynamic>? data,
    Map<String, dynamic>? headers,
    CancelToken? cancelToken,
  }) async {
    final url = data?['url'] as String? ?? '';
    return {
      'success': true,
      'message': 'Success',
      'data': {
        'id': 'id_${url.hashCode}',
        'platform': 'youtube',
        'title': 'Title for $url',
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

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoopFilePicker implements CookieFilePickerClient {
  const _NoopFilePicker();

  @override
  Future<String?> pickAndReadCookieFile() async => null;
}

void main() {
  group('Unified Auth Cards & Cookie Import Dialog Consistency', () {
    testWidgets(
      'X, TikTok, and Instagram auth cards share PlatformAuthCard with 1 primary FilledButton each',
      (tester) async {
        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: Column(
                    children: [
                      XAuthCard(),
                      TikTokAuthCard(),
                      InstagramAuthCard(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(PlatformAuthCard), findsNWidgets(3));
        expect(find.byType(FilledButton), findsNWidgets(3));
        expect(find.text('Import X Session'), findsOneWidget);
        expect(find.text('Import TikTok Session'), findsOneWidget);
        expect(find.text('Import Instagram Session'), findsOneWidget);
      },
    );

    testWidgets(
      'PlatformCookieImportDialog renders privacy note, places error banner above file import button, and cancels cleanly',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              cookieFilePickerProvider.overrideWithValue(const _NoopFilePicker()),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: Builder(
                  builder: (context) => ElevatedButton(
                    key: const Key('open_ig_dialog'),
                    onPressed: () => showPlatformCookieImportDialog(
                      context,
                      'instagram',
                    ),
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('open_ig_dialog')));
        await tester.pumpAndSettle();

        expect(find.byType(InstagramManualCookieDialog), findsOneWidget);
        expect(
          find.textContaining('Nexora parses cookies locally'),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('instagram_connect_button')));
        await tester.pumpAndSettle();

        final errorFinder = find.byKey(const Key('manual_cookie_error_text'));
        final importBtnFinder =
            find.byKey(const Key('instagram_import_file_button'));
        expect(errorFinder, findsOneWidget);
        expect(
          tester.getTopLeft(errorFinder).dy,
          lessThan(tester.getTopLeft(importBtnFinder).dy),
        );

        await tester.enterText(
          find.byKey(const Key('instagram_sessionid_field')),
          'discard_me',
        );
        await tester.tap(find.byKey(const Key('instagram_cancel_button')));
        await tester.pumpAndSettle();

        expect(find.byType(InstagramManualCookieDialog), findsNothing);
      },
    );
  });

  group('Navigation Bar & Batch Import Redesign Controls', () {
    testWidgets(
      'NexoraNavigationBar renders icon-only destinations with tooltips and shows active download Badge count on Downloads',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              bottomNavigationBar: NexoraNavigationBar(
                selectedIndex: 0,
                onDestinationSelected: (_) {},
                activeDownloadCount: 3,
              ),
            ),
          ),
        );

        expect(find.text('Home'), findsNothing);
        expect(find.text('Downloads'), findsNothing);
        expect(find.text('History'), findsNothing);
        expect(find.text('Settings'), findsNothing);
        expect(find.byTooltip('Home'), findsOneWidget);
        expect(find.byTooltip('Downloads'), findsOneWidget);
        expect(find.byTooltip('History'), findsOneWidget);
        expect(find.byTooltip('Settings'), findsOneWidget);

        final badges =
            tester.widgetList<Badge>(find.byType(Badge)).toList(growable: false);
        expect(badges, isNotEmpty);
        expect(badges.any((b) => b.isLabelVisible), isTrue);
        expect(find.text('3'), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              bottomNavigationBar: NexoraNavigationBar(
                selectedIndex: 0,
                onDestinationSelected: (_) {},
                activeDownloadCount: 0,
              ),
            ),
          ),
        );

        final zeroBadges =
            tester.widgetList<Badge>(find.byType(Badge)).toList(growable: false);
        expect(zeroBadges.every((b) => !b.isLabelVisible), isTrue);
      },
    );

    test(
      'BatchImportController.applyBestVideoToAll and applyAudioToAll update all ready items',
      () async {
        final apiService = _BatchFakeApiService();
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
        await controller.analyzeUrls(const [
          'https://www.youtube.com/watch?v=alpha',
          'https://www.youtube.com/watch?v=beta',
        ]);

        var state = container.read(batchImportProvider);
        expect(state.items, hasLength(2));
        expect(state.items.every((item) => item.status == BatchImportItemStatus.ready), isTrue);
        expect(state.selectedReadyCount, 0);

        controller.applyBestVideoToAll();
        state = container.read(batchImportProvider);
        expect(state.selectedReadyCount, 2);
        for (final item in state.items) {
          expect(item.mediaType, MediaDownloadType.video);
          expect(item.selectedVideoQuality?.height, 1080);
        }

        controller.applyAudioToAll();
        state = container.read(batchImportProvider);
        expect(state.selectedReadyCount, 2);
        for (final item in state.items) {
          expect(item.mediaType, MediaDownloadType.audio);
          expect(item.selectedAudioOptionLabel, 'MP3');
        }
      },
    );
  });

  group('Telemetry Formatting, History v2 Roundtrip, ApiException Hints & URL Detection', () {
    test('friendlyDownloadStatus handles multi-stage values and telemetry formatters', () {
      expect(
        friendlyDownloadStatus(
          backendStatus: 'processing',
          backendProgress: 10,
          isSavingToDevice: false,
          stage: 'extracting',
        ),
        'Extracting streams...',
      );
      expect(
        friendlyDownloadStatus(
          backendStatus: 'processing',
          backendProgress: 45,
          isSavingToDevice: false,
          stage: 'downloading',
        ),
        'Downloading media...',
      );
      expect(
        friendlyDownloadStatus(
          backendStatus: 'processing',
          backendProgress: 99,
          isSavingToDevice: false,
          stage: 'muxing',
        ),
        'Muxing audio & video...',
      );
      expect(
        friendlyDownloadStatus(
          backendStatus: 'processing',
          backendProgress: 99,
          isSavingToDevice: false,
          stage: 'validating',
        ),
        'Validating media...',
      );

      expect(formatByteCount(512), '512 B');
      expect(formatByteCount(2048), '2 KB');
      expect(formatByteCount(5 * 1024 * 1024), '5.0 MB');
      expect(formatByteCount(2 * 1024 * 1024 * 1024), '2.00 GB');

      expect(
        formatByteProgress(5 * 1024 * 1024, 10 * 1024 * 1024),
        '5.0 MB / 10.0 MB',
      );
      expect(formatByteProgress(2048, null), '2 KB');
      expect(formatTransferSpeed(1.5 * 1024 * 1024), '1.5 MB/s');
      expect(formatTransferSpeed(500 * 1024), '500 KB/s');
      expect(formatEta(42), '42s left');
      expect(formatEta(90), '1m 30s left');
      expect(formatEta(3660), '1h 1m left');
    });

    test('DownloadHistoryItem serializes and deserializes v2 columns and v1 null rows', () {
      final created = DateTime.fromMillisecondsSinceEpoch(1700000000000);
      final v2Item = DownloadHistoryItem(
        id: 'hist_1',
        title: 'Demo Video',
        thumbnailUrl: 'https://example.com/thumb.jpg',
        mediaType: MediaDownloadType.video,
        selectedQuality: '1080p',
        localFilePath: '/storage/emulated/0/Movies/Nexora/demo.mp4',
        createdAt: created,
        durationSeconds: 95,
        platform: 'instagram',
        uploader: '@creator',
        sourceUrl: 'https://www.instagram.com/reel/abc123/',
        fileSizeBytes: 12345678,
      );

      final roundtrip = DownloadHistoryItem.fromDatabase(v2Item.toDatabase());
      expect(roundtrip.id, 'hist_1');
      expect(roundtrip.title, 'Demo Video');
      expect(roundtrip.platform, 'instagram');
      expect(roundtrip.uploader, '@creator');
      expect(roundtrip.sourceUrl, 'https://www.instagram.com/reel/abc123/');
      expect(roundtrip.fileSizeBytes, 12345678);

      final v1LegacyRow = <String, Object?>{
        'id': 'legacy_1',
        'title': 'Legacy Clip',
        'thumbnail': null,
        'media_type': 'audio',
        'selected_quality': 'MP3',
        'local_file_path': '/storage/emulated/0/Music/Nexora/legacy.mp3',
        'created_at': 1690000000000,
        'duration_seconds': null,
      };
      final parsedLegacy = DownloadHistoryItem.fromDatabase(v1LegacyRow);
      expect(parsedLegacy.mediaType, MediaDownloadType.audio);
      expect(parsedLegacy.platform, isNull);
      expect(parsedLegacy.uploader, isNull);
      expect(parsedLegacy.sourceUrl, isNull);
      expect(parsedLegacy.fileSizeBytes, isNull);
    });

    test('ApiException exposes structured auth hints and supportsSessionRecovery', () {
      const importHint = ApiException(
        'Login required',
        code: 'TIKTOK_LOGIN_REQUIRED',
        platform: 'tiktok',
        actionHint: 'import_session',
      );
      expect(importHint.code, 'TIKTOK_LOGIN_REQUIRED');
      expect(importHint.platform, 'tiktok');
      expect(importHint.actionHint, 'import_session');
      expect(importHint.supportsSessionRecovery, isTrue);

      const reconnectHint = ApiException(
        'Session expired',
        code: 'SESSION_EXPIRED',
        platform: 'instagram',
        actionHint: 'reconnect_session',
      );
      expect(reconnectHint.supportsSessionRecovery, isTrue);

      const plainError = ApiException(
        'Network failure',
        code: 'NETWORK_ERROR',
      );
      expect(plainError.supportsSessionRecovery, isFalse);
    });

    test('detectDisplayPlatformFromUrl identifies all 9 supported platforms safely', () {
      expect(
        detectDisplayPlatformFromUrl('https://www.youtube.com/watch?v=123'),
        'YouTube',
      );
      expect(
        detectDisplayPlatformFromUrl('https://youtu.be/123'),
        'YouTube',
      );
      expect(
        detectDisplayPlatformFromUrl('https://www.tiktok.com/@u/video/1'),
        'TikTok',
      );
      expect(
        detectDisplayPlatformFromUrl('https://x.com/user/status/123'),
        'X / Twitter',
      );
      expect(
        detectDisplayPlatformFromUrl('https://www.instagram.com/reel/abc/'),
        'Instagram',
      );
      expect(
        detectDisplayPlatformFromUrl('https://www.facebook.com/watch/?v=1'),
        'Facebook',
      );
      expect(
        detectDisplayPlatformFromUrl('https://www.reddit.com/r/all/comments/1/'),
        'Reddit',
      );
      expect(
        detectDisplayPlatformFromUrl('https://hanime.tv/videos/hentai/sample'),
        'Hanime',
      );
      expect(
        detectDisplayPlatformFromUrl('https://danbooru.donmai.us/posts/1'),
        'Danbooru',
      );
      expect(
        detectDisplayPlatformFromUrl('https://rule34video.com/video/1/sample/'),
        'Rule34Video',
      );

      expect(
        detectDisplayPlatformFromUrl('https://notrule34video.com/video/1/'),
        isNull,
      );
      expect(
        detectDisplayPlatformFromUrl('https://evil.x.com/user/status/1'),
        isNull,
      );
      expect(
        detectDisplayPlatformFromUrl('ftp://youtube.com/watch?v=1'),
        isNull,
      );
    });
  });
}
