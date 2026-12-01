import 'dart:typed_data';
import 'dart:ui';

import 'package:share_plus/share_plus.dart';

Future<Uint8List> renderPng(
  int width,
  int height,
  void Function(Canvas canvas, Size size) paint,
) async {
  final recorder = PictureRecorder();
  paint(Canvas(recorder), Size(width.toDouble(), height.toDouble()));
  final picture = recorder.endRecording();
  try {
    final image = await picture.toImage(width, height);
    try {
      final png = await image.toByteData(format: ImageByteFormat.png);
      if (png == null) throw StateError('Could not encode PNG');
      return png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes);
    } finally {
      image.dispose();
    }
  } finally {
    picture.dispose();
  }
}

Future<void> sharePng(Uint8List bytes, String name, Rect anchor) async {
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(bytes, mimeType: 'image/png', name: name)],
      fileNameOverrides: [name],
      sharePositionOrigin: anchor,
    ),
  );
}
