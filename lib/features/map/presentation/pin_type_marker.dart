import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../core/constants/app_colors.dart';
import '../domain/pin.dart';

/// Renders type-specific map pin markers and cluster badges as [BitmapDescriptor].
/// All results are cached — 7 pin-type entries + per-count cluster entries.
abstract final class PinTypeMarker {
  static final Map<PinType, BitmapDescriptor> _pinCache = {};
  static final Map<int, BitmapDescriptor> _clusterCache = {};

  // ── Public API ────────────────────────────────────────────────────────────

  static Future<BitmapDescriptor> forType(PinType type) async {
    return _pinCache[type] ??= await _renderPin(type);
  }

  static Future<BitmapDescriptor> forCluster(int count) async {
    return _clusterCache[count] ??= await _renderCluster(count);
  }

  // ── Color & icon mappings ─────────────────────────────────────────────────

  static Color _colorFor(PinType type) => switch (type) {
        PinType.food => AppColors.rust,
        PinType.funny => AppColors.sand,
        PinType.milestone => const Color(0xFFD46A7A),
        PinType.travel => AppColors.sage,
        PinType.missedConnection => AppColors.darkSage,
        PinType.hiddenGem => const Color(0xFFB07A4A),
        PinType.general => AppColors.lichen,
      };

  static IconData _iconFor(PinType type) => switch (type) {
        PinType.food => Icons.restaurant_rounded,
        PinType.funny => Icons.sentiment_very_satisfied_rounded,
        PinType.milestone => Icons.favorite_rounded,
        PinType.travel => Icons.flight_rounded,
        PinType.missedConnection => Icons.people_rounded,
        PinType.hiddenGem => Icons.diamond_rounded,
        PinType.general => Icons.edit_note_rounded,
      };

  // ── Renderers ─────────────────────────────────────────────────────────────

  static Future<BitmapDescriptor> _renderPin(PinType type) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final color = _colorFor(type);
    final icon = _iconFor(type);

    const w = 80.0;
    const h = 108.0;
    const headCy = h * 0.27;
    const headR = w * 0.30;
    final stemColor = Color.lerp(color, Colors.black, 0.32)!;

    // Stem / needle
    canvas.drawLine(
      const Offset(w / 2, headCy + headR * 0.82),
      const Offset(w / 2, h * 0.90),
      Paint()
        ..color = stemColor
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );

    // Sharp point at bottom
    canvas.drawPath(
      Path()
        ..moveTo(w / 2 - 3, h * 0.87)
        ..lineTo(w / 2, h)
        ..lineTo(w / 2 + 3, h * 0.87)
        ..close(),
      Paint()..color = stemColor,
    );

    // Drop shadow under head
    canvas.drawCircle(
      const Offset(w / 2 + 1.5, headCy + 2),
      headR,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );

    // Head fill
    canvas.drawCircle(const Offset(w / 2, headCy), headR, Paint()..color = color);

    // Head border
    canvas.drawCircle(
      const Offset(w / 2, headCy),
      headR,
      Paint()
        ..color = Color.lerp(color, Colors.black, 0.25)!
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Type icon centred in head
    final tp = TextPainter(textDirection: TextDirection.ltr)
      ..text = TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontSize: headR * 1.05,
          fontFamily: icon.fontFamily,
          color: Colors.white,
        ),
      )
      ..layout();
    tp.paint(canvas, Offset(w / 2 - tp.width / 2, headCy - tp.height / 2));

    // Gloss highlight
    canvas.drawCircle(
      Offset(w / 2 - headR * 0.3, headCy - headR * 0.3),
      headR * 0.18,
      Paint()..color = Colors.white.withValues(alpha: 0.28),
    );

    return _toDescriptor(recorder, w.toInt(), h.toInt());
  }

  static Future<BitmapDescriptor> _renderCluster(int count) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    const size = 66.0;
    const cx = size / 2;
    const cy = size / 2;
    const r = size * 0.42;

    // Drop shadow
    canvas.drawCircle(
      const Offset(cx + 1.5, cy + 1.5),
      r,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.2)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    // Background — darkSage
    canvas.drawCircle(const Offset(cx, cy), r, Paint()..color = AppColors.darkSage);

    // Linen ring border
    canvas.drawCircle(
      const Offset(cx, cy),
      r,
      Paint()
        ..color = AppColors.linen
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // Count label
    final label = count > 99 ? '99+' : count.toString();
    final tp = TextPainter(textDirection: TextDirection.ltr)
      ..text = TextSpan(
        text: label,
        style: TextStyle(
          color: Colors.white,
          fontSize: label.length > 2 ? 13 : 18,
          fontWeight: FontWeight.bold,
        ),
      )
      ..layout();
    tp.paint(canvas, Offset(cx - tp.width / 2, cy - tp.height / 2));

    return _toDescriptor(recorder, size.toInt(), size.toInt());
  }

  static Future<BitmapDescriptor> _toDescriptor(
      ui.PictureRecorder recorder, int w, int h) async {
    final picture = recorder.endRecording();
    final image = await picture.toImage(w, h);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.bytes(bytes!.buffer.asUint8List());
  }
}
