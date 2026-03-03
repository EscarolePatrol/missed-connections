import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../core/constants/app_colors.dart';

/// Renders a pushpin-style map marker as a [BitmapDescriptor].
abstract final class StickyNoteMarker {
  static Future<BitmapDescriptor> create({
    required int colorSeed,
    double size = 90,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final color = AppColors
        .stickyNoteColors[colorSeed.abs() % AppColors.stickyNoteColors.length];

    final w = size;
    final h = size * 1.35; // taller than wide for pin shape

    // Pin needle (line from head to point)
    final needlePaint = Paint()
      ..color = AppColors.warmBrown.withValues(alpha: 0.8)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w / 2, h * 0.38),
      Offset(w / 2, h * 0.92),
      needlePaint,
    );

    // Pin point (sharp bottom)
    final pointPaint = Paint()..color = AppColors.warmBrown;
    final pointPath = Path()
      ..moveTo(w / 2 - 3, h * 0.88)
      ..lineTo(w / 2, h)
      ..lineTo(w / 2 + 3, h * 0.88)
      ..close();
    canvas.drawPath(pointPath, pointPaint);

    // Pin head shadow
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.2)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawCircle(Offset(w / 2 + 1, h * 0.26 + 1), w * 0.30, shadowPaint);

    // Pin head (circle)
    final headRadius = w * 0.30;
    final headPaint = Paint()..color = color;
    canvas.drawCircle(Offset(w / 2, h * 0.26), headRadius, headPaint);

    // Pin head border
    final borderPaint = Paint()
      ..color = Color.lerp(color, Colors.black, 0.2)!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(Offset(w / 2, h * 0.26), headRadius, borderPaint);

    // Small sticky note icon inside the pin head
    final noteSize = headRadius * 0.9;
    final noteLeft = w / 2 - noteSize / 2;
    final noteTop = h * 0.26 - noteSize / 2;
    final notePaint = Paint()..color = Colors.white.withValues(alpha: 0.9);
    final noteRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(noteLeft, noteTop, noteSize, noteSize),
      const Radius.circular(2),
    );
    canvas.drawRRect(noteRect, notePaint);

    // Lines on the mini note
    final linePaint = Paint()
      ..color = AppColors.warmBrown.withValues(alpha: 0.3)
      ..strokeWidth = 1;
    for (var i = 0; i < 3; i++) {
      final y = noteTop + noteSize * 0.3 + i * noteSize * 0.2;
      canvas.drawLine(
        Offset(noteLeft + noteSize * 0.15, y),
        Offset(noteLeft + noteSize * 0.85, y),
        linePaint,
      );
    }

    // Highlight on pin head
    final highlightPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.35);
    canvas.drawCircle(
      Offset(w / 2 - headRadius * 0.3, h * 0.26 - headRadius * 0.3),
      headRadius * 0.22,
      highlightPaint,
    );

    final picture = recorder.endRecording();
    final image = await picture.toImage(w.toInt(), h.toInt());
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);

    return BitmapDescriptor.bytes(byteData!.buffer.asUint8List());
  }
}
