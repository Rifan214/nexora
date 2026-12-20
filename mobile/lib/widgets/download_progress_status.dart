/// Converts existing download state into one consistent, user-facing status.
/// It only changes copy; progress values continue to come from the provider.
String friendlyDownloadStatus({
  required String? backendStatus,
  required int backendProgress,
  required bool isSavingToDevice,
  String? stage,
}) {
  if (isSavingToDevice) {
    return 'Saving to device...';
  }

  final normalizedStatus = backendStatus?.trim().toLowerCase();
  if (normalizedStatus == null ||
      normalizedStatus.isEmpty ||
      normalizedStatus == 'pending') {
    return 'Preparing...';
  }

  if (normalizedStatus == 'processing') {
    final normalizedStage = stage?.trim().toLowerCase();
    if (normalizedStage == 'extracting') {
      return 'Extracting streams...';
    }
    if (normalizedStage == 'muxing') {
      return 'Muxing audio & video...';
    }
    if (normalizedStage == 'validating') {
      return 'Validating media...';
    }
    if (backendProgress >= 100) {
      return 'Processing media...';
    }
    if (backendProgress <= 0) {
      return 'Preparing download...';
    }
    return 'Downloading media...';
  }

  if (normalizedStatus == 'queued') {
    return 'Waiting';
  }

  if (normalizedStatus == 'cancelling') {
    return 'Cancelling...';
  }

  if (normalizedStatus == 'cancelled') {
    return 'Cancelled';
  }

  if (normalizedStatus == 'completed') {
    return 'Saving to device...';
  }

  return 'Processing media...';
}

String? formatByteCount(int? bytes) {
  if (bytes == null || bytes < 0) {
    return null;
  }
  if (bytes >= 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }
  if (bytes >= 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  if (bytes >= 1024) {
    return '${(bytes / 1024).toStringAsFixed(0)} KB';
  }
  return '$bytes B';
}

String? formatByteProgress(int? downloaded, int? total) {
  final dl = formatByteCount(downloaded);
  if (dl == null) {
    return null;
  }
  final tot = formatByteCount(total);
  if (tot == null || (total ?? 0) <= 0) {
    return dl;
  }
  return '$dl / $tot';
}

String? formatTransferSpeed(double? speedBps) {
  if (speedBps == null || speedBps <= 0) {
    return null;
  }
  if (speedBps >= 1024 * 1024) {
    return '${(speedBps / (1024 * 1024)).toStringAsFixed(1)} MB/s';
  }
  if (speedBps >= 1024) {
    return '${(speedBps / 1024).toStringAsFixed(0)} KB/s';
  }
  return '${speedBps.round()} B/s';
}

String? formatEta(int? etaSeconds) {
  if (etaSeconds == null || etaSeconds < 0) {
    return null;
  }
  if (etaSeconds < 60) {
    return '${etaSeconds}s left';
  }
  final minutes = etaSeconds ~/ 60;
  final seconds = etaSeconds % 60;
  if (minutes < 60) {
    return seconds > 0 ? '${minutes}m ${seconds}s left' : '${minutes}m left';
  }
  final hours = minutes ~/ 60;
  final remMinutes = minutes % 60;
  return '${hours}h ${remMinutes}m left';
}
