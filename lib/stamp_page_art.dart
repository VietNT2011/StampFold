import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'stamp_label.dart';
import 'stamp_png.dart';

const stampPageRatio = 4 / 5;
const stampPageLimit = 8;

enum StampPagePaper {
  ivory(Color(0xFFFFF8E8), Color(0xFFE2D6BE), StampLabel.paperIvory),
  grid(Color(0xFFF4F5EA), Color(0xFFC3D4CE), StampLabel.paperGrid),
  kraft(Color(0xFFE6C49A), Color(0xFFBA9269), StampLabel.paperKraft);

  const StampPagePaper(this.color, this.rule, this.label);
  final Color color;
  final Color rule;
  final StampLabel label;
}

enum StampPageLayout {
  grid(StampLabel.pageGrid),
  spotlight(StampLabel.pageSpotlight);

  const StampPageLayout(this.label);
  final StampLabel label;
}

class StampPagePainter extends CustomPainter {
  const StampPagePainter({
    required this.images,
    required this.title,
    required this.paper,
    required this.layout,
  });

  final List<ui.Image> images;
  final String title;
  final StampPagePaper paper;
  final StampPageLayout layout;

  Future<Uint8List> render() => renderPng(1600, 2000, paint);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 800, size.height / 1000);
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 800, 1000),
      Paint()..color = paper.color,
    );

    const edge = Rect.fromLTRB(32, 32, 768, 968);
    final rule = Paint()
      ..color = paper.rule
      ..strokeWidth = 1.5;
    if (paper == StampPagePaper.grid) {
      for (var x = 59.0; x < edge.right; x += 28) {
        canvas.drawLine(Offset(x, edge.top), Offset(x, edge.bottom), rule);
      }
      for (var y = 60.0; y < edge.bottom; y += 28) {
        canvas.drawLine(Offset(edge.left, y), Offset(edge.right, y), rule);
      }
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(edge, const Radius.circular(9)),
      rule..style = PaintingStyle.stroke,
    );

    var contentTop = 74.0;
    final heading = title.trim();
    if (heading.isNotEmpty) {
      final text = TextPainter(
        text: TextSpan(
          text: heading,
          style: const TextStyle(
            color: Color(0xFF3D3A2E),
            fontFamily: 'Be Vietnam Pro',
            fontSize: 37,
            height: 1.2,
            fontWeight: FontWeight.w600,
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
        maxLines: 2,
        ellipsis: '…',
      )..layout(maxWidth: 654);
      text.paint(canvas, Offset((800 - text.width) / 2, 70));
      contentTop = 107 + text.height;
      text.dispose();
    }

    if (images.isNotEmpty) {
      final area = Rect.fromLTRB(62, contentTop, 738, 926);
      if (layout == StampPageLayout.spotlight && images.length > 1) {
        final split = area.top + area.height * (images.length > 5 ? .47 : .55);
        _paintStamp(
          canvas,
          images.first,
          Rect.fromLTRB(area.left + 45, area.top, area.right - 45, split - 12),
        );
        _paintGrid(
          canvas,
          images.sublist(1),
          Rect.fromLTRB(area.left, split + 12, area.right, area.bottom),
          maxColumns: 3,
        );
      } else {
        _paintGrid(canvas, images, area, maxColumns: images.length > 6 ? 3 : 2);
      }
    }

    canvas.restore();
  }

  void _paintGrid(
    Canvas canvas,
    List<ui.Image> stamps,
    Rect area, {
    required int maxColumns,
  }) {
    final columns = math.min(maxColumns, stamps.length);
    final rows = (stamps.length + columns - 1) ~/ columns;
    const gap = 23.0;
    final cellWidth = (area.width - gap * (columns - 1)) / columns;
    final cellHeight = (area.height - gap * (rows - 1)) / rows;
    for (var row = 0; row < rows; row++) {
      final rowStart = row * columns;
      final count = math.min(columns, stamps.length - rowStart);
      final rowWidth = count * cellWidth + (count - 1) * gap;
      final left = area.center.dx - rowWidth / 2;
      for (var column = 0; column < count; column++) {
        _paintStamp(
          canvas,
          stamps[rowStart + column],
          Rect.fromLTWH(
            left + column * (cellWidth + gap),
            area.top + row * (cellHeight + gap),
            cellWidth,
            cellHeight,
          ),
        );
      }
    }
  }

  void _paintStamp(Canvas canvas, ui.Image image, Rect slot) {
    final source = Size(image.width.toDouble(), image.height.toDouble());
    final fitted = applyBoxFit(BoxFit.contain, source, slot.size).destination;
    final rect = Alignment.center.inscribe(fitted, slot);
    final bounds = Offset.zero & source;
    canvas.drawImageRect(
      image,
      bounds,
      rect.shift(const Offset(0, 5)),
      Paint()
        ..colorFilter = const ColorFilter.mode(
          Color(0x3E332C25),
          BlendMode.srcIn,
        )
        ..imageFilter = ui.ImageFilter.blur(sigmaX: 5, sigmaY: 5),
    );
    canvas.drawImageRect(
      image,
      bounds,
      rect,
      Paint()..filterQuality = FilterQuality.high,
    );
  }

  @override
  bool shouldRepaint(covariant StampPagePainter oldDelegate) =>
      oldDelegate.images != images ||
      oldDelegate.title != title ||
      oldDelegate.paper != paper ||
      oldDelegate.layout != layout;
}
