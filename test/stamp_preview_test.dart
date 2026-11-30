import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stampfold/stamp_preview.dart';

void main() {
  const landscape = Size(1600, 900);
  const portraitWindow = Size(240, 300);

  test('The crop fills the portrait frame without distorting the photo', () {
    final crop = visiblePhoto(
      landscape,
      portraitWindow,
      const Offset(.5, .5),
      1,
    );

    expect(crop.height, 1);
    expect(crop.center, const Offset(.5, .5));
    expect(
      crop.width / crop.height * landscape.aspectRatio,
      closeTo(portraitWindow.aspectRatio, .0001),
    );
  });

  test('Zoom magnifies the photo and dragging clamps to the image', () {
    final crop = visiblePhoto(landscape, portraitWindow, const Offset(1, 0), 3);

    expect(crop.right, closeTo(1, .0001));
    expect(crop.top, closeTo(0, .0001));
    expect(crop.height, closeTo(1 / 3, .0001));
  });
}
