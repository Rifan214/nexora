import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexora/core/network/api_exception.dart';
import 'package:nexora/core/theme/app_theme.dart';
import 'package:nexora/models/batch_import.dart';
import 'package:nexora/models/download_history_item.dart';
import 'package:nexora/models/instagram_auth_session.dart';
import 'package:nexora/models/media_download_type.dart';
import 'package:nexora/models/media_metadata.dart';
import 'package:nexora/models/media_state.dart';
import 'package:nexora/models/tracked_download.dart';
import 'package:nexora/providers/history_provider.dart';
import 'package:nexora/providers/instagram_auth_provider.dart';
import 'package:nexora/providers/media_provider.dart';
import 'package:nexora/providers/theme_mode_provider.dart';
import 'package:nexora/repositories/media_repository.dart';
import 'package:nexora/screens/home_screen.dart';
import 'package:nexora/services/api_service.dart';
import 'package:nexora/services/device_file_service.dart';
import 'package:nexora/services/web_socket_service.dart';
import 'package:nexora/widgets/batch_import_sheet.dart';
import 'package:nexora/widgets/downloads_content.dart';
import 'package:nexora/widgets/history_content.dart';
import 'package:nexora/widgets/instagram_auth_card.dart';
import 'package:nexora/widgets/instagram_manual_cookie_dialog.dart';
import 'package:nexora/widgets/media_card_parts.dart';
import 'package:nexora/widgets/nexora_state_panel.dart';
import 'package:nexora/widgets/platform_auth_card.dart';
import 'package:nexora/widgets/platform_brand_icon.dart';
import 'package:nexora/widgets/settings_content.dart';
import 'package:nexora/widgets/tiktok_auth_card.dart';
import 'package:nexora/widgets/x_auth_card.dart';

class _ErrorThrowingApiService implements ApiService {
  _ErrorThrowingApiService(this.errorToThrow);

  final ApiException errorToThrow;

