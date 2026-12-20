import '../core/network/api_exception.dart';

class JobUpdate {
  const JobUpdate({
    required this.jobId,
    required this.status,
    required this.progress,
    this.downloadUrl,
    this.error,
    this.stage,
    this.downloadedBytes,
    this.totalBytes,
    this.speedBps,
    this.etaSeconds,
  });

  final String jobId;
  final String status;
  final int progress;
  final String? downloadUrl;
  final String? error;
  final String? stage;
  final int? downloadedBytes;
  final int? totalBytes;
  final double? speedBps;
  final int? etaSeconds;

  bool get isCompleted => status == 'completed';
  bool get isFailed => status == 'failed';
  bool get isCancelling => status == 'cancelling';
  bool get isCancelled => status == 'cancelled';
  bool get isTerminal => isCompleted || isFailed || isCancelled;

  factory JobUpdate.fromJson(Map<String, dynamic> json) {
    final jobId = _readString(json['job_id']);
    final status = _readString(json['status']).toLowerCase();

    if (jobId.isEmpty || status.isEmpty) {
      throw const ApiException('Invalid progress update from server.');
    }

    return JobUpdate(
      jobId: jobId,
      status: status,
      progress: _readProgress(json['progress']),
      downloadUrl: _readOptionalString(json['download_url']),
      error: _readOptionalString(json['error'] ?? json['error_message']),
      stage: _readOptionalString(json['stage'])?.toLowerCase(),
      downloadedBytes: _readOptionalInt(json['downloaded_bytes']),
      totalBytes: _readOptionalInt(json['total_bytes']),
      speedBps: _readOptionalDouble(json['speed_bps']),
      etaSeconds: _readOptionalInt(json['eta_seconds']),
    );
  }

  static int? _readOptionalInt(Object? value) {
    if (value == null) return null;
    if (value is int) return value >= 0 ? value : null;
    if (value is num) {
      final rounded = value.round();
      return rounded >= 0 ? rounded : null;
    }
    if (value is String) {
      final parsed = int.tryParse(value.trim());
      return parsed != null && parsed >= 0 ? parsed : null;
    }
    return null;
  }

  static double? _readOptionalDouble(Object? value) {
    if (value == null) return null;
    if (value is num) {
      final val = value.toDouble();
      return val >= 0 ? val : null;
    }
    if (value is String) {
      final parsed = double.tryParse(value.trim());
      return parsed != null && parsed >= 0 ? parsed : null;
    }
    return null;
  }

  static String _readString(Object? value) {
    if (value is String) {
      return value.trim();
    }
    return '';
  }

  static String? _readOptionalString(Object? value) {
    final text = _readString(value);
    return text.isEmpty ? null : text;
  }

  static int _readProgress(Object? value) {
    final int progress;
    if (value is int) {
      progress = value;
    } else if (value is num) {
      progress = value.round();
    } else if (value is String) {
      progress = double.tryParse(value.trim())?.round() ?? 0;
    } else {
      progress = 0;
    }

    if (progress < 0) {
      return 0;
    }

    if (progress > 100) {
      return 100;
    }

    return progress;
  }
}
