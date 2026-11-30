import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'stamp_label.dart';

enum StampFrame {
  portrait(4 / 5, _StampEdge.perforated, Color(0xFFFFF1D9)),
  square(1, _StampEdge.perforated, Color(0xFFFFF1D9)),
  landscape(4 / 3, _StampEdge.perforated, Color(0xFFE2ECD9)),
  petal(4 / 5, _StampEdge.scalloped, Color(0xFFF8DFD8)),
  ticket(8 / 5, _StampEdge.ticket, Color(0xFFF7E1B7)),
  postcard(3 / 2, _StampEdge.rounded, Color(0xFFDCEAF2));

  const StampFrame(this.aspectRatio, this._edge, this._paperTint);
  final double aspectRatio;
  final _StampEdge _edge;
  final Color _paperTint;

  StampLabel get label => switch (this) {
    StampFrame.portrait => StampLabel.portrait,
    StampFrame.square => StampLabel.square,
    StampFrame.landscape => StampLabel.landscape,
    StampFrame.petal => StampLabel.petal,
    StampFrame.ticket => StampLabel.ticket,
    StampFrame.postcard => StampLabel.postcard,
  };
}

enum _StampEdge { perforated, scalloped, ticket, rounded }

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

Future<Uint8List> renderStamp({
  required ui.Image image,
  required StampFrame frame,
  required Offset focus,
  required double zoom,
}) async {
  const longestSide = 1080;
  final ratio = frame.aspectRatio;
  final width = ratio >= 1 ? longestSide : (longestSide * ratio).round();
  final height = ratio <= 1 ? longestSide : (longestSide / ratio).round();
  final recorder = ui.PictureRecorder();
  StampPreviewPainter(
    image: image,
    focus: focus,
    zoom: zoom,
    frame: frame,
    withShadow: false,
  ).paint(Canvas(recorder), Size(width.toDouble(), height.toDouble()));
  final picture = recorder.endRecording();
  try {
    final stamp = await picture.toImage(width, height);
    try {
      final png = await stamp.toByteData(format: ui.ImageByteFormat.png);
      if (png == null) throw StateError('Could not encode stamp');
      return png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes);
    } finally {
      stamp.dispose();
    }
  } finally {
    picture.dispose();
  }
}

class StampPreviewPainter extends CustomPainter {
  const StampPreviewPainter({
    required this.image,
    required this.focus,
    required this.zoom,
    this.frame = StampFrame.portrait,
    this.withShadow = true,
  });

  final ui.Image? image;
  final Offset focus;
  final double zoom;
  final StampFrame frame;
  final bool withShadow;

  Path _stampEdge(Size size) {
    final bounds = Offset.zero & size;
    final side = size.shortestSide;
    final roundEdge = frame._edge == _StampEdge.rounded;
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          bounds,
          Radius.circular(side * (roundEdge ? .045 : .016)),
        ),
      );
    if (roundEdge) return outline;

    final perforations = Path();
    if (frame._edge == _StampEdge.ticket) {
      for (final x in [0.0, size.width]) {
        perforations.addOval(
          Rect.fromCircle(
            center: Offset(x, size.height / 2),
            radius: side * .071,
          ),
        );
      }
    } else {
      final scalloped = frame._edge == _StampEdge.scalloped;
      final radius = side * (scalloped ? .032 : .016);
      for (final horizontal in [true, false]) {
        final length = horizontal ? size.width : size.height;
        final divisions = (length / side * (scalloped ? 9 : 14)).round();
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
    }
    return Path.combine(PathOperation.difference, outline, perforations);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final edge = _stampEdge(size);
    if (withShadow) {
      final elevation = math.min(10.0, size.shortestSide * .035);
      canvas.drawShadow(edge, const Color(0x8057493B), elevation, false);
    }
    canvas.drawPath(
      edge,
      Paint()
        ..shader = ui.Gradient.linear(bounds.topLeft, bounds.bottomRight, [
          const Color(0xFFFFFDF7),
          frame._paperTint,
        ]),
    );

    final window = stampWindow(size);
    final sourceImage = image;
    if (sourceImage == null) {
      canvas.drawRect(
        window,
        Paint()
          ..color = Color.alphaBlend(const Color(0x16675242), frame._paperTint),
      );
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
      oldDelegate.zoom != zoom ||
      oldDelegate.frame != frame ||
      oldDelegate.withShadow != withShadow;
}