  @override
  Future<Map<String, dynamic>> postJson(
    String path, {
    Map<String, dynamic>? data,
    Map<String, dynamic>? headers,
    CancelToken? cancelToken,
  }) async {
    throw errorToThrow;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeInstagramAuthController extends InstagramAuthController {
  _FakeInstagramAuthController(this._session);

  final InstagramAuthSession? _session;

  @override
  InstagramAuthState build() {
    if (_session != null) {
      return InstagramAuthState.authenticated(_session);
    }
    return const InstagramAuthState.unauthenticated();
  }

  @override
  Future<void> restoreSession() async {}
}

void main() {
  group('v2 Redesign — 5-Palette Theme Engine & Settings', () {
    test('default accent palette is Coral Crimson Red', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(container.read(accentPaletteProvider), NexoraAccentPalette.coral);
    });

    testWidgets('Settings renders all 5 accent palettes and switches active palette',
        (tester) async {
      late ProviderContainer container;
      await tester.pumpWidget(
        ProviderScope(
          child: Consumer(
            builder: (context, ref, _) {
              container = ProviderScope.containerOf(context);
              final palette = ref.watch(accentPaletteProvider);
              return MaterialApp(
                theme: AppTheme.lightFor(palette),
                darkTheme: AppTheme.darkFor(palette),
                home: const Scaffold(body: SettingsContent()),
              );
            },
          ),
        ),
      );

      for (final palette in NexoraAccentPalette.values) {
        expect(find.text(palette.label), findsOneWidget);
      }

      await tester.ensureVisible(find.text('Emerald'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Emerald'));
      await tester.pumpAndSettle();
      expect(container.read(accentPaletteProvider), NexoraAccentPalette.emerald);

      await tester.ensureVisible(find.text('Violet'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Violet'));
      await tester.pumpAndSettle();
      expect(container.read(accentPaletteProvider), NexoraAccentPalette.violet);
    });
  });

  group('v2 Redesign — Context-Aware Error Taxonomy & Above-the-Fold Home', () {
    testWidgets(
      'guest auth_required failure renders Warning Yellow banner with Import Session CTA',
      (tester) async {
        final fakeApi = _ErrorThrowingApiService(
          const ApiException(
            'Instagram login required to access this Reel.',
            code: 'INSTAGRAM_MEDIA_NOT_AVAILABLE',
            platform: 'instagram',
            actionHint: 'import_session',
            category: 'auth_required',
            authenticated: false,
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              apiServiceProvider.overrideWithValue(fakeApi),
              mediaRepositoryProvider.overrideWithValue(
                MediaRepository(
                  fakeApi,
                  const WebSocketService(),
                  const DeviceFileService(),
                ),
              ),
              instagramAuthProvider.overrideWith(
                () => _FakeInstagramAuthController(null),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.darkFor(NexoraAccentPalette.coral),
              home: const HomeScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextField),
          'https://www.instagram.com/reel/DfCTfXHIReu/',
        );
        await tester.pump();
        await tester.tap(find.text('Analyze'));
        await tester.pumpAndSettle();

        final panel = tester.widget<NexoraStatePanel>(
          find.byType(NexoraStatePanel),
        );
        expect(panel.tone, NexoraStateTone.warning);
        expect(find.text('Authentication Required'), findsOneWidget);
        expect(find.text('Import Instagram Session'), findsOneWidget);
        expect(find.text('Instagram Session Active'), findsNothing);
      },
    );

    testWidgets(
      'authenticated media_unavailable failure renders green Session Active chip and hides Import Cookie CTA',
      (tester) async {
        final activeSession = InstagramAuthSession(
          sessionId: 'a1b2c3d4e5f60718293a4b5c6d7e8f90',
          status: 'available',
          authenticated: true,
          expiresAt: DateTime.now().add(const Duration(hours: 2)),
        );
        final fakeApi = _ErrorThrowingApiService(
          const ApiException(
            'Your Instagram session is active, but this media appears deleted or unavailable.',
            code: 'INSTAGRAM_MEDIA_NOT_AVAILABLE',
            platform: 'instagram',
            category: 'media_unavailable',
            authenticated: true,
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              apiServiceProvider.overrideWithValue(fakeApi),
              mediaRepositoryProvider.overrideWithValue(
                MediaRepository(
                  fakeApi,
                  const WebSocketService(),
                  const DeviceFileService(),
                ),
              ),
              instagramAuthProvider.overrideWith(
                () => _FakeInstagramAuthController(activeSession),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.darkFor(NexoraAccentPalette.coral),
              home: const HomeScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextField),
          'https://www.instagram.com/reel/DeletedPost99/',
        );
        await tester.pump();
        await tester.tap(find.text('Analyze'));
        await tester.pumpAndSettle();

        final panel = tester.widget<NexoraStatePanel>(
          find.byType(NexoraStatePanel),
        );
        expect(panel.tone, NexoraStateTone.error);
        expect(find.text('Media Unavailable'), findsOneWidget);
        expect(find.text('Instagram Session Active'), findsOneWidget);
        expect(find.text('Import Instagram Session'), findsNothing);
        expect(find.text('Reconnect Instagram Session'), findsNothing);
      },
    );
  });

  group('v2 Redesign — Downloads & History Cover Thumbnails and Cancel Label', () {
    testWidgets('Downloads renders cover thumbnail and Cancel label (not Cancel Job)',
        (tester) async {
      const metadata = MediaMetadata(
        platform: 'rule34video',
        title: 'Sample Animation Clip',
        webpageUrl: 'https://rule34video.com/video/1234/',
        extractor: 'rule34video',
        extractorKey: 'Rule34Video',
        durationSeconds: 102,
      );
      const tracked = TrackedDownload(
        jobId: 'job-1',
        metadata: metadata,
        mediaType: MediaDownloadType.video,
        status: 'processing',
        progress: 45,
        speedBps: 2500000,
        etaSeconds: 10,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkFor(NexoraAccentPalette.coral),
          home: Scaffold(
            body: DownloadsContent(
              downloads: const [tracked],
              onCancelDownload: (_) {},
              onClearCompleted: () {},
              onClearFailed: () {},
              onRetryFailedDownload: (_) async {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NexoraMediaThumbnail), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Cancel Job'), findsNothing);
    });

    testWidgets('History renders cover thumbnail for downloaded items',
        (tester) async {
      final item = DownloadHistoryItem(
        id: 'hist-1',
        title: 'Downloaded Reel',
        mediaType: MediaDownloadType.video,
        selectedQuality: '1080p',
        platform: 'instagram',
        durationSeconds: 48,
        fileSizeBytes: 12500000,
        localFilePath: '/tmp/nonexistent.mp4',
        createdAt: DateTime(2026, 12, 18),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            downloadHistoryProvider.overrideWith(() => _FakeHistoryNotifier([item])),
          ],
          child: MaterialApp(
            theme: AppTheme.darkFor(NexoraAccentPalette.coral),
            home: const Scaffold(body: HistoryContent()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NexoraMediaThumbnail), findsOneWidget);
      expect(find.text('Downloaded Reel'), findsOneWidget);
      expect(find.text('Nexora'), findsNothing);
    });

    testWidgets(
      'History displays platform filter chips immediately on first load and sorts Newest/Oldest cleanly',
      (tester) async {
        final olderItem = DownloadHistoryItem(
          id: 'hist-old',
          title: 'Older Danbooru Post',
          mediaType: MediaDownloadType.video,
          platform: 'danbooru',
          localFilePath: '/tmp/old.mp4',
          createdAt: DateTime(2026, 12, 1),
        );
        final newerItem = DownloadHistoryItem(
          id: 'hist-new',
          title: 'Newer Rule34 Video',
          mediaType: MediaDownloadType.video,
          platform: 'rule34video',
          localFilePath: '/tmp/new.mp4',
          createdAt: DateTime(2026, 12, 18),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              downloadHistoryProvider
                  .overrideWith(() => _FakeHistoryNotifier([olderItem, newerItem])),
            ],
            child: MaterialApp(
              theme: AppTheme.darkFor(NexoraAccentPalette.coral),
              home: const Scaffold(body: HistoryContent()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('All Platforms'), findsOneWidget);
        expect(find.text('Danbooru'), findsAtLeastNWidgets(1));
        expect(find.text('Rule34Video'), findsAtLeastNWidgets(1));
        expect(find.text('Newest'), findsOneWidget);
        expect(find.text('Oldest'), findsOneWidget);

        // Newest first by default
        expect(
          tester.getTopLeft(find.text('Newer Rule34 Video')).dy,
          lessThan(tester.getTopLeft(find.text('Older Danbooru Post')).dy),
        );

        await tester.tap(find.text('Oldest'));
        await tester.pumpAndSettle();

        // Oldest first after toggling inline sort
        expect(
          tester.getTopLeft(find.text('Older Danbooru Post')).dy,
          lessThan(tester.getTopLeft(find.text('Newer Rule34 Video')).dy),
        );
      },
    );

    testWidgets(
      'Non-home screens omit Nexora brand header and Home/Settings render authentic PlatformBrandIcons',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: AppTheme.darkFor(NexoraAccentPalette.coral),
              home: const Scaffold(
                body: DownloadsContent(
                  downloads: [],
                  onCancelDownload: _noopCancel,
                  onClearCompleted: _noop,
                  onClearFailed: _noop,
                  onRetryFailedDownload: _noopRetry,
                ),
              ),
            ),
          ),
        );
        expect(find.text('Nexora'), findsNothing);

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: AppTheme.darkFor(NexoraAccentPalette.coral),
              home: const Scaffold(body: SettingsContent()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Nexora'), findsNothing);
        expect(find.byType(XAuthCard), findsOneWidget);
        expect(find.byType(TikTokAuthCard), findsOneWidget);
        expect(find.byType(InstagramAuthCard), findsOneWidget);
        expect(find.byType(PlatformBrandIcon), findsAtLeastNWidgets(12));

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: AppTheme.darkFor(NexoraAccentPalette.coral),
              home: const HomeScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Nexora'), findsOneWidget);
        expect(find.byType(PlatformBrandIcon), findsNWidgets(9));
        expect(find.byTooltip('YouTube'), findsOneWidget);
        expect(find.byTooltip('Rule34Video'), findsOneWidget);
      },
    );

    testWidgets(
      'PlatformAuthCard bolds cookie expiry duration when authenticated',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkFor(NexoraAccentPalette.coral),
            home: const Scaffold(
              body: PlatformAuthCard(
                title: 'Instagram',
                platformLabel: 'Instagram',
                platformId: 'instagram',
                icon: Icons.camera_alt_outlined,
                status: PlatformAuthCardStatus.authenticated,
                remainingDuration: Duration(hours: 2, minutes: 15),
                guestDescription: 'Guest mode.',
                connectedDescription: 'Ready to fetch protected reels.',
                expiredDescription: 'Expired.',
                onImportSession: _noop,
                onDisconnect: _noop,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final textWidget = tester.widget<Text>(
          find.textContaining('Expires in 2h 15m.'),
        );
        final rootSpan = textWidget.textSpan! as TextSpan;
        final expirySpan = rootSpan.children!
            .whereType<TextSpan>()
            .firstWhere((span) => span.text == 'Expires in 2h 15m.');
        expect(expirySpan.style?.fontWeight, FontWeight.w700);
      },
    );

    testWidgets(
      'HomeScreen omits estimated filesize label under video resolution chips',
      (tester) async {
        const metadata = MediaMetadata(
          platform: 'rule34video',
          title: 'Sample Video',
          webpageUrl: 'https://rule34video.com/video/1234/',
          extractor: 'rule34video',
          extractorKey: 'Rule34Video',
          durationSeconds: 112,
          videoQualities: [
            VideoQuality(
              label: '1080p Full HD',
              height: 1080,
              extension: 'mp4',
              estimatedFilesize: 57671680,
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              mediaProvider.overrideWith(
                () => _FakeMediaNotifier(
                  const MediaState.success(metadata: metadata),
                ),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.darkFor(NexoraAccentPalette.coral),
              home: const HomeScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('1080p Full HD'), findsOneWidget);
        expect(find.textContaining('~ '), findsNothing);
        expect(find.textContaining('MB'), findsNothing);
      },
    );
  });

  group('Batch Import Auto-Fix & Unified Dialog Buttons', () {
    test('extractCleanBatchUrls cleans mixed text into valid deduplicated URLs', () {
      const mixed = '''
=====================================
# Comment with https://example.com/commented
// Another comment https://example.com/slash
Placeholder: https://www.tiktok.com/@<user>/video/<id>
Valid one (https://youtu.be/gGz9rPR4pbw?si=abc), and https://www.instagram.com/reel/DfCTfXHIReu/.
Duplicate https://youtu.be/gGz9rPR4pbw?si=abc
ftp://invalid.example.com/file
https://
''';
      final cleaned = extractCleanBatchUrls(mixed);
      expect(cleaned, [
        'https://youtu.be/gGz9rPR4pbw?si=abc',
        'https://www.instagram.com/reel/DfCTfXHIReu/',
      ]);

      final validation = validateBatchUrlLines(cleaned);
      expect(validation.hasInvalidUrls, isFalse);
      expect(validation.validUrls, cleaned);
    });

    testWidgets(
      'BatchImportSheet invalid URL dialog buttons match 44px height and Auto-Fix cleans input',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: AppTheme.darkFor(NexoraAccentPalette.coral),
              home: const Scaffold(body: BatchImportSheet()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextField),
          'Header line\n'
          'https://youtu.be/gGz9rPR4pbw?si=abc\n'
          '# comment https://example.com/skip\n'
          'https://www.instagram.com/reel/DfCTfXHIReu/\n',
        );
        await tester.pumpAndSettle();

        expect(find.text('Auto-Fix'), findsOneWidget);

        await tester.tap(find.text('Analyze URLs'));
        await tester.pumpAndSettle();

        expect(find.text('Invalid URLs detected'), findsOneWidget);
        final closeButton = find.widgetWithText(OutlinedButton, 'Close');
        final autoFixButton =
            find.widgetWithText(FilledButton, 'Auto-Fix URLs');
        expect(closeButton, findsOneWidget);
        expect(autoFixButton, findsOneWidget);
        expect(tester.getSize(closeButton).height, 44.0);
        expect(tester.getSize(autoFixButton).height, 44.0);

        await tester.tap(autoFixButton);
        await tester.pumpAndSettle();

        final textField = tester.widget<TextField>(find.byType(TextField));
        expect(
          textField.controller!.text,
          'https://youtu.be/gGz9rPR4pbw?si=abc\n'
          'https://www.instagram.com/reel/DfCTfXHIReu/',
        );
        expect(find.text('2 URLs detected'), findsOneWidget);
        expect(find.text('Auto-Fix'), findsNothing);
      },
    );

    testWidgets(
      'PlatformCookieImportDialog Cancel and Connect buttons share 44px height',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: AppTheme.darkFor(NexoraAccentPalette.coral),
              home: const Scaffold(
                body: InstagramManualCookieDialog(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final cancelButton =
            find.byKey(const Key('instagram_cancel_button'));
        final connectButton =
            find.byKey(const Key('instagram_connect_button'));
        expect(cancelButton, findsOneWidget);
        expect(connectButton, findsOneWidget);
        expect(tester.getSize(cancelButton).height, 44.0);
        expect(tester.getSize(connectButton).height, 44.0);
      },
    );
  });
}

void _noop() {}
void _noopCancel(String _) {}
Future<void> _noopRetry(String _) async {}

class _FakeMediaNotifier extends MediaController {
  _FakeMediaNotifier(this._initialState);

  final MediaState _initialState;

  @override
  MediaState build() => _initialState;
}

class _FakeHistoryNotifier extends DownloadHistoryController {
  _FakeHistoryNotifier(this._items);

  final List<DownloadHistoryItem> _items;

  @override
  Future<List<DownloadHistoryItem>> build() async => _items;
}
