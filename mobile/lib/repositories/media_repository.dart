import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/network/api_exception.dart';
import '../core/network/api_paths.dart';
import '../models/completed_file_download.dart';
import '../models/download_job.dart';
import '../models/job_update.dart';
import '../models/media_download_type.dart';
import '../models/media_metadata.dart';
import '../models/platform_capability.dart';
import '../models/playlist_metadata.dart';
import '../services/api_service.dart';
import '../services/device_file_service.dart';
import '../services/web_socket_service.dart';

final mediaRepositoryProvider = Provider<MediaRepository>((ref) {
  return MediaRepository(
    ref.watch(apiServiceProvider),
    ref.watch(webSocketServiceProvider),
    ref.watch(deviceFileServiceProvider),
  );
});

class MediaRepository {
  const MediaRepository(
    this._apiService,
    this._webSocketService,
    this._deviceFileService,
  );

  final ApiService _apiService;
  final WebSocketService _webSocketService;
  final DeviceFileService _deviceFileService;

  Future<MediaMetadata> getMediaInfo(
    String url, {
    Map<String, dynamic>? headers,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiService.postJson(
      ApiPaths.mediaInfo,
      data: {'url': url.trim()},
      headers: headers,
      cancelToken: cancelToken,
    );
    final rawData = response['data'];
    final rawVideoQualities =
        rawData is Map ? rawData['video_qualities'] : null;
    final rawAudioOptions = rawData is Map ? rawData['audio_options'] : null;
    if (kDebugMode) {
      debugPrint(
        'MediaRepository /media/info video_qualities present=${rawVideoQualities is List} '
        'count=${rawVideoQualities is List ? rawVideoQualities.length : 0}',
      );
      debugPrint(
        'MediaRepository /media/info audio_options present=${rawAudioOptions is List} '
        'count=${rawAudioOptions is List ? rawAudioOptions.length : 0}',
      );
      debugPrint(
          'MediaRepository /media/info payload: ${jsonEncode(response)}');
    }
    final mediaResponse = MediaInfoResponse.fromJson(response);

    if (!mediaResponse.success) {
      throw _buildApiException(
        errorPayload: rawData == null ? response['error'] : response['error'],
        fallbackMessage: mediaResponse.message,
      );
    }

    final metadata = mediaResponse.data;
    if (metadata == null) {
      throw const ApiException('Invalid response from server.');
    }

    if (kDebugMode) {
      debugPrint(
        'MediaRepository parsed video quality count=${metadata.videoQualities.length} '
        'audio option count=${metadata.audioOptions.length}',
      );
    }

    return metadata;
  }

  Future<PlaylistMetadata> getPlaylistInfo(
    String url, {
    Map<String, dynamic>? headers,
  }) async {
    final response = await _apiService.postJson(
      ApiPaths.mediaPlaylistInfo,
      data: {'url': url.trim()},
      headers: headers,
    );
    final playlistResponse = PlaylistInfoResponse.fromJson(response);

    if (!playlistResponse.success) {
      throw _buildApiException(
        errorPayload: response['error'],
        fallbackMessage: playlistResponse.message,
      );
    }

    final playlist = playlistResponse.data;
    if (playlist == null) {
      throw const ApiException('Invalid response from server.');
    }
    return playlist;
  }

  Future<DownloadJobData> createDownloadJob({
    required String mediaUrl,
    required MediaDownloadType mediaType,
    VideoQuality? videoQuality,
    Map<String, dynamic>? headers,
    CancelToken? cancelToken,
  }) async {
    final qualityHeight = videoQuality?.height;
    if (mediaType == MediaDownloadType.video &&
        (qualityHeight == null || qualityHeight <= 0)) {
      throw const ApiException('Invalid selected video quality.');
    }

    final request = DownloadJobRequest(
      url: mediaUrl.trim(),
      mediaType: mediaType.requestValue,
      qualityHeight:
          mediaType == MediaDownloadType.video ? qualityHeight : null,
    );
    final response = await _apiService.postJson(
      ApiPaths.mediaDownload,
      data: request.toJson(),
      headers: headers,
      cancelToken: cancelToken,
    );
    final downloadResponse = DownloadJobResponse.fromJson(response);

    if (!downloadResponse.success) {
      throw _buildApiException(
        errorPayload: response['error'],
        fallbackMessage: downloadResponse.message,
      );
    }

    final job = downloadResponse.data;
    if (job == null) {
      throw const ApiException('Invalid response from server.');
    }

    return job;
  }

  Future<List<PlatformCapability>> getPlatforms({
    CancelToken? cancelToken,
  }) async {
    final response = await _apiService.getJson(
      ApiPaths.platforms,
      cancelToken: cancelToken,
    );
    if (response['success'] != true) {
      throw _buildApiException(
        errorPayload: response['error'],
        fallbackMessage: response['message'] as String? ??
            'Unable to load supported platforms.',
      );
    }
    final rawList = response['data'];
    if (rawList is! List) {
      throw const ApiException('Invalid platform list from server.');
    }
    return rawList
        .whereType<Map>()
        .map(
          (item) => PlatformCapability.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList(growable: false);
  }

  ApiException _buildApiException({
    required Object? errorPayload,
    required String fallbackMessage,
  }) {
    if (errorPayload is Map) {
      final err = Map<String, dynamic>.from(errorPayload);
      final details = (err['details'] as String?)?.trim();
      final code = (err['code'] as String?)?.trim();
      final platform = (err['platform'] as String?)?.trim();
      final actionHint = (err['action_hint'] as String?)?.trim();
      return ApiException(
        details != null && details.isNotEmpty ? details : fallbackMessage,
        code: code != null && code.isNotEmpty ? code : null,
        platform: platform != null && platform.isNotEmpty ? platform : null,
        actionHint:
            actionHint != null && actionHint.isNotEmpty ? actionHint : null,
      );
    }
    return ApiException(fallbackMessage);
  }

  Future<JobUpdate> cancelDownloadJob(
    String jobId, {
    CancelToken? cancelToken,
  }) async {
    final trimmedJobId = jobId.trim();
    if (trimmedJobId.isEmpty) {
      throw const ApiException('Invalid job id.');
    }

    final response = await _apiService.postJson(
      ApiPaths.cancelJob(trimmedJobId),
      cancelToken: cancelToken,
    );
    final success = response['success'] == true;
    if (!success) {
      final error = response['error'];
      final details = error is Map ? error['details'] : null;
      final message = details is String && details.trim().isNotEmpty
          ? details.trim()
          : response['message'];
      throw ApiException(
        message is String && message.trim().isNotEmpty
            ? message.trim()
            : 'Unable to cancel the download.',
      );
    }

    final rawData = response['data'];
    if (rawData is! Map) {
      throw const ApiException('Invalid cancellation response from server.');
    }

    return JobUpdate.fromJson(Map<String, dynamic>.from(rawData));
  }

  Stream<JobUpdate> listenToJob(String jobId) {
    final trimmedJobId = jobId.trim();
    if (trimmedJobId.isEmpty) {
      return Stream<JobUpdate>.error(const ApiException('Invalid job id.'));
    }

    return _listenToJob(trimmedJobId);
  }

  Future<String> downloadArtifactToTemporaryFile({
    required String downloadUrl,
    required String suggestedFilename,
    ProgressCallback? onReceiveProgress,
    CancelToken? cancelToken,
  }) async {
    final trimmedDownloadUrl = downloadUrl.trim();
    if (trimmedDownloadUrl.isEmpty) {
      throw const ApiException('Download URL is missing.');
    }

    final temporaryDirectory = await _prepareTemporaryDownloadDirectory();
    String? temporaryPath;

    try {
      await _apiService.downloadFile(
        trimmedDownloadUrl,
        savePath: (Headers headers) {
          temporaryPath = _deviceFileService.uniqueFilePath(
            directory: temporaryDirectory,
            filename: 'nexora-${DateTime.now().microsecondsSinceEpoch}.part',
          );
          return temporaryPath!;
        },
        onReceiveProgress: onReceiveProgress,
        cancelToken: cancelToken,
      );
      final completedTemporaryPath = temporaryPath;
      if (completedTemporaryPath == null ||
          completedTemporaryPath.isEmpty ||
          !await _deviceFileService.fileExists(completedTemporaryPath)) {
        throw const ApiException('Unable to save the downloaded file.');
      }
      return completedTemporaryPath;
    } on ApiException {
      rethrow;
    } on FileSystemException {
      throw const ApiException('Unable to write the downloaded file.');
    } catch (_) {
      throw const ApiException('Unable to download the file.');
    }
  }

  Future<CompletedFileDownload> saveDownloadedFileToDevice({
    required String temporaryFilePath,
    required String filename,
    required MediaDownloadType mediaType,
  }) async {
    final trimmedTempPath = temporaryFilePath.trim();
    if (trimmedTempPath.isEmpty ||
        !await _deviceFileService.fileExists(trimmedTempPath)) {
      throw const ApiException('Temporary download file is missing.');
    }

    final sanitizedFilename = _deviceFileService.sanitizeFilename(filename);
    try {
      final savedFile = await _deviceFileService.publishDownloadedFile(
        temporaryFilePath: trimmedTempPath,
        filename: sanitizedFilename,
        mediaType: mediaType,
      );
      // Clean up temporary file ONLY after successful save to device storage.
      await _deviceFileService.deleteFileIfPresent(trimmedTempPath);
      return savedFile;
    } on ApiException {
      rethrow;
    } on FileSystemException {
      throw const ApiException('Unable to save the downloaded file to device storage.');
    } catch (_) {
      throw const ApiException('Unable to save the downloaded file to device storage.');
    }
  }

  Future<CompletedFileDownload> downloadCompletedFile({
    required String downloadUrl,
    required String suggestedFilename,
    required MediaDownloadType mediaType,
    String? existingTemporaryPath,
    ProgressCallback? onReceiveProgress,
    CancelToken? cancelToken,
  }) async {
    final trimmedExisting = existingTemporaryPath?.trim();
    String targetTempPath;

    if (trimmedExisting != null &&
        trimmedExisting.isNotEmpty &&
        await downloadedFileExists(trimmedExisting)) {
      targetTempPath = trimmedExisting;
    } else {
      targetTempPath = await downloadArtifactToTemporaryFile(
        downloadUrl: downloadUrl,
        suggestedFilename: suggestedFilename,
        onReceiveProgress: onReceiveProgress,
        cancelToken: cancelToken,
      );
    }

    return saveDownloadedFileToDevice(
      temporaryFilePath: targetTempPath,
      filename: suggestedFilename,
      mediaType: mediaType,
    );
  }

  Future<bool> downloadedFileExists(String fileReference) {
    return _deviceFileService.fileExists(fileReference);
  }

  Future<void> deleteDownloadedFileIfPresent(String fileReference) {
    return _deviceFileService.deleteFileIfPresent(fileReference);
  }

  Future<void> openDownloadedFile(String filePath) {
    final trimmedPath = filePath.trim();
    if (trimmedPath.isEmpty) {
      throw const ApiException('Downloaded file path is missing.');
    }

    return _deviceFileService.openFile(trimmedPath);
  }

  Future<Directory> _prepareTemporaryDownloadDirectory() async {
    try {
      return await _deviceFileService.prepareTemporaryDownloadDirectory();
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException('Unable to prepare temporary download storage.');
    }
  }

  Stream<JobUpdate> _listenToJob(String jobId) async* {
    try {
      await for (final message
          in _webSocketService.connectJson(ApiPaths.jobWebSocket(jobId))) {
        yield JobUpdate.fromJson(message);
      }
    } on ApiException {
      rethrow;
    } on WebSocketServiceException catch (error) {
      throw ApiException(error.message);
    } catch (_) {
      throw const ApiException('Unable to receive download progress.');
    }
  }
}
