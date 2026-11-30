import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

enum StampFrame {
  square(1.0),
  portrait(4 / 5);

  const StampFrame(this.aspectRatio);
  final double aspectRatio;
}

const minimumZoom = 1.0;
const maximumZoom = 4.0;

Rect stampWindow(Size size) =>
    (Offset.zero & size).deflate(size.shortestSide * .105);

Rect visiblePhoto(Size photo, Size window, Offset focus, double zoom) {
  final width = math.min(1.0, window.aspectRatio / photo.aspectRatio) / zoom;
  final height = math.min(1.0, photo.aspectRatio / window.aspectRatio) / zoom;

  return Rect.fromCenter(
    center: Offset(
      focus.dx.clamp(width / 2, 1 - width / 2).toDouble(),
      focus.dy.clamp(height / 2, 1 - height / 2).toDouble(),
    ),
    width: width,
    height: height,
  );
}

class StampPreviewPainter extends CustomPainter {
  const StampPreviewPainter({
    required this.image,
    required this.focus,
    required this.zoom,
  });

  final ui.Image? image;
  final Offset focus;
  final double zoom;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final radius = size.shortestSide * .016;
    final perforations = Path();

    for (final horizontal in [true, false]) {
      final length = horizontal ? size.width : size.height;
      final divisions = (length / size.shortestSide * 14).round();
      for (var i = 1; i < divisions; i++) {
        final position = length * i / divisions;
        final start = horizontal ? Offset(position, 0) : Offset(0, position);
        final end = horizontal
            ? Offset(position, size.height)
            : Offset(size.width, position);
        perforations
          ..addOval(Rect.fromCircle(center: start, radius: radius))
          ..addOval(Rect.fromCircle(center: end, radius: radius));
      }
    }

    final edge = Path.combine(
      PathOperation.difference,
      Path()
        ..addRRect(RRect.fromRectAndRadius(bounds, Radius.circular(radius))),
      perforations,
    );
    final elevation = math.min(10.0, size.shortestSide * .035);
    canvas.drawShadow(edge, const Color(0x8057493B), elevation, false);
    canvas.drawPath(
      edge,
      Paint()
        ..shader = ui.Gradient.linear(
          bounds.topLeft,
          bounds.bottomRight,
          const [Color(0xFFFFFDF7), Color(0xFFFFF1D9)],
        ),
    );

    final window = stampWindow(size);
    final sourceImage = image;
    if (sourceImage == null) {
      canvas.drawRect(window, Paint()..color = const Color(0xFFF0E6D4));
      canvas.drawRect(
        window,
        Paint()
          ..color = const Color(0xFFD0BEA4)
          ..strokeWidth = 1
          ..style = PaintingStyle.stroke,
      );
      return;
    }

    final photoSize = Size(
      sourceImage.width.toDouble(),
      sourceImage.height.toDouble(),
    );
    final crop = visiblePhoto(photoSize, window.size, focus, zoom);
    final source = Rect.fromLTRB(
      crop.left * photoSize.width,
      crop.top * photoSize.height,
      crop.right * photoSize.width,
      crop.bottom * photoSize.height,
    );
    canvas.drawImageRect(
      sourceImage,
      source,
      window,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(covariant StampPreviewPainter oldDelegate) =>
      oldDelegate.image != image ||
      oldDelegate.focus != focus ||
      oldDelegate.zoom != zoom;
}
