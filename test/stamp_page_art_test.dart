import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:stampfold/stamp_page_art.dart';

void main() {
  test('Page export preserves the paper, stamp order, and layout', () async {
    final red = await _coloredStamp(const ui.Color(0xFFC02831));
    final blue = await _coloredStamp(const ui.Color(0xFF365EA0));
    addTearDown(red.dispose);
    addTearDown(blue.dispose);

    for (final layout in StampPageLayout.values) {
      final bytes = await StampPagePainter(
        images: [red, blue],
        title: '',
        paper: StampPagePaper.kraft,
        layout: layout,
      ).render();
      final codec = await ui.instantiateImageCodec(bytes);
      final page = (await codec.getNextFrame()).image;
      addTearDown(codec.dispose);
      addTearDown(page.dispose);
      expect(page.width, 1600);
      expect(page.height, 2000);
      final pixels = (await page.toByteData())!;
      int colorAt(int x, int y) => pixels.getUint32((y * page.width + x) * 4);
      expect(colorAt(10, 10), 0xE6C49AFF);
      if (layout == StampPageLayout.grid) {
        expect(colorAt(450, 1000), 0xC02831FF);
        expect(colorAt(1150, 1000), 0x365EA0FF);
      } else {
        expect(colorAt(800, 604), 0xC02831FF);
        expect(colorAt(800, 1480), 0x365EA0FF);
      }
    }
  });
}

Future<ui.Image> _coloredStamp(ui.Color color) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawColor(color, ui.BlendMode.src);
  final picture = recorder.endRecording();
  try {
    return await picture.toImage(40, 32);
  } finally {
    picture.dispose();
  }
}
