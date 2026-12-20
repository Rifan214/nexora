import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Canonical backend IDs for all 9 supported platforms in display order.
const List<String> kSupportedPlatformIds = <String>[
  'youtube',
  'tiktok',
  'twitter',
  'instagram',
  'facebook',
  'reddit',
  'hanime',
  'danbooru',
  'rule34video',
];

/// Monochrome vector brand icon for each supported Nexora platform.
class PlatformBrandIcon extends StatelessWidget {
  const PlatformBrandIcon({
    super.key,
    required this.platform,
    this.size = 22,
    this.color,
  });

  final String platform;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final normalized = _normalize(platform);
    final effectiveColor = color ?? Theme.of(context).colorScheme.onSurface;

    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _PlatformBrandPainter(
          platformId: normalized,
          color: effectiveColor,
        ),
      ),
    );
  }

  static String _normalize(String raw) {
    final value = raw.trim().toLowerCase();
    if (value == 'x' || value == 'x / twitter') {
      return 'twitter';
    }
    return value;
  }
}

class _PlatformBrandPainter extends CustomPainter {
  const _PlatformBrandPainter({
    required this.platformId,
    required this.color,
  });

  final String platformId;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    canvas.save();
    canvas.translate((size.width - s) / 2, (size.height - s) / 2);
    canvas.scale(s / 24.0);

    switch (platformId) {
      case 'youtube':
        _paintYouTube(canvas);
      case 'tiktok':
        _paintTikTok(canvas);
      case 'twitter':
        _paintX(canvas);
      case 'instagram':
        _paintInstagram(canvas);
      case 'facebook':
        _paintFacebook(canvas);
      case 'reddit':
        _paintReddit(canvas);
      case 'hanime':
        _paintHanime(canvas);
      case 'danbooru':
        _paintDanbooru(canvas);
      case 'rule34video':
        _paintRule34Video(canvas);
      default:
        _paintFallback(canvas);
    }

    canvas.restore();
  }

  void _paintYouTube(Canvas canvas) {
    final body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(2, 5, 20, 14),
      const Radius.circular(4.5),
    );
    final play = Path()
      ..moveTo(9.8, 8.7)
      ..lineTo(16.0, 12.0)
      ..lineTo(9.8, 15.3)
      ..close();
    final combined = Path.combine(
      PathOperation.difference,
      Path()..addRRect(body),
      play,
    );
    canvas.drawPath(combined, Paint()..color = color);
  }

  void _paintInstagram(Canvas canvas) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(3.0, 3.0, 18.0, 18.0),
        const Radius.circular(5.2),
      ),
      stroke,
    );
    canvas.drawCircle(const Offset(12, 12), 4.1, stroke);
    canvas.drawCircle(const Offset(17.1, 6.9), 1.15, Paint()..color = color);
  }

  void _paintTikTok(Canvas canvas) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(13.6, 3.5)
      ..lineTo(13.6, 15.2)
      ..arcToPoint(
        const Offset(6.2, 16.0),
        radius: const Radius.circular(3.8),
        clockwise: true,
      )
      ..arcToPoint(
        const Offset(10.6, 11.7),
        radius: const Radius.circular(3.8),
        clockwise: true,
      );
    canvas.drawPath(path, stroke);

    final flag = Path()
      ..moveTo(13.6, 3.8)
      ..quadraticBezierTo(14.5, 8.1, 18.8, 8.3);
    canvas.drawPath(flag, stroke);
  }

  void _paintX(Canvas canvas) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.butt
      ..strokeJoin = StrokeJoin.miter;
    final diagFill = Path()
      ..moveTo(4.0, 3.5)
      ..lineTo(8.1, 3.5)
      ..lineTo(20.0, 20.5)
      ..lineTo(15.9, 20.5)
      ..close();
    canvas.drawPath(diagFill, Paint()..color = color);
    canvas.drawLine(const Offset(19.2, 3.8), const Offset(4.8, 20.2), stroke);
  }

  void _paintFacebook(Canvas canvas) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final stem = Path()
      ..moveTo(13.4, 20.5)
      ..lineTo(13.4, 7.2)
      ..quadraticBezierTo(13.4, 3.6, 17.0, 3.6)
      ..lineTo(18.0, 3.6);
    canvas.drawPath(stem, stroke);
    canvas.drawLine(const Offset(8.6, 11.6), const Offset(17.4, 11.6), stroke);
  }

  void _paintReddit(Canvas canvas) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Ears
    canvas.drawCircle(const Offset(4.7, 11.5), 1.8, stroke);
    canvas.drawCircle(const Offset(19.3, 11.5), 1.8, stroke);

    // Head
    canvas.drawOval(
      const Rect.fromLTWH(4.5, 8.8, 15.0, 11.0),
      Paint()..color = color.withAlpha(24),
    );
    canvas.drawOval(const Rect.fromLTWH(4.5, 8.8, 15.0, 11.0), stroke);

    // Antenna
    final antenna = Path()
      ..moveTo(12.0, 8.8)
      ..lineTo(13.4, 4.3)
      ..lineTo(17.2, 5.1);
    canvas.drawPath(antenna, stroke);
    canvas.drawCircle(const Offset(18.0, 5.3), 1.4, Paint()..color = color);

    // Eyes & smile
    canvas.drawCircle(const Offset(9.2, 13.6), 1.2, Paint()..color = color);
    canvas.drawCircle(const Offset(14.8, 13.6), 1.2, Paint()..color = color);
    canvas.drawArc(
      const Rect.fromLTWH(8.7, 13.8, 6.6, 4.2),
      0.25 * math.pi,
      0.5 * math.pi,
      false,
      stroke,
    );
  }

  void _paintHanime(Canvas canvas) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeJoin = StrokeJoin.round;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(3.0, 3.0, 18.0, 18.0),
        const Radius.circular(4.5),
      ),
      stroke,
    );
    final hPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(8.3, 7.2), const Offset(8.3, 16.8), hPaint);
    canvas.drawLine(const Offset(15.7, 7.2), const Offset(15.7, 16.8), hPaint);
    canvas.drawLine(const Offset(8.3, 12.0), const Offset(15.7, 12.0), hPaint);
  }

  void _paintDanbooru(Canvas canvas) {
    final fill = Paint()..color = color;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(3.5, 3.5, 7.5, 7.5),
        const Radius.circular(2.0),
      ),
      fill,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(13.0, 3.5, 7.5, 7.5),
        const Radius.circular(2.0),
      ),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(3.5, 13.0, 7.5, 7.5),
        const Radius.circular(2.0),
      ),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(13.0, 13.0, 7.5, 7.5),
        const Radius.circular(2.0),
      ),
      fill,
    );
  }

  void _paintRule34Video(Canvas canvas) {
    final outer = Path()
      ..moveTo(12, 2.5)
      ..lineTo(21.5, 12)
      ..lineTo(12, 21.5)
      ..lineTo(2.5, 12)
      ..close();
    canvas.drawPath(
      outer,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeJoin = StrokeJoin.round,
    );
    final play = Path()
      ..moveTo(10.0, 8.2)
      ..lineTo(16.2, 12.0)
      ..lineTo(10.0, 15.8)
      ..close();
    canvas.drawPath(play, Paint()..color = color);
  }

  void _paintFallback(Canvas canvas) {
    canvas.drawCircle(
      const Offset(12, 12),
      8.5,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
  }

  @override
  bool shouldRepaint(covariant _PlatformBrandPainter oldDelegate) {
    return oldDelegate.platformId != platformId || oldDelegate.color != color;
  }
}
